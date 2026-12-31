import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../firebase_options.dart';
import '../models/planner_models.dart';
import '../theme/glowly_theme.dart';

enum SyncStatus { idle, saving, synced, error }

class GlowlyCloudService extends ChangeNotifier {
  FirebaseFirestore? _db;
  FirebaseAuth? _auth;
  bool firebaseAvailable = false;

  User? user;
  SyncStatus syncStatus = SyncStatus.idle;
  String? syncError;
  String? lastToast;
  bool lastToastIsError = false;

  late Map<String, dynamic> profile;
  late Map<String, List<Map<String, dynamic>>> collections;

  final Map<String, Set<String>> _knownServerIds = {
    for (final c in kItemCollections) c: <String>{},
  };
  final Map<String, int> _inFlightCols = {
    for (final c in kItemCollections) c: 0,
  };
  int _inFlightProfile = 0;
  Future<void> _profileQueue = Future<void>.value();

  StreamSubscription<User?>? _authSub;
  final List<StreamSubscription<dynamic>> _docSubs = [];
  Completer<bool>? _readyCompleter;
  String? _readyUid;
  int _authGen = 0;

  GlowlyCloudService() {
    _resetToStarter();
  }

  GlowlyPalette get palette => GlowlyPalette.of((profile['theme'] ?? 'blush').toString());
  bool get isHi => profile['lang'] == 'hi';
  String get currency => (profile['currency'] ?? '₹').toString();

  List<Map<String, dynamic>> get tasks => collections['tasks']!;
  List<Map<String, dynamic>> get habits => collections['habits']!;
  List<Map<String, dynamic>> get goals => collections['goals']!;
  List<Map<String, dynamic>> get visionPins => collections['visionPins']!;
  List<Map<String, dynamic>> get projects => collections['projects']!;
  List<Map<String, dynamic>> get challenges => collections['challenges']!;

  void _resetToStarter() {
    final s = buildStarterTemplate();
    profile = deepCopyMap(s['profile'] as Map<String, dynamic>);
    collections = {
      for (final c in kItemCollections) c: _sortById(deepCopyList(s[c] as List)),
    };
  }

  List<Map<String, dynamic>> _sortById(List<Map<String, dynamic>> list) {
    final copy = List<Map<String, dynamic>>.from(list);
    copy.sort((a, b) => (a['id'] ?? '').toString().compareTo((b['id'] ?? '').toString()));
    return copy;
  }

  void _emitToast(String msg, {bool isError = false}) {
    lastToast = msg;
    lastToastIsError = isError;
    notifyListeners();
  }

  void clearToast() {
    lastToast = null;
  }

  Future<void> init() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      }
      _auth = FirebaseAuth.instance;
      _db = FirebaseFirestore.instanceFor(
        app: Firebase.app(),
        databaseId: kGlowlyFirestoreDatabaseId,
      );
      firebaseAvailable = true;
      _authSub = _auth!.authStateChanges().listen(_handleAuthChanged);
    } catch (e) {
      firebaseAvailable = false;
      syncError = 'Offline preview mode — sign in after connecting Firebase.';
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _clearDocSubs();
    super.dispose();
  }

  void _clearDocSubs() {
    for (final s in _docSubs) {
      s.cancel();
    }
    _docSubs.clear();
  }

  void _updateSyncState({bool hadError = false, String? errMsg}) {
    if (hadError) {
      syncStatus = SyncStatus.error;
      syncError = errMsg ?? 'Could not save change — please try again.';
    } else {
      final totalInFlight = _inFlightProfile + _inFlightCols.values.fold<int>(0, (a, b) => a + b);
      syncStatus = totalInFlight > 0 ? SyncStatus.saving : SyncStatus.synced;
      if (syncStatus == SyncStatus.synced) syncError = null;
    }
    notifyListeners();
  }

  Future<void> _handleAuthChanged(User? nextUser) async {
    final myGen = ++_authGen;
    _clearDocSubs();
    for (final c in kItemCollections) {
      _knownServerIds[c]!.clear();
      _inFlightCols[c] = 0;
    }
    _inFlightProfile = 0;
    _readyUid = null;
    user = nextUser;

    if (nextUser == null) {
      if (_readyCompleter != null && !_readyCompleter!.isCompleted) {
        _readyCompleter!.complete(false);
      }
      _readyCompleter = null;
      _resetToStarter();
      syncStatus = SyncStatus.idle;
      syncError = null;
      notifyListeners();
      return;
    }

    _readyCompleter = Completer<bool>();
    syncStatus = SyncStatus.saving;
    syncError = null;
    notifyListeners();

    try {
      await _seedInitialIfMissing(nextUser);
      if (myGen != _authGen) return;

      // Load initial server snapshot before releasing ready barrier
      final pSnap = await _getDocServerFirst(_db!.collection('planners').doc(nextUser.uid));
      if (myGen != _authGen) return;
      if (pSnap.exists && pSnap.data() != null) {
        profile = _mergeProfileSafe(pSnap.data()!);
      }

      await Future.wait(kItemCollections.map((colName) async {
        final q = _db!.collection(colName).where('ownerId', isEqualTo: nextUser.uid);
        final snap = await _getQueryServerFirst(q);
        if (myGen != _authGen) return;
        final list = snap.docs.map((d) => <String, dynamic>{'id': d.id, ...d.data()}).toList();
        _knownServerIds[colName] = list.map((x) => x['id'].toString()).toSet();
        collections[colName] = _sortById(list);
      }));
      if (myGen != _authGen) return;

      _readyUid = nextUser.uid;
      if (_readyCompleter != null && !_readyCompleter!.isCompleted) {
        _readyCompleter!.complete(true);
      }
      _updateSyncState();
      _attachRealtimeListeners(nextUser, myGen);
    } catch (e) {
      if (myGen != _authGen) return;
      if (_readyCompleter != null && !_readyCompleter!.isCompleted) {
        _readyCompleter!.complete(false);
      }
      _updateSyncState(hadError: true, errMsg: _friendlyError(e));
    }
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _getDocServerFirst(
    DocumentReference<Map<String, dynamic>> ref,
  ) async {
    try {
      return await ref.get(const GetOptions(source: Source.server));
    } catch (_) {
      return ref.get();
    }
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _getQueryServerFirst(
    Query<Map<String, dynamic>> q,
  ) async {
    try {
      return await q.get(const GetOptions(source: Source.server));
    } catch (_) {
      return q.get();
    }
  }

  Future<void> _seedInitialIfMissing(User u) async {
    final plannerRef = _db!.collection('planners').doc(u.uid);
    final existing = await _getDocServerFirst(plannerRef);
    if (existing.exists) return;

    final starter = buildStarterTemplate();
    final firstName = (u.displayName ?? '').trim().split(RegExp(r'\s+')).first;
    final seededProfile = deepCopyMap(starter['profile'] as Map<String, dynamic>);
    if (firstName.isNotEmpty) seededProfile['userName'] = firstName;

    // 1. Write planner doc as its own request
    await plannerRef.set(sanitizeProfileForDb(seededProfile, u.uid));

    // 2. Write starter collection docs in small chunks (<= 8 docs per batch)
    final ops = <({String col, String id, DocumentReference<Map<String, dynamic>> ref, Map<String, dynamic> data})>[];
    for (final colName in kItemCollections) {
      final list = starter[colName] as List;
      for (final raw in list) {
        final item = Map<String, dynamic>.from(raw as Map);
        final rawId = (item.remove('id') ?? genId(colName)).toString();
        final safeId = '${u.uid}_${_cleanSuffix(rawId)}';
        ops.add((
          col: colName,
          id: safeId,
          ref: _db!.collection(colName).doc(safeId),
          data: sanitizeCollectionItemForDb(colName, item, u.uid),
        ));
      }
    }

    const chunkSize = 8;
    for (int i = 0; i < ops.length; i += chunkSize) {
      final chunk = ops.sublist(i, (i + chunkSize > ops.length) ? ops.length : i + chunkSize);
      final batch = _db!.batch();
      for (final op in chunk) {
        batch.set(op.ref, op.data);
      }
      await batch.commit();
      for (final op in chunk) {
        _knownServerIds[op.col]!.add(op.id);
      }
    }
  }

  void _attachRealtimeListeners(User u, int myGen) {
    _docSubs.add(
      _db!.collection('planners').doc(u.uid).snapshots().listen(
        (snap) {
          if (myGen != _authGen || !snap.exists || snap.data() == null) return;
          if (snap.metadata.hasPendingWrites || _inFlightProfile > 0) return;
          profile = _mergeProfileSafe(snap.data()!);
          notifyListeners();
        },
        onError: (e) {
          if (myGen != _authGen) return;
          _updateSyncState(hadError: true, errMsg: _friendlyError(e));
        },
      ),
    );

    for (final colName in kItemCollections) {
      final q = _db!.collection(colName).where('ownerId', isEqualTo: u.uid);
      _docSubs.add(
        q.snapshots().listen(
          (snap) {
            if (myGen != _authGen) return;
            if (snap.metadata.hasPendingWrites || (_inFlightCols[colName] ?? 0) > 0) return;
            final list = snap.docs.map((d) => <String, dynamic>{'id': d.id, ...d.data()}).toList();
            _knownServerIds[colName] = list.map((x) => x['id'].toString()).toSet();
            collections[colName] = _sortById(list);
            notifyListeners();
          },
          onError: (e) {
            if (myGen != _authGen) return;
            _updateSyncState(hadError: true, errMsg: _friendlyError(e));
          },
        ),
      );
    }
  }

  Map<String, dynamic> _mergeProfileSafe(Map<String, dynamic> src) {
    final base = deepCopyMap(buildStarterTemplate()['profile'] as Map<String, dynamic>);
    final merged = <String, dynamic>{...base, ...src};
    for (final nested in ['bodyMetrics', 'routines', 'yearMeta', 'glow', 'money', 'macroTargets', 'meals']) {
      if (base[nested] is Map) {
        merged[nested] = <String, dynamic>{
          ...Map<String, dynamic>.from(base[nested] as Map),
          if (src[nested] is Map) ...Map<String, dynamic>.from(src[nested] as Map),
        };
      }
    }
    return merged;
  }

  Future<bool> waitForCloudReady() async {
    final u = _auth?.currentUser;
    if (u == null) return false;
    if (_readyUid == u.uid) return true;
    if (_readyCompleter == null) return false;
    try {
      return await _readyCompleter!.future.timeout(const Duration(seconds: 12), onTimeout: () => false);
    } catch (_) {
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    if (!firebaseAvailable || _auth == null) {
      _emitToast('Firebase not configured on this device', isError: true);
      return false;
    }
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider()
          ..addScope('email')
          ..addScope('profile');
        final cred = await _auth!.signInWithPopup(provider);
        if (cred.user != null) {
          user = cred.user;
          notifyListeners();
          await waitForCloudReady();
          _emitToast(isHi ? 'Signed in! Data cloud se sync ho gaya ✨' : 'Signed in & synced ✨');
          return true;
        }
        return false;
      }

      // Mobile (Android / iOS): try native 1-tap GoogleSignIn first (fast, in-app picker),
      // and automatically fall back to Firebase Chrome Custom Tabs OAuth (signInWithProvider)
      // if Play Services or SHA verification ever fails on a device.
      UserCredential? res;
      try {
        final gSignIn = GoogleSignIn(
          serverClientId: kGlowlyWebClientId,
          scopes: const ['email', 'profile'],
        );
        // Clear stale cached account state if previous attempt errored
        final gUser = await gSignIn.signIn();
        if (gUser == null) {
          // User tapped back/cancel on account picker
          return false;
        }
        final gAuth = await gUser.authentication;
        if (gAuth.idToken == null && gAuth.accessToken == null) {
          throw Exception('missing-google-token');
        }
        final cred = GoogleAuthProvider.credential(
          accessToken: gAuth.accessToken,
          idToken: gAuth.idToken,
        );
        res = await _auth!.signInWithCredential(cred);
      } catch (nativeErr) {
        final errText = nativeErr.toString().toLowerCase();
        if (errText.contains('canceled') || errText.contains('cancelled') || errText.contains('sign_in_canceled')) {
          return false;
        }
        // Fallback: Firebase Auth Chrome Custom Tabs OAuth (requires zero Play Services / SHA-1)
        final provider = GoogleAuthProvider()
          ..addScope('email')
          ..addScope('profile')
          ..setCustomParameters(const {'prompt': 'select_account'});
        res = await _auth!.signInWithProvider(provider);
      }

      if (res.user != null) {
        user = res.user;
        notifyListeners();
        await waitForCloudReady();
        _emitToast(isHi ? 'Signed in! Data cloud se sync ho gaya ✨' : 'Signed in & synced ✨');
        return true;
      }
      return false;
    } catch (e) {
      final errText = e.toString().toLowerCase();
      if (errText.contains('canceled') || errText.contains('cancelled') || errText.contains('web-context-canceled')) {
        return false;
      }
      _emitToast(_friendlyAuthError(e), isError: true);
      return false;
    }
  }

  String _friendlyAuthError(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'network-request-failed':
          return isHi ? 'Internet connection check karo aur dubara sign in karo.' : 'Check your internet connection and try again.';
        case 'user-disabled':
          return 'This account is disabled.';
        case 'account-exists-with-different-credential':
          return 'Account already exists with another sign-in method.';
        default:
          return isHi ? 'Sign-in error (${e.code}) — dubara try karo.' : 'Sign-in failed (${e.code}) — please try again.';
      }
    }
    final s = e.toString().toLowerCase();
    if (s.contains('network') || s.contains('offline')) {
      return isHi ? 'Internet connection check karo aur dubara try karo.' : 'Check your internet connection and try again.';
    }
    return isHi ? 'Sign-in complete nahi hua — dubara try karo.' : 'Could not complete sign-in — please try again.';
  }

  Future<void> signOut() async {
    try {
      if (!kIsWeb) {
        try {
          await GoogleSignIn().signOut();
        } catch (_) {}
      }
      await _auth?.signOut();
      _emitToast('Signed out');
    } catch (_) {}
  }

  Future<bool> forceRefresh() async {
    final u = _auth?.currentUser;
    if (u == null || _db == null) return false;
    syncStatus = SyncStatus.saving;
    notifyListeners();
    try {
      final pSnap = await _getDocServerFirst(_db!.collection('planners').doc(u.uid));
      if (pSnap.exists && pSnap.data() != null && _inFlightProfile == 0) {
        profile = _mergeProfileSafe(pSnap.data()!);
      }
      await Future.wait(kItemCollections.map((colName) async {
        final q = _db!.collection(colName).where('ownerId', isEqualTo: u.uid);
        final snap = await _getQueryServerFirst(q);
        final list = snap.docs.map((d) => <String, dynamic>{'id': d.id, ...d.data()}).toList();
        _knownServerIds[colName] = list.map((x) => x['id'].toString()).toSet();
        if ((_inFlightCols[colName] ?? 0) == 0) {
          collections[colName] = _sortById(list);
        }
      }));
      _updateSyncState();
      _emitToast(isHi ? 'DB se data refresh ho gaya ✓' : 'Refreshed from cloud ✓');
      return true;
    } catch (e) {
      _updateSyncState(hadError: true, errMsg: _friendlyError(e));
      _emitToast(_friendlyError(e), isError: true);
      return false;
    }
  }

  String _cleanSuffix(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final clipped = cleaned.length > 96 ? cleaned.substring(0, 96) : cleaned;
    return clipped.isEmpty ? '${DateTime.now().millisecondsSinceEpoch}_${genId('i')}' : clipped;
  }

  String _resolveDocId(String colName, String? docId, String uid) {
    if (docId != null && docId.isNotEmpty) {
      if (_knownServerIds[colName]!.contains(docId)) return docId;
      if (docId.startsWith('${uid}_') && RegExp('^${RegExp.escape(uid)}_[A-Za-z0-9_-]{1,100}\$').hasMatch(docId)) {
        return docId;
      }
      return '${uid}_${_cleanSuffix(docId)}';
    }
    return '${uid}_${DateTime.now().millisecondsSinceEpoch}_${genId('x')}';
  }

  Future<bool> _ensureSignedIn() async {
    if (user != null) {
      await waitForCloudReady();
      return true;
    }
    return signInWithGoogle();
  }

  /// Mutate planner profile optimistically and commit serialized write to Firestore.
  Future<bool> updateProfile(void Function(Map<String, dynamic> p) mutator, {String? toastMsg}) async {
    // Allow instant theme/lang preview even before sign-in if caller wants, else gate on sign-in
    if (!await _ensureSignedIn()) return false;
    final uid = user!.uid;
    mutator(profile);
    final payload = sanitizeProfileForDb(profile, uid);
    _inFlightProfile++;
    _updateSyncState();

    final completer = Completer<bool>();
    _profileQueue = _profileQueue.then((_) async {
      try {
        await _db!.collection('planners').doc(uid).set(payload);
        completer.complete(true);
      } catch (e) {
        completer.completeError(e);
      }
    });

    try {
      await completer.future;
      _inFlightProfile = (_inFlightProfile - 1).clamp(0, 999);
      _updateSyncState();
      if (toastMsg != null) _emitToast(toastMsg);
      return true;
    } catch (e) {
      _inFlightProfile = (_inFlightProfile - 1).clamp(0, 999);
      final msg = _friendlyError(e);
      _updateSyncState(hadError: true, errMsg: msg);
      _emitToast(msg, isError: true);
      if (_inFlightProfile == 0) {
        _getDocServerFirst(_db!.collection('planners').doc(uid)).then((snap) {
          if (snap.exists && snap.data() != null && _inFlightProfile == 0) {
            profile = _mergeProfileSafe(snap.data()!);
            notifyListeners();
          }
        }).catchError((_) {});
      }
      return false;
    }
  }

  void setThemeInstant(String themeId) {
    profile['theme'] = themeId;
    notifyListeners();
    if (user != null) {
      updateProfile((p) => p['theme'] = themeId);
    }
  }

  void toggleLangInstant() {
    final next = isHi ? 'en' : 'hi';
    profile['lang'] = next;
    _emitToast(next == 'hi' ? 'Hinglish mode ON ✨' : 'English mode ON ✨');
    if (user != null) {
      updateProfile((p) => p['lang'] = next);
    }
  }

  /// Create or update a document in one of the 6 flat collections.
  Future<String?> saveItem(String colName, Map<String, dynamic> item, {String? toastMsg}) async {
    if (!await _ensureSignedIn()) return null;
    final uid = user!.uid;
    final safeId = _resolveDocId(colName, item['id']?.toString(), uid);
    final clean = sanitizeCollectionItemForDb(colName, item, uid);
    final optimistic = <String, dynamic>{'id': safeId, ...clean};

    final list = List<Map<String, dynamic>>.from(collections[colName]!);
    final idx = list.indexWhere((x) => x['id'] == safeId || (item['id'] != null && x['id'] == item['id']));
    if (idx >= 0) {
      list[idx] = optimistic;
    } else {
      list.add(optimistic);
    }
    collections[colName] = _sortById(list);
    _inFlightCols[colName] = (_inFlightCols[colName] ?? 0) + 1;
    _updateSyncState();

    try {
      await _db!.collection(colName).doc(safeId).set(clean);
      _knownServerIds[colName]!.add(safeId);
      _inFlightCols[colName] = ((_inFlightCols[colName] ?? 1) - 1).clamp(0, 999);
      _updateSyncState();
      if (toastMsg != null) _emitToast(toastMsg);
      return safeId;
    } catch (e) {
      _inFlightCols[colName] = ((_inFlightCols[colName] ?? 1) - 1).clamp(0, 999);
      final msg = _friendlyError(e);
      _updateSyncState(hadError: true, errMsg: msg);
      _emitToast(msg, isError: true);
      if (_inFlightCols[colName] == 0) {
        final q = _db!.collection(colName).where('ownerId', isEqualTo: uid);
        _getQueryServerFirst(q).then((snap) {
          if (_inFlightCols[colName] == 0) {
            final fresh = snap.docs.map((d) => <String, dynamic>{'id': d.id, ...d.data()}).toList();
            _knownServerIds[colName] = fresh.map((x) => x['id'].toString()).toSet();
            collections[colName] = _sortById(fresh);
            notifyListeners();
          }
        }).catchError((_) {});
      }
      return null;
    }
  }

  /// Delete a document from one of the 6 flat collections.
  Future<bool> deleteItem(String colName, String docId, {String? toastMsg}) async {
    if (!await _ensureSignedIn()) return false;
    final uid = user!.uid;
    final safeId = _resolveDocId(colName, docId, uid);
    collections[colName] = collections[colName]!
        .where((x) => x['id'] != docId && x['id'] != safeId)
        .toList();
    _inFlightCols[colName] = (_inFlightCols[colName] ?? 0) + 1;
    _updateSyncState();

    try {
      await _db!.collection(colName).doc(safeId).delete();
      _knownServerIds[colName]!.remove(safeId);
      _inFlightCols[colName] = ((_inFlightCols[colName] ?? 1) - 1).clamp(0, 999);
      _updateSyncState();
      if (toastMsg != null) _emitToast(toastMsg);
      return true;
    } catch (e) {
      _inFlightCols[colName] = ((_inFlightCols[colName] ?? 1) - 1).clamp(0, 999);
      final msg = _friendlyError(e);
      _updateSyncState(hadError: true, errMsg: msg);
      _emitToast(msg, isError: true);
      return false;
    }
  }

  String _friendlyError(Object e) {
    final s = e.toString().toLowerCase();
    if (s.contains('permission-denied') || s.contains('insufficient')) {
      return isHi ? 'Save blocked — Refresh ya dubara sign in karo.' : 'Save blocked — please refresh or sign in again.';
    }
    if (s.contains('unavailable') || s.contains('network') || s.contains('offline')) {
      return isHi ? 'Internet connection check karo aur dubara try karo.' : 'Connection issue — please try again.';
    }
    return isHi ? 'Sync error aaya — dubara try karo.' : 'Sync failed — please try again.';
  }
}
