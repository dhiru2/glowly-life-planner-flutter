import 'package:flutter_test/flutter_test.dart';
import 'package:glowly_life_planner/models/planner_models.dart';
import 'package:glowly_life_planner/services/glowly_cloud_service.dart';
import 'package:glowly_life_planner/main.dart';
import 'package:glowly_life_planner/widgets/common_widgets.dart';

void main() {
  test('All 21 life planner sections are mapped into 5 Life Spaces', () {
    final ids = kLifeSpaces.expand((s) => s.items.map((i) => i.id)).toSet();
    expect(kLifeSpaces.length, 5);
    expect(ids.length, 21);
    expect(ids.containsAll(['home', 'plan', 'habits', 'routines', 'notes', 'journal', 'year', 'goals', 'projects', 'bucket', 'challenges', 'workouts', 'meals', 'glow', 'money', 'travel', 'library', 'learning', 'household', 'groceries', 'people']), isTrue);
  });

  test('Firestore schema sanitizers strictly match firestore.rules bounds and keys', () {
    final dirty = <String, dynamic>{
      'id': 'strip_me',
      'rogueKey': true,
      'userName': '   ',
      'theme': 'bad',
      'lang': 'de',
      'waterCount': 99,
      'waterGoal': 0,
      'bodyMetrics': {'sleep': 40, 'steps': -5, 'energy': 99, 'extra': 1},
      'money': {'monthlyIncome': -10, 'savingsGoal': 50000, 'savedSoFar': 10000, 'transactions': [], 'extra': 1},
    };
    final clean = sanitizeProfileForDb(dirty, 'uid_abc');
    expect(clean.containsKey('id'), isFalse);
    expect(clean.containsKey('rogueKey'), isFalse);
    expect(clean['ownerId'], 'uid_abc');
    expect(clean['userName'], 'Friend');
    expect(clean['theme'], 'blush');
    expect(clean['lang'], 'en');
    expect(clean['waterCount'], 30);
    expect(clean['waterGoal'], 1);
    expect((clean['bodyMetrics'] as Map)['energy'], 10);
    expect((clean['money'] as Map)['monthlyIncome'], 0);

    final task = sanitizeCollectionItemForDb('tasks', {'day': 9, 'title': '', 'color': 'bad', 'done': true, 'extra': 1}, 'uid_abc');
    expect(task.keys.toSet(), {'ownerId', 'day', 'time', 'title', 'color', 'done', 'updatedAt'});
    expect(task['day'], 6);
    expect(task['color'], 'pink');
  });

  testWidgets('GlowlyApp boots into Mintday shell and navigates across spaces', (tester) async {
    final cloud = GlowlyCloudService();
    await tester.pumpWidget(GlowlyApp(cloud: cloud));
    await tester.pumpAndSettle();

    expect(find.text('glowly'), findsOneWidget);
    expect(find.text('Available now'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Vision'), findsOneWidget);
    expect(find.text('Money'), findsWidgets);

    // Switch to Money tab via floating dock
    await tester.tap(find.text('Money').last);
    await tester.pumpAndSettle();
    expect(find.text('Spending'), findsOneWidget);
    expect(find.text('YOUR DAILY RHYTHM'), findsOneWidget);

    // Switch to Savings & Move Money sub-tab
    await tester.tap(find.text('Savings & Move Money'));
    await tester.pumpAndSettle();
    expect(find.text('2027 Freedom Vault'), findsOneWidget);
    expect(find.text('Move money'), findsOneWidget);

    // Switch to Vision tab and verify upgraded Vision Board studio
    await tester.tap(find.text('Vision').last);
    await tester.pumpAndSettle();
    expect(find.text('Vision Board'), findsWidgets);
    expect(find.text('Magic Layout'), findsOneWidget);
    expect(find.text('Wallpaper View'), findsOneWidget);

    // Switch to Gallery & 2027 Blueprint tabs
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    expect(find.text('Starred ★'), findsOneWidget);

    await tester.tap(find.text('2027 Blueprint'));
    await tester.pumpAndSettle();
    expect(find.text('WORD OF 2027'), findsOneWidget);
  });
}
