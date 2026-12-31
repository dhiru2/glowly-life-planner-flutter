import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Shared named Firestore Enterprise database used by both Glowly Web and Glowly Flutter.
const String kGlowlyFirestoreDatabaseId = 'glowly-planner-db';

/// Web OAuth client ID from Firebase project careful-coil-d3zd3 (used by GoogleSignIn on Android).
const String kGlowlyWebClientId =
    '266777974217-6uqa2eojlu32e5pnfl9un5nuekhu5li8.apps.googleusercontent.com';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return web;
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAuuY_sWll4bve02eaUGdsbfL4sw2unA7c',
    appId: '1:266777974217:web:978d8c4ef2740e8be80418',
    messagingSenderId: '266777974217',
    projectId: 'careful-coil-d3zd3',
    authDomain: 'careful-coil-d3zd3.firebaseapp.com',
    storageBucket: 'careful-coil-d3zd3.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAXuGqhvJxNibZKAAjXRbIt1nlMckWjEMM',
    appId: '1:266777974217:android:9521992e220f9e61e80418',
    messagingSenderId: '266777974217',
    projectId: 'careful-coil-d3zd3',
    storageBucket: 'careful-coil-d3zd3.firebasestorage.app',
  );
}
