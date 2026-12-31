import 'dart:math';

const List<String> kItemCollections = [
  'tasks',
  'habits',
  'goals',
  'visionPins',
  'projects',
  'challenges',
];

String genId(String prefix) {
  final r = Random();
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final suffix = List.generate(7, (_) => chars[r.nextInt(chars.length)]).join();
  return '${prefix}_$suffix';
}

int clampInt(dynamic v, int minVal, int maxVal, int fallback) {
  if (v == null) return fallback;
  final n = v is num ? v.toDouble() : double.tryParse(v.toString());
  if (n == null || !n.isFinite) return fallback;
  return n.round().clamp(minVal, maxVal);
}

double clampNum(dynamic v, double minVal, double maxVal, double fallback) {
  if (v == null) return fallback;
  final n = v is num ? v.toDouble() : double.tryParse(v.toString());
  if (n == null || !n.isFinite) return fallback;
  return n.clamp(minVal, maxVal);
}

String safeStr(dynamic v, int maxLen, [String fallback = '']) {
  final s = v == null ? fallback : v.toString();
  return s.length > maxLen ? s.substring(0, maxLen) : s;
}

String safeNonEmptyStr(dynamic v, int maxLen, String fallback) {
  final s = (v?.toString() ?? '').trim();
  final val = s.isEmpty ? fallback : s;
  return val.length > maxLen ? val.substring(0, maxLen) : val;
}

String safeEnum(dynamic v, List<String> allowed, String fallback) {
  final s = v?.toString() ?? '';
  return allowed.contains(s) ? s : fallback;
}

List<dynamic> safeList(dynamic v, int maxLen) {
  if (v is! List) return <dynamic>[];
  return v.take(maxLen).map(_deepClean).where((e) => e != null).toList();
}

dynamic _deepClean(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.isFinite ? v : 0;
  if (v is bool || v is String) return v;
  if (v is List) {
    return v.map(_deepClean).where((e) => e != null).toList();
  }
  if (v is Map) {
    final out = <String, dynamic>{};
    v.forEach((key, value) {
      final cleaned = _deepClean(value);
      if (cleaned != null) out[key.toString()] = cleaned;
    });
    return out;
  }
  return v.toString();
}

Map<String, dynamic> deepCopyMap(Map<String, dynamic> src) {
  return Map<String, dynamic>.from(_deepClean(src) as Map);
}

List<Map<String, dynamic>> deepCopyList(List<dynamic> src) {
  return src
      .whereType<Map>()
      .map((m) => Map<String, dynamic>.from(_deepClean(m) as Map))
      .toList();
}

/// Exact 31-key sanitizer matching firestore.rules isValidPlanner(data)
Map<String, dynamic> sanitizeProfileForDb(Map<String, dynamic> p, String uid) {
  final now = DateTime.now().toUtc().toIso8601String();
  final rawBody = p['bodyMetrics'] is Map ? Map<String, dynamic>.from(p['bodyMetrics']) : <String, dynamic>{};
  final rawRoutines = p['routines'] is Map ? Map<String, dynamic>.from(p['routines']) : <String, dynamic>{};
  final rawYear = p['yearMeta'] is Map ? Map<String, dynamic>.from(p['yearMeta']) : <String, dynamic>{};
  final rawGlow = p['glow'] is Map ? Map<String, dynamic>.from(p['glow']) : <String, dynamic>{};
  final rawMoney = p['money'] is Map ? Map<String, dynamic>.from(p['money']) : <String, dynamic>{};
  final rawMacros = p['macroTargets'] is Map ? Map<String, dynamic>.from(p['macroTargets']) : <String, dynamic>{};
  final rawMeals = p['meals'] is Map ? Map<String, dynamic>.from(p['meals']) : <String, dynamic>{};

  return <String, dynamic>{
    'ownerId': safeNonEmptyStr(uid, 128, 'unknown'),
    'userName': safeNonEmptyStr(p['userName'], 80, 'Friend'),
    'theme': safeEnum(p['theme'], ['blush', 'ivory', 'midnight'], 'blush'),
    'lang': safeEnum(p['lang'], ['en', 'hi'], 'en'),
    'currency': safeStr(p['currency'], 8, '₹'),
    'countdownTitle': safeStr(p['countdownTitle'], 100, 'New Year 2027'),
    'countdownDate': safeStr(p['countdownDate'], 20, '2027-01-01'),
    'waterCount': clampInt(p['waterCount'], 0, 30, 0),
    'waterGoal': clampInt(p['waterGoal'], 1, 30, 8),
    'moodToday': safeStr(p['moodToday'], 40, 'Calm'),
    'bodyMetrics': <String, dynamic>{
      'sleep': clampNum(rawBody['sleep'], 0, 24, 7.5),
      'steps': clampNum(rawBody['steps'], 0, 200000, 0),
      'energy': clampNum(rawBody['energy'], 0, 10, 5),
    },
    'routines': <String, dynamic>{
      'morning': safeList(rawRoutines['morning'], 50),
      'evening': safeList(rawRoutines['evening'], 50),
    },
    'yearMeta': <String, dynamic>{
      'word': safeStr(rawYear['word'], 40, 'RADIANT'),
      'mantra': safeStr(rawYear['mantra'], 400, ''),
      'themeSong': safeStr(rawYear['themeSong'], 100, ''),
      'pillars': safeList(rawYear['pillars'], 12),
      'quarters': safeList(rawYear['quarters'], 4),
      'boardBg': safeEnum(rawYear['boardBg'], ['craft', 'blush', 'cork', 'grid', 'midnight'], 'craft'),
      'boardRatio': safeEnum(rawYear['boardRatio'], ['wide', 'phone', 'free'], 'phone'),
    },
    'glow': <String, dynamic>{
      'cycleDay': clampInt(rawGlow['cycleDay'], 1, 60, 14),
      'cycleLength': clampInt(rawGlow['cycleLength'], 15, 60, 28),
      'phase': safeStr(rawGlow['phase'], 40, 'Follicular'),
      'skinNotes': safeStr(rawGlow['skinNotes'], 500, ''),
      'amRoutine': safeList(rawGlow['amRoutine'], 30),
      'pmRoutine': safeList(rawGlow['pmRoutine'], 30),
    },
    'money': <String, dynamic>{
      'monthlyIncome': clampNum(rawMoney['monthlyIncome'], 0, 1e12, 0),
      'savingsGoal': clampNum(rawMoney['savingsGoal'], 0, 1e12, 0),
      'savedSoFar': clampNum(rawMoney['savedSoFar'], 0, 1e12, 0),
      'transactions': safeList(rawMoney['transactions'], 500),
    },
    'macroTargets': <String, dynamic>{
      'kcal': clampNum(rawMacros['kcal'], 0, 10000, 1750),
      'protein': clampNum(rawMacros['protein'], 0, 500, 95),
    },
    'meals': <String, dynamic>{
      'Mon': safeList(rawMeals['Mon'], 20),
      'Tue': safeList(rawMeals['Tue'], 20),
      'Wed': safeList(rawMeals['Wed'], 20),
      'Thu': safeList(rawMeals['Thu'], 20),
      'Fri': safeList(rawMeals['Fri'], 20),
      'Sat': safeList(rawMeals['Sat'], 20),
      'Sun': safeList(rawMeals['Sun'], 20),
    },
    'recipes': safeList(p['recipes'], 100),
    'priorities': safeList(p['priorities'], 50),
    'brainDump': safeStr(p['brainDump'], 5000, ''),
    'notes': safeList(p['notes'], 200),
    'journalEntries': safeList(p['journalEntries'], 365),
    'bucketList': safeList(p['bucketList'], 200),
    'workouts': safeList(p['workouts'], 200),
    'library': safeList(p['library'], 200),
    'learning': safeList(p['learning'], 100),
    'trips': safeList(p['trips'], 50),
    'household': safeList(p['household'], 100),
    'groceries': safeList(p['groceries'], 200),
    'people': safeList(p['people'], 200),
    'updatedAt': now,
  };
}

/// Exact collection item sanitizer matching firestore.rules
Map<String, dynamic> sanitizeCollectionItemForDb(
  String colName,
  Map<String, dynamic> item,
  String uid,
) {
  final ownerId = safeNonEmptyStr(uid, 128, 'unknown');
  final updatedAt = DateTime.now().toUtc().toIso8601String();

  switch (colName) {
    case 'tasks':
      return {
        'ownerId': ownerId,
        'day': clampInt(item['day'], 0, 6, 0),
        'time': safeStr(item['time'], 16, ''),
        'title': safeNonEmptyStr(item['title'], 200, 'Untitled task'),
        'color': safeEnum(item['color'], ['pink', 'peach', 'lavender', 'sky', 'sage', 'cream'], 'pink'),
        'done': item['done'] == true,
        'updatedAt': updatedAt,
      };
    case 'habits':
      final rawWeek = item['week'] is List ? item['week'] as List : const [];
      final week = List<int>.generate(
        7,
        (i) => (i < rawWeek.length && (rawWeek[i] == 1 || rawWeek[i] == true)) ? 1 : 0,
      );
      return {
        'ownerId': ownerId,
        'name': safeNonEmptyStr(item['name'], 120, 'Daily habit'),
        'color': safeNonEmptyStr(item['color'], 20, '#D9467A'),
        'doneToday': item['doneToday'] == true,
        'week': week,
        'updatedAt': updatedAt,
      };
    case 'goals':
      return {
        'ownerId': ownerId,
        'title': safeNonEmptyStr(item['title'], 200, '2027 Goal'),
        'area': safeNonEmptyStr(item['area'], 40, 'Growth'),
        'priority': safeEnum(item['priority'], ['P1', 'P2', 'P3'], 'P1'),
        'quarter': safeEnum(item['quarter'], ['Q1', 'Q2', 'Q3', 'Q4'], 'Q1'),
        'deadline': safeStr(item['deadline'], 20, ''),
        'status': safeEnum(item['status'], ['On Track', 'At Risk', 'Completed'], 'On Track'),
        'why': safeStr(item['why'], 600, ''),
        'kpiLabel': safeStr(item['kpiLabel'], 80, 'Progress'),
        'kpiCurrent': clampNum(item['kpiCurrent'], 0, 1e12, 0),
        'kpiTarget': clampNum(item['kpiTarget'], 1, 1e12, 100),
        'kpiUnit': safeStr(item['kpiUnit'], 30, ''),
        'kpiStep': clampNum(item['kpiStep'], 1, 1e12, 1),
        'linkedHabitId': safeStr(item['linkedHabitId'], 128, ''),
        'obstaclePlan': safeStr(item['obstaclePlan'], 600, ''),
        'milestones': safeList(item['milestones'], 50),
        'updatedAt': updatedAt,
      };
    case 'visionPins':
      return {
        'ownerId': ownerId,
        'kind': safeEnum(item['kind'], ['photo', 'quote', 'sticker'], 'photo'),
        'title': safeNonEmptyStr(item['title'], 160, 'My Vision'),
        'caption': safeStr(item['caption'], 600, ''),
        'category': safeNonEmptyStr(item['category'], 50, 'Dream Life'),
        'quarter': safeStr(item['quarter'], 20, '2027'),
        'art': safeStr(item['art'], 350000, ''),
        'bg': safeStr(item['bg'], 20, 'blush'),
        'tall': item['tall'] == true,
        'starred': item['starred'] == true,
        'x': clampNum(item['x'], 0, 100, 10),
        'y': clampNum(item['y'], 0, 100, 10),
        'w': clampNum(item['w'], 8, 80, 40),
        'rot': clampNum(item['rot'], -45, 45, 0),
        'z': clampInt(item['z'], 1, 500, 5),
        'frame': safeEnum(item['frame'], ['polaroid', 'tape', 'pin', 'clean', 'sticky'], 'polaroid'),
        'tape': safeStr(item['tape'], 20, '#F5B8CE'),
        'updatedAt': updatedAt,
      };
    case 'projects':
      return {
        'ownerId': ownerId,
        'title': safeNonEmptyStr(item['title'], 160, 'Untitled project'),
        'desc': safeStr(item['desc'], 400, ''),
        'status': safeEnum(item['status'], ['Planning', 'In progress', 'Done'], 'In progress'),
        'tag': safeStr(item['tag'], 40, 'Personal'),
        'deadline': safeStr(item['deadline'], 30, ''),
        'progress': clampNum(item['progress'], 0, 100, 0),
        'art': safeStr(item['art'], 350000, 'desk'),
        'tasks': safeList(item['tasks'], 100),
        'updatedAt': updatedAt,
      };
    case 'challenges':
      final totalDays = clampInt(item['totalDays'], 1, 366, 30);
      final doneDays = clampInt(item['doneDays'], 0, totalDays, 0);
      return {
        'ownerId': ownerId,
        'title': safeNonEmptyStr(item['title'], 160, 'Challenge'),
        'subtitle': safeStr(item['subtitle'], 240, ''),
        'totalDays': totalDays,
        'doneDays': doneDays,
        'doneToday': item['doneToday'] == true,
        'icon': safeStr(item['icon'], 16, '✨'),
        'color': safeStr(item['color'], 20, '#D9467A'),
        'updatedAt': updatedAt,
      };
    default:
      final clean = deepCopyMap(item);
      clean.remove('id');
      clean['ownerId'] = ownerId;
      clean['updatedAt'] = updatedAt;
      return clean;
  }
}

int calcGoalProgress(Map<String, dynamic> g) {
  final target = (g['kpiTarget'] is num) ? (g['kpiTarget'] as num).toDouble() : 0.0;
  final current = (g['kpiCurrent'] is num) ? (g['kpiCurrent'] as num).toDouble() : 0.0;
  final kpiPct = target > 0 ? ((current / target) * 100).round().clamp(0, 100) : null;
  final ms = g['milestones'] is List ? g['milestones'] as List : const [];
  final msPct = ms.isNotEmpty
      ? ((ms.where((m) => m is Map && m['done'] == true).length / ms.length) * 100).round()
      : null;
  if (kpiPct != null && msPct != null) return ((kpiPct * 0.6) + (msPct * 0.4)).round();
  if (kpiPct != null) return kpiPct;
  if (msPct != null) return msPct;
  return 0;
}

int daysUntilIso(String iso) {
  final parsed = DateTime.tryParse(iso);
  if (parsed == null) return 0;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(parsed.year, parsed.month, parsed.day);
  final diff = target.difference(today).inDays;
  return diff < 0 ? 0 : diff;
}

int daysUntilMmDd(String mmdd) {
  final parts = mmdd.split('-');
  if (parts.length != 2) return 999;
  final m = int.tryParse(parts[0]);
  final d = int.tryParse(parts[1]);
  if (m == null || d == null) return 999;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  var target = DateTime(now.year, m, d);
  if (target.isBefore(today)) target = DateTime(now.year + 1, m, d);
  return target.difference(today).inDays;
}

String formatMoney(num amount, String currency) {
  final n = amount.round();
  final neg = n < 0;
  final s = n.abs().toString();
  String formatted;
  if (s.length <= 3) {
    formatted = s;
  } else {
    final last3 = s.substring(s.length - 3);
    final rest = s.substring(0, s.length - 3);
    final buf = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      if (i > 0 && (rest.length - i) % 2 == 0) buf.write(',');
      buf.write(rest[i]);
    }
    formatted = '${buf.toString()},$last3';
  }
  return '${neg ? '-' : ''}$currency$formatted';
}

Map<String, dynamic> buildStarterTemplate() {
  return <String, dynamic>{
    'profile': <String, dynamic>{
      'userName': 'Aanya',
      'theme': 'blush',
      'lang': 'en',
      'currency': '₹',
      'countdownTitle': 'New Year 2027',
      'countdownDate': '2027-01-01',
      'waterCount': 5,
      'waterGoal': 8,
      'moodToday': 'Calm',
      'bodyMetrics': {'sleep': 7.5, 'steps': 7200, 'energy': 4},
      'routines': {
        'morning': [
          {'id': 'rm1', 'text': 'Warm lemon water + electrolytes', 'mins': 5, 'done': true},
          {'id': 'rm2', 'text': 'Make bed & sunlight by window', 'mins': 5, 'done': true},
          {'id': 'rm3', 'text': '15-min pilates flow / stretch', 'mins': 15, 'done': false},
          {'id': 'rm4', 'text': 'AM Skincare + SPF 50', 'mins': 8, 'done': true},
        ],
        'evening': [
          {'id': 're1', 'text': '10-min room & desk reset', 'mins': 10, 'done': false},
          {'id': 're2', 'text': 'Chamomile tea + phone on DND', 'mins': 15, 'done': false},
          {'id': 're3', 'text': 'Evening journal & plan tomorrow', 'mins': 10, 'done': false},
          {'id': 're4', 'text': 'PM skincare + read in bed', 'mins': 20, 'done': false},
        ],
      },
      'yearMeta': {
        'word': 'RADIANT',
        'mantra': 'I design my days with calm intention — small promises kept daily build my dream life.',
        'themeSong': 'Golden Hour · Slow Mornings',
        'boardBg': 'craft',
        'boardRatio': 'phone',
        'pillars': [
          {'name': 'Career', 'score': 8},
          {'name': 'Finances', 'score': 7},
          {'name': 'Health', 'score': 8},
          {'name': 'Mind', 'score': 7},
          {'name': 'Love & Friends', 'score': 9},
          {'name': 'Travel', 'score': 8},
          {'name': 'Growth', 'score': 7},
          {'name': 'Home', 'score': 8},
        ],
        'quarters': [
          {'q': 'Q1', 'title': 'Foundation & Rhythm', 'focus': 'Lock in daily routines, 75 Soft challenge, and automated savings buffer'},
          {'q': 'Q2', 'title': 'Create & Launch', 'focus': 'Launch my boutique shop, level up design portfolio & take spring recharge trip'},
          {'q': 'Q3', 'title': 'Expand & Travel', 'focus': 'Mediterranean summer trip, French A1 milestone & hit 100 workouts'},
          {'q': 'Q4', 'title': 'Harvest & Glow', 'focus': 'Cross ₹3L savings milestone, winter Milan markets & reflect with gratitude'},
        ],
      },
      'glow': {
        'cycleDay': 14,
        'cycleLength': 28,
        'phase': 'Ovulatory Glow',
        'skinNotes': 'High energy & glowing barrier — stick to gentle cleanser, vitamin C & SPF.',
        'amRoutine': [
          {'id': 'ga1', 'text': 'Gentle Hydrating Cleanser', 'done': true},
          {'id': 'ga2', 'text': 'Vitamin C + Hyaluronic Serum', 'done': true},
          {'id': 'ga3', 'text': 'Barrier Cream + SPF 50 PA++++', 'done': true},
        ],
        'pmRoutine': [
          {'id': 'gp1', 'text': 'Double Cleanse (Balm + Gentle Wash)', 'done': false},
          {'id': 'gp2', 'text': 'Niacinamide / Peptide Serum', 'done': false},
          {'id': 'gp3', 'text': 'Overnight Lip Mask & Silk Pillowcase', 'done': false},
        ],
      },
      'money': {
        'monthlyIncome': 95000,
        'savingsGoal': 300000,
        'savedSoFar': 135000,
        'transactions': [
          {'id': 'tx1', 'title': 'Fresh Produce & Weekly Groceries', 'category': 'Food', 'amount': 6400, 'type': 'expense', 'date': 'Dec 25'},
          {'id': 'tx2', 'title': 'Pilates Studio Monthly Pass', 'category': 'Self Care', 'amount': 4800, 'type': 'expense', 'date': 'Dec 22'},
          {'id': 'tx3', 'title': 'Matcha & Brunch with Friends', 'category': 'Lifestyle', 'amount': 1450, 'type': 'expense', 'date': 'Dec 21'},
          {'id': 'tx4', 'title': 'Auto-Transfer to Freedom Vault', 'category': 'Savings', 'amount': 15000, 'type': 'savings', 'date': 'Dec 18'},
          {'id': 'tx5', 'title': 'Desk Lamp & Ceramic Mug', 'category': 'Home', 'amount': 3200, 'type': 'expense', 'date': 'Dec 15'},
          {'id': 'tx6', 'title': 'Milan Flight Deposit', 'category': 'Travel', 'amount': 12000, 'type': 'expense', 'date': 'Dec 10'},
        ],
      },
      'macroTargets': {'kcal': 1750, 'protein': 95},
      'meals': {
        'Mon': [
          {'id': 'm1', 'slot': 'BREAKFAST', 'title': 'Berry Overnight Oats', 'kcal': 380, 'protein': 24, 'art': 'oats'},
          {'id': 'm2', 'slot': 'LUNCH', 'title': 'Avocado Quinoa Harvest Bowl', 'kcal': 540, 'protein': 32, 'art': 'bowl'},
          {'id': 'm3', 'slot': 'DINNER', 'title': 'Herb Paneer & Warm Greens', 'kcal': 460, 'protein': 29, 'art': 'bowl'},
        ],
        'Tue': [
          {'id': 'm4', 'slot': 'BREAKFAST', 'title': 'Berry Greek Yogurt Parfait', 'kcal': 360, 'protein': 25, 'art': 'oats'},
          {'id': 'm5', 'slot': 'LUNCH', 'title': 'Roasted Sweet Potato Bowl + Matcha', 'kcal': 520, 'protein': 26, 'art': 'bowl'},
        ],
        'Wed': [
          {'id': 'm6', 'slot': 'BREAKFAST', 'title': 'Berry Overnight Oats', 'kcal': 380, 'protein': 24, 'art': 'oats'},
        ],
        'Thu': [
          {'id': 'm7', 'slot': 'LUNCH', 'title': 'Avocado Quinoa Harvest Bowl', 'kcal': 540, 'protein': 32, 'art': 'bowl'},
        ],
        'Fri': [
          {'id': 'm8', 'slot': 'DINNER', 'title': 'Crispy Tofu & Sesame Rice Bowl', 'kcal': 490, 'protein': 28, 'art': 'bowl'},
        ],
        'Sat': [
          {'id': 'm9', 'slot': 'BREAKFAST', 'title': 'Iced Matcha + Berry Oats', 'kcal': 410, 'protein': 22, 'art': 'oats'},
        ],
        'Sun': [
          {'id': 'm10', 'slot': 'LUNCH', 'title': 'Sunday Cozy Brunch Plate', 'kcal': 560, 'protein': 26, 'art': 'bowl'},
        ],
      },
      'recipes': [
        {'id': 'rc1', 'title': 'Berry Overnight Oats', 'kcal': 380, 'protein': 24, 'prep': '5 min', 'art': 'oats', 'ingredients': ['Rolled oats', 'Greek yogurt', 'Fresh strawberries & blueberries', 'Chia seeds', 'Raw honey']},
        {'id': 'rc2', 'title': 'Avocado Quinoa Harvest Bowl', 'kcal': 540, 'protein': 32, 'prep': '20 min', 'art': 'bowl', 'ingredients': ['Cooked quinoa', 'Ripe avocado', 'Roasted sweet potato', 'Chickpeas', 'Microgreens & tahini']},
        {'id': 'rc3', 'title': 'Iced Ceremonial Matcha Latte', 'kcal': 120, 'protein': 6, 'prep': '3 min', 'art': 'desk', 'ingredients': ['Ceremonial matcha powder', 'Oat milk', 'Ice cubes', 'Touch of vanilla']},
      ],
      'priorities': [
        {'id': 'p1', 'text': 'Lock in Q1 financial SIP & savings automation', 'done': false},
        {'id': 'p2', 'text': 'Hit 8 glasses of water + 10k steps daily', 'done': true},
        {'id': 'p3', 'text': 'Ship landing page & first 5 shop product photos', 'done': false},
      ],
      'brainDump': '• Research Milan museum passes\n• Buy ceramic matcha whisk\n• Book dentist appointment for January\n• Organize photos into 2026 album',
      'notes': [
        {'id': 'n1', 'title': 'Soft Life Rules for 2027', 'tag': 'Mindset', 'pinned': true, 'body': '• Protect morning peace before opening notifications.\n• Buy fewer, higher-quality things.\n• Say no gracefully without over-explaining.'},
        {'id': 'n2', 'title': 'Shop Launch Content Ideas', 'tag': 'Work', 'pinned': false, 'body': '• Pack an order with me\n• Sunlit desk routine\n• 2027 Vision Board tour'},
        {'id': 'n3', 'title': 'Weekend Aesthetic Cafes', 'tag': 'Lifestyle', 'pinned': false, 'body': '• Subko Coffee — iced oat matcha\n• Blue Tokai — quiet journal corner'},
      ],
      'journalEntries': [
        {'id': 'j1', 'date': 'Dec 26, 2026', 'mood': 'Grateful', 'gratitude': ['Golden morning light at my desk', 'Heart-to-heart with Riya', 'Hit workout & water goal'], 'entry': 'Entering 2027 with calm clarity instead of pressure. Small daily promises build my dream life.'},
      ],
      'bucketList': [
        {'id': 'b1', 'title': 'Watch golden-hour sunset from a Santorini cliff', 'tag': 'Travel', 'done': false},
        {'id': 'b2', 'title': 'Attend a ceramic pottery & matcha workshop', 'tag': 'Creative', 'done': true},
        {'id': 'b3', 'title': 'Order coffee in Paris speaking only French', 'tag': 'Travel', 'done': false},
        {'id': 'b4', 'title': 'Host a candlelit Sunday dinner for closest friends', 'tag': 'Lifestyle', 'done': false},
        {'id': 'b5', 'title': 'Run a 10K without stopping', 'tag': 'Health', 'done': false},
      ],
      'workouts': [
        {'id': 'w1', 'day': 'Mon', 'title': 'Full Body Pilates Sculpt', 'duration': 45, 'type': 'Pilates', 'done': true},
        {'id': 'w2', 'day': 'Tue', 'title': '12-3-30 Incline Treadmill Walk', 'duration': 35, 'type': 'Cardio', 'done': true},
        {'id': 'w3', 'day': 'Wed', 'title': 'Upper Body & Posture Strength', 'duration': 45, 'type': 'Strength', 'done': false},
        {'id': 'w4', 'day': 'Thu', 'title': 'Slow Yoga & Mobility Flow', 'duration': 30, 'type': 'Yoga', 'done': false},
        {'id': 'w5', 'day': 'Fri', 'title': 'Glutes & Lower Body Sculpt', 'duration': 45, 'type': 'Strength', 'done': false},
        {'id': 'w6', 'day': 'Sat', 'title': 'Morning Park Walk + Matcha', 'duration': 55, 'type': 'Walk', 'done': false},
      ],
      'library': [
        {'id': 'lb1', 'title': 'Atomic Habits', 'author': 'James Clear', 'status': 'Reading', 'progress': 72, 'rating': 5},
        {'id': 'lb2', 'title': 'The Mountain Is You', 'author': 'Brianna Wiest', 'status': 'Finished', 'progress': 100, 'rating': 5},
        {'id': 'lb3', 'title': 'Tomorrow, and Tomorrow, and Tomorrow', 'author': 'Gabrielle Zevin', 'status': 'Want to read', 'progress': 0, 'rating': 0},
      ],
      'learning': [
        {'id': 'ln1', 'title': 'Visual & Product Design Systems', 'platform': 'Self-paced', 'hours': 16, 'targetHours': 25, 'nextStep': 'Design a responsive mobile + desktop dashboard'},
        {'id': 'ln2', 'title': 'French A1 Conversational', 'platform': 'Podcast + App', 'hours': 10, 'targetHours': 30, 'nextStep': 'Practice ordering breakfast & directions'},
        {'id': 'ln3', 'title': 'Personal Wealth & Index Investing', 'platform': 'Books + Notes', 'hours': 7, 'targetHours': 12, 'nextStep': 'Review 2027 SIP allocation & emergency tier'},
      ],
      'trips': [
        {
          'id': 'tr1', 'dest': 'Milan', 'subtitle': 'Winter markets & cafes · Jan 2', 'from': 'DEL', 'to': 'MXP',
          'depart': '18:05', 'arrive': '08:10', 'flight': 'AZ 615', 'seat': '22C', 'daysLeft': 6,
          'budget': 120000, 'saved': 120000, 'art': 'milan',
          'itinerary': [
            {'day': 'Day 1', 'plan': 'Arrive MXP → Espresso at Galleria Vittorio Emanuele II → Duomo rooftop sunset'},
            {'day': 'Day 2', 'plan': 'Brera art district walk → Vintage boutiques → Warm risotto dinner'},
          ],
          'packing': [
            {'text': 'Passport, Schengen visa & flight printouts', 'done': true},
            {'text': 'Long camel wool coat + cashmere scarf', 'done': true},
            {'text': 'Universal EU adapter + powerbank', 'done': false},
          ],
        },
        {
          'id': 'tr2', 'dest': 'Lisbon', 'subtitle': 'Spring solo tram & pastry trip · Apr 18', 'from': 'DEL', 'to': 'LIS',
          'depart': '02:20', 'arrive': '11:45', 'flight': 'TP 209', 'seat': '14F', 'daysLeft': 112,
          'budget': 145000, 'saved': 86000, 'art': 'lisbon',
          'itinerary': [{'day': 'Day 1', 'plan': 'Tram 28 through Alfama → Pastel de nata at sunset'}],
          'packing': [{'text': 'Comfy walking sneakers & trench coat', 'done': false}],
        },
        {
          'id': 'tr3', 'dest': 'Santorini', 'subtitle': 'Summer cliffside sunset escape · Jul 10', 'from': 'DEL', 'to': 'JTR',
          'depart': '04:10', 'arrive': '13:30', 'flight': 'A3 801', 'seat': '08A', 'daysLeft': 195,
          'budget': 165000, 'saved': 54000, 'art': 'santorini',
          'itinerary': [{'day': 'Day 1', 'plan': 'Whitewashed cave suite → Oia golden hour dinner'}],
          'packing': [{'text': 'Flowy white linen dresses & SPF 50', 'done': false}],
        },
      ],
      'household': [
        {'id': 'hh1', 'title': 'Fresh linen bedsheets & pillow covers', 'freq': 'Weekly', 'room': 'Bedroom', 'done': true},
        {'id': 'hh2', 'title': 'Water indoor olive tree & plants', 'freq': 'Weekly', 'room': 'Living', 'done': false},
        {'id': 'hh3', 'title': 'Deep clean fridge & restock glass jars', 'freq': 'Monthly', 'room': 'Kitchen', 'done': false},
        {'id': 'hh4', 'title': 'Pay Wi-Fi, electricity & rent', 'freq': 'Monthly', 'room': 'Admin', 'done': true},
      ],
      'groceries': [
        {'id': 'gr1', 'name': 'Fresh strawberries & blueberries', 'cat': 'Produce', 'done': false},
        {'id': 'gr2', 'name': 'Ripe avocados (2)', 'cat': 'Produce', 'done': false},
        {'id': 'gr3', 'name': 'Greek yogurt & rolled oats', 'cat': 'Dairy & Pantry', 'done': true},
        {'id': 'gr4', 'name': 'Ceremonial matcha powder', 'cat': 'Pantry', 'done': false},
      ],
      'people': [
        {'id': 'pe1', 'name': 'Riya', 'relation': 'Best friend', 'birthday': '01-14', 'gift': 'Matcha whisk set + handmade ceramic mug', 'color': '#E8558A', 'checkedIn': true},
        {'id': 'pe2', 'name': 'Mom', 'relation': 'Family', 'birthday': '03-02', 'gift': 'Pure silk scarf + relaxing spa day', 'color': '#F09A3E', 'checkedIn': true},
        {'id': 'pe3', 'name': 'Dad', 'relation': 'Family', 'birthday': '06-09', 'gift': 'Classic vinyl record / leather watch roll', 'color': '#3E84D8', 'checkedIn': false},
        {'id': 'pe4', 'name': 'Kabir', 'relation': 'Friend', 'birthday': '12-29', 'gift': 'Specialty single-origin coffee box', 'color': '#7D6CE8', 'checkedIn': false},
      ],
    },
    'tasks': [
      {'id': 't1', 'day': 0, 'time': '08:00', 'title': 'Morning sunlight walk + matcha', 'color': 'pink', 'done': true},
      {'id': 't2', 'day': 0, 'time': '10:00', 'title': 'Deep work: Q1 goal milestones & budget', 'color': 'peach', 'done': true},
      {'id': 't3', 'day': 0, 'time': '', 'title': 'Avocado harvest bowl & stretch break', 'color': 'lavender', 'done': false},
      {'id': 't4', 'day': 0, 'time': '', 'title': 'Update 2027 Vision Board & pins', 'color': 'sky', 'done': false},
      {'id': 't5', 'day': 1, 'time': '09:00', 'title': 'Pilates studio session', 'color': 'pink', 'done': false},
      {'id': 't6', 'day': 2, 'time': '', 'title': 'Weekly grocery run & meal prep', 'color': 'sage', 'done': false},
    ],
    'habits': [
      {'id': 'h1', 'name': 'Morning sunlight (15m)', 'color': '#8B6CE8', 'doneToday': true, 'week': [1, 1, 1, 1, 0, 1, 1]},
      {'id': 'h2', 'name': 'Skincare AM & PM', 'color': '#E8558A', 'doneToday': true, 'week': [1, 1, 1, 1, 1, 1, 1]},
      {'id': 'h3', 'name': 'Read 20 pages', 'color': '#3B82F6', 'doneToday': true, 'week': [1, 0, 1, 1, 1, 1, 1]},
      {'id': 'h4', 'name': '10k steps / workout', 'color': '#348A5E', 'doneToday': false, 'week': [1, 1, 0, 1, 1, 1, 0]},
      {'id': 'h5', 'name': 'No phone 1st hour', 'color': '#D98245', 'doneToday': false, 'week': [0, 1, 1, 1, 1, 0, 0]},
    ],
    'goals': [
      {
        'id': 'g1', 'title': 'Build ₹3,00,000 Freedom & Travel Vault', 'area': 'Finance', 'priority': 'P1', 'quarter': 'Q4',
        'deadline': '2027-12-15', 'status': 'On Track',
        'why': 'Financial safety gives me calm confidence to take creative risks and travel guilt-free.',
        'kpiLabel': 'Total Saved', 'kpiCurrent': 135000, 'kpiTarget': 300000, 'kpiUnit': '₹', 'kpiStep': 10000,
        'linkedHabitId': '', 'obstaclePlan': 'Wait 48 hours before impulse buys and move 20% to vault.',
        'milestones': [
          {'id': 'gm1', 'text': 'Auto-debit ₹15,000 SIP every month', 'due': 'Jan 2027', 'done': true},
          {'id': 'gm2', 'text': 'Complete No-Spend January challenge', 'due': 'Jan 2027', 'done': false},
          {'id': 'gm3', 'text': 'Cross ₹2,00,000 milestone', 'due': 'Jul 2027', 'done': false},
        ],
      },
      {
        'id': 'g2', 'title': 'Launch & Scale My Boutique Shop to 50 Orders', 'area': 'Career', 'priority': 'P1', 'quarter': 'Q2',
        'deadline': '2027-06-30', 'status': 'On Track',
        'why': 'Creating independent income with my own hands.',
        'kpiLabel': 'Orders Shipped', 'kpiCurrent': 14, 'kpiTarget': 50, 'kpiUnit': 'orders', 'kpiStep': 5,
        'linkedHabitId': '', 'obstaclePlan': 'Publish 1 behind-the-scenes reel within 30 mins.',
        'milestones': [
          {'id': 'gm5', 'text': 'Finalize branding & packaging', 'due': 'Feb 2027', 'done': true},
          {'id': 'gm6', 'text': 'Fulfill first 25 orders', 'due': 'May 2027', 'done': false},
        ],
      },
      {
        'id': 'g3', 'title': 'Complete 150 Joyful Workouts & Strong Core', 'area': 'Health', 'priority': 'P1', 'quarter': 'Q3',
        'deadline': '2027-12-20', 'status': 'On Track',
        'why': 'High energy and mental resilience start with movement.',
        'kpiLabel': 'Workouts', 'kpiCurrent': 42, 'kpiTarget': 150, 'kpiUnit': 'sessions', 'kpiStep': 1,
        'linkedHabitId': '', 'obstaclePlan': 'Swap for a 20-min walk on low energy days.',
        'milestones': [
          {'id': 'gm9', 'text': 'Lock 4x/week Pilates + Strength split', 'due': 'Jan 2027', 'done': true},
        ],
      },
    ],
    'visionPins': [
      {'id': 'vp1', 'kind': 'photo', 'art': 'santorini', 'title': 'Santorini Golden Hour', 'caption': 'Slow coastal evenings', 'category': 'Travel', 'quarter': 'Q3', 'tall': true, 'starred': true, 'x': 4, 'y': 6, 'w': 44, 'rot': -3, 'z': 4, 'frame': 'polaroid', 'tape': '#F5B8CE'},
      {'id': 'vp2', 'kind': 'quote', 'bg': 'espresso', 'title': 'Main Character Energy', 'caption': '“Quiet consistency beats loud motivation.”', 'category': 'Affirmations', 'quarter': '2027', 'tall': false, 'starred': true, 'x': 52, 'y': 8, 'w': 43, 'rot': 2, 'z': 6, 'frame': 'sticky', 'tape': '#E8D5B7'},
      {'id': 'vp3', 'kind': 'photo', 'art': 'desk', 'title': 'Sunlit Desk', 'caption': 'Calm deep-work mornings', 'category': 'Career & Money', 'quarter': 'Q1', 'tall': false, 'starred': false, 'x': 6, 'y': 42, 'w': 43, 'rot': 2, 'z': 5, 'frame': 'tape', 'tape': '#F3C1D4'},
      {'id': 'vp4', 'kind': 'photo', 'art': 'lifestyle', 'title': 'Peaceful Home', 'caption': 'Minimalist sanctuary', 'category': 'Home', 'quarter': 'Q1', 'tall': true, 'starred': true, 'x': 52, 'y': 38, 'w': 43, 'rot': -2, 'z': 7, 'frame': 'pin', 'tape': '#D9E5D6'},
      {'id': 'vp5', 'kind': 'sticker', 'bg': 'cream', 'title': '✨ 2027 GLOW', 'caption': '', 'category': 'Affirmations', 'quarter': '2027', 'tall': false, 'starred': false, 'x': 32, 'y': 74, 'w': 36, 'rot': -4, 'z': 12, 'frame': 'clean', 'tape': '#F5B8CE'},
    ],
    'projects': [
      {'id': 'pr1', 'title': 'Dream desk setup', 'desc': 'Warm oak desk, cream lamp & ceramic matcha mug', 'status': 'In progress', 'tag': 'Home', 'progress': 70, 'art': 'desk', 'deadline': 'Feb 2027', 'tasks': [{'id': 'pt1', 'text': 'Buy warm desk lamp', 'done': true}, {'id': 'pt2', 'text': 'Mount floating shelf', 'done': false}]},
      {'id': 'pr2', 'title': 'Start my small shop', 'desc': 'Aesthetic packaging & first 25 orders', 'status': 'In progress', 'tag': 'Business', 'progress': 40, 'art': 'shop', 'deadline': 'May 2027', 'tasks': [{'id': 'pt5', 'text': 'Finalize supplier quotes', 'done': true}, {'id': 'pt6', 'text': 'Launch waitlist', 'done': false}]},
      {'id': 'pr3', 'title': 'Mediterranean Escape', 'desc': 'Golden-hour stays & travel budget', 'status': 'Planning', 'tag': 'Travel', 'progress': 30, 'art': 'santorini', 'deadline': 'Jul 2027', 'tasks': [{'id': 'pt17', 'text': 'Track flight alerts', 'done': true}]},
    ],
    'challenges': [
      {'id': 'c1', 'title': '75 Soft Glow-Up', 'subtitle': '45m movement, 3L water, 10 pages daily', 'totalDays': 75, 'doneDays': 31, 'doneToday': false, 'icon': '✨', 'color': '#D9467A'},
      {'id': 'c2', 'title': 'No Spend January', 'subtitle': 'Essentials & memories only', 'totalDays': 31, 'doneDays': 5, 'doneToday': false, 'icon': '💸', 'color': '#2F855A'},
      {'id': 'c3', 'title': '30 Walks with Music', 'subtitle': 'Daily sunset walks', 'totalDays': 30, 'doneDays': 24, 'doneToday': true, 'icon': '🚶', 'color': '#3B82F6'},
    ],
  };
}
