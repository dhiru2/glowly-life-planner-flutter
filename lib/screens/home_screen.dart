import 'package:flutter/material.dart';
import '../models/planner_models.dart';
import '../services/glowly_cloud_service.dart';
import '../theme/glowly_theme.dart';
import '../widgets/common_widgets.dart';

class HomeScreen extends StatefulWidget {
  final GlowlyCloudService cloud;
  final int selectedDayOffset;
  final ValueChanged<int> onSelectDay;
  final ValueChanged<String> onNavigate;

  const HomeScreen({
    super.key,
    required this.cloud,
    required this.selectedDayOffset,
    required this.onSelectDay,
    required this.onNavigate,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _quickTaskCtrl = TextEditingController();
  String _quickTime = '';
  String _quickColor = 'pink';

  @override
  void dispose() {
    _quickTaskCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cloud = widget.cloud;
    final p = cloud.profile;
    final palette = cloud.palette;
    final isHi = cloud.isHi;
    final now = DateTime.now();
    final greet = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    final daysLeft = daysUntilIso((p['countdownDate'] ?? '2027-01-01').toString());
    final dayTasks = cloud.tasks
        .where((t) => (t['day'] is num ? (t['day'] as num).round() : 0) == widget.selectedDayOffset)
        .toList()
      ..sort((a, b) => ((a['time'] ?? '').toString().isEmpty ? '99:99' : a['time'].toString())
          .compareTo((b['time'] ?? '').toString().isEmpty ? '99:99' : b['time'].toString()));

    final doneTasks = dayTasks.where((t) => t['done'] == true).length;
    final doneHabits = cloud.habits.where((h) => h['doneToday'] == true).length;
    final totalItems = dayTasks.length + cloud.habits.length;
    final totalDone = doneTasks + doneHabits;
    final pct = totalItems > 0 ? (totalDone / totalItems) : 0.0;

    final waterCount = clampInt(p['waterCount'], 0, 30, 0);
    final waterGoal = clampInt(p['waterGoal'], 1, 30, 8);
    final waterPct = (waterCount / waterGoal).clamp(0.0, 1.0);

    final money = p['money'] is Map ? Map<String, dynamic>.from(p['money'] as Map) : <String, dynamic>{};
    final txs = (money['transactions'] as List? ?? []).whereType<Map>().toList();
    final spent = txs.where((x) => x['type'] == 'expense').fold<double>(0, (a, b) => a + ((b['amount'] as num?)?.toDouble() ?? 0));
    final extraInc = txs.where((x) => x['type'] == 'income').fold<double>(0, (a, b) => a + ((b['amount'] as num?)?.toDouble() ?? 0));
    final leftToSpend = (((money['monthlyIncome'] as num?)?.toDouble() ?? 0) + extraInc - spent).clamp(0, 1e12);

    final topGoal = cloud.goals.isNotEmpty ? cloud.goals.first : null;
    final topGoalPct = topGoal != null ? calcGoalProgress(topGoal) : 0;
    final topPin = cloud.visionPins.firstWhere(
      (vp) => vp['kind'] == 'photo',
      orElse: () => cloud.visionPins.isNotEmpty ? cloud.visionPins.first : <String, dynamic>{},
    );
    final topChallenge = cloud.challenges.isNotEmpty ? cloud.challenges.first : null;

    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final dateStr = '${weekdays[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        // Calm Editorial Hero
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Text(dateStr, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: palette.inkMuted)),
                      InkWell(
                        borderRadius: BorderRadius.circular(99),
                        onTap: () => _editCountdown(context, cloud),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(color: palette.accentSoft, borderRadius: BorderRadius.circular(99)),
                          child: Text(
                            '✨ $daysLeft ${isHi ? 'din' : 'days'} · ${p['countdownTitle'] ?? '2027'}',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: palette.accentInk),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('$greet, ', style: palette.serif(size: 38)),
                      GestureDetector(
                        onTap: () => _editUserName(context, cloud),
                        child: Text(
                          (p['userName'] ?? 'Friend').toString(),
                          style: palette.serif(size: 38, italic: true, color: palette.accent),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isHi ? 'Apna glow-up, ek sukoon bhara din ek baar mein' : 'Your glow-up, one calm day at a time',
                    style: TextStyle(fontSize: 12.5, color: palette.inkMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 56,
              height: 56,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: pct,
                    strokeWidth: 4.5,
                    backgroundColor: palette.border,
                    color: palette.accent,
                    strokeCap: StrokeCap.round,
                  ),
                  Text('${(pct * 100).round()}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // 7-Day Date Strip
        SizedBox(
          height: 68,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 7,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final d = now.add(Duration(days: i));
              final active = widget.selectedDayOffset == i;
              final openCount = cloud.tasks.where((t) => (t['day'] ?? 0) == i && t['done'] != true).length;
              return GestureDetector(
                onTap: () => widget.onSelectDay(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 54,
                  decoration: BoxDecoration(
                    color: active ? palette.btnDark : palette.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: active ? Colors.transparent : palette.border),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        weekdays[d.weekday - 1],
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: (active ? palette.btnDarkText : palette.inkMuted).withValues(alpha: 0.78),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${d.day}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: active ? palette.btnDarkText : palette.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: openCount > 0 ? palette.accent : Colors.transparent,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),

        // Inline Quick Task Composer (Optional Time)
        GlowlyCard(
          padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(color: palette.accentSoft, shape: BoxShape.circle),
                    child: Icon(Icons.add_rounded, size: 17, color: palette.accent),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _quickTaskCtrl,
                      decoration: InputDecoration(
                        hintText: isHi ? 'Aaj kya plan hai? Task likho...' : "What's on your mind today?",
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onSubmitted: (_) => _addQuickTask(cloud),
                    ),
                  ),
                ],
              ),
              Divider(height: 10, color: palette.border),
              Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () async {
                      final picked = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                      if (picked != null) {
                        setState(() {
                          _quickTime = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                        });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: palette.cardSoft, borderRadius: BorderRadius.circular(10)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.schedule_rounded, size: 13, color: palette.inkMuted),
                          const SizedBox(width: 4),
                          Text(_quickTime.isEmpty ? '+ Time' : _quickTime, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: palette.inkMuted)),
                          if (_quickTime.isNotEmpty) ...[
                            const SizedBox(width: 4),
                            GestureDetector(
                              onTap: () => setState(() => _quickTime = ''),
                              child: Icon(Icons.close, size: 12, color: palette.inkMuted),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ...['pink', 'peach', 'lavender', 'sky', 'sage'].map((c) {
                    final sel = _quickColor == c;
                    return GestureDetector(
                      onTap: () => setState(() => _quickColor = c),
                      child: Container(
                        width: 20,
                        height: 20,
                        margin: const EdgeInsets.only(right: 5),
                        decoration: BoxDecoration(
                          color: palette.pastelBg(c),
                          shape: BoxShape.circle,
                          border: Border.all(color: sel ? palette.ink : palette.border, width: sel ? 2 : 1),
                        ),
                      ),
                    );
                  }),
                  const Spacer(),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.btnDark,
                      foregroundColor: palette.btnDarkText,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => _addQuickTask(cloud),
                    child: const Text('Add', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Today's Tasks Card
        GlowlyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isHi ? 'Aaj ka plan' : "Today's plan", style: palette.serif(size: 24)),
                      Text('$doneTasks/${dayTasks.length} completed', style: TextStyle(fontSize: 11.5, color: palette.inkMuted)),
                    ],
                  ),
                  TextButton(
                    onPressed: () => widget.onNavigate('plan'),
                    child: Text('Weekly →', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.accent)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (dayTasks.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      isHi ? 'Aaj ke liye koi task nahi — upar se add karo ✨' : 'A calm, open day — add your first intention above ✨',
                      style: TextStyle(fontSize: 13, color: palette.inkMuted),
                    ),
                  ),
                )
              else
                ...dayTasks.map((task) {
                  final done = task['done'] == true;
                  final col = (task['color'] ?? 'pink').toString();
                  final tm = (task['time'] ?? '').toString();
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: palette.pastelBg(col),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: palette.pastelFg(col).withValues(alpha: 0.14)),
                    ),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => cloud.saveItem('tasks', {...task, 'done': !done}),
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: done ? palette.btnDark : Colors.transparent,
                              border: Border.all(
                                color: done ? palette.btnDark : palette.pastelFg(col).withValues(alpha: 0.55),
                                width: 1.8,
                              ),
                            ),
                            child: done ? Icon(Icons.check, size: 13, color: palette.btnDarkText) : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => cloud.saveItem('tasks', {...task, 'done': !done}),
                            child: Text(
                              (task['title'] ?? '').toString(),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: palette.pastelFg(col).withValues(alpha: done ? 0.55 : 1),
                                decoration: done ? TextDecoration.lineThrough : null,
                              ),
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => showTaskEditorSheet(context: context, cloud: cloud, existing: task),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              tm.isEmpty ? '+ time' : tm,
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: palette.pastelFg(col)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () => cloud.deleteItem('tasks', task['id'].toString()),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(Icons.delete_outline_rounded, size: 17, color: palette.pastelFg(col).withValues(alpha: 0.55)),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // One-Tap Habits Strip
        GlowlyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(isHi ? 'Daily Habits' : 'Habits', style: palette.serif(size: 24)),
                  TextButton(
                    onPressed: () => widget.onNavigate('habits'),
                    child: Text('Matrix →', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.accent)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: cloud.habits.map((hb) {
                  final done = hb['doneToday'] == true;
                  final c = parseHexColor((hb['color'] ?? '#D9467A').toString());
                  return InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: () {
                      final wk = List<int>.from((hb['week'] as List? ?? [0, 0, 0, 0, 0, 0, 0]).map((e) => e == 1 ? 1 : 0));
                      while (wk.length < 7) {
                        wk.add(0);
                      }
                      wk[6] = done ? 0 : 1;
                      cloud.saveItem('habits', {...hb, 'doneToday': !done, 'week': wk});
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                      decoration: BoxDecoration(
                        color: done ? c : palette.cardSoft,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: done ? Colors.transparent : palette.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                            size: 15,
                            color: done ? Colors.white : c,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            (hb['name'] ?? '').toString(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: done ? Colors.white : palette.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Sleek Hydration Card
        GlowlyCard(
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(color: const Color(0xFFE7F2FD), borderRadius: BorderRadius.circular(13)),
                    child: const Icon(Icons.water_drop_rounded, color: Color(0xFF2563EB), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(isHi ? 'Paani tracker' : 'Hydration', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                        Text('${(waterCount * 0.25).toStringAsFixed(2)}L · $waterCount/$waterGoal glasses',
                            style: TextStyle(fontSize: 12, color: palette.inkMuted)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.edit_outlined, size: 18, color: palette.inkMuted),
                    onPressed: () => _editWaterGoal(context, cloud),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: waterPct,
                  minHeight: 8,
                  backgroundColor: palette.cardSoft,
                  color: const Color(0xFF2563EB),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    width: 44,
                    height: 38,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => cloud.updateProfile((pr) => pr['waterCount'] = (waterCount - 1).clamp(0, 30)),
                      child: const Text('−', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(38),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => cloud.updateProfile((pr) => pr['waterCount'] = (waterCount + 1).clamp(0, 30)),
                      child: const Text('+1 Glass Water 💧', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 2x2 Modern Life Glance Grid
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.32,
          children: [
            GlowlyCard(
              onTap: () => widget.onNavigate('money'),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('MONEY', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1, color: palette.inkMuted)),
                      Icon(Icons.account_balance_wallet_outlined, size: 16, color: palette.inkMuted),
                    ],
                  ),
                  Text(formatMoney(leftToSpend, cloud.currency), style: palette.serif(size: 26), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(isHi ? 'Baaki budget' : 'Left this month', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: palette.success)),
                ],
              ),
            ),
            GlowlyCard(
              onTap: () => widget.onNavigate('goals'),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('TOP GOAL', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1, color: palette.inkMuted)),
                      Text('$topGoalPct%', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: palette.accent)),
                    ],
                  ),
                  Text(
                    topGoal != null ? (topGoal['title'] ?? '').toString() : 'Set your first goal',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.25),
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(value: topGoalPct / 100, minHeight: 5, backgroundColor: palette.cardSoft, color: palette.accent),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => widget.onNavigate('year'),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    GlowlyArtImage(art: topPin['art']?.toString() ?? 'santorini'),
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xBD000000)],
                        ),
                      ),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('VISION BOARD', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 1, color: Colors.white70)),
                          Text('${cloud.visionPins.length} pins · 2027', style: palette.serif(size: 20, color: Colors.white)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            GlowlyCard(
              onTap: () => widget.onNavigate('challenges'),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('CHALLENGE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1, color: palette.inkMuted)),
                      Text((topChallenge?['icon'] ?? '🔥').toString()),
                    ],
                  ),
                  Text((topChallenge?['title'] ?? 'Start a streak').toString(),
                      maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  Text(
                    topChallenge != null ? 'Day ${topChallenge['doneDays']}/${topChallenge['totalDays']}' : 'Tap to start',
                    style: TextStyle(fontSize: 11, color: palette.inkMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _addQuickTask(GlowlyCloudService cloud) async {
    final t = _quickTaskCtrl.text.trim();
    if (t.isEmpty) return;
    _quickTaskCtrl.clear();
    final tm = _quickTime;
    setState(() => _quickTime = '');
    await cloud.saveItem(
      'tasks',
      {'day': widget.selectedDayOffset, 'time': tm, 'title': t, 'color': _quickColor, 'done': false},
      toastMsg: 'Added to your plan ✨',
    );
  }

  Future<void> _editUserName(BuildContext context, GlowlyCloudService cloud) async {
    final ctrl = TextEditingController(text: (cloud.profile['userName'] ?? '').toString());
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Your Name',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'First name')),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              final v = ctrl.text.trim();
              if (v.isEmpty) return;
              Navigator.pop(ctx);
              cloud.updateProfile((p) => p['userName'] = v, toastMsg: 'Name updated ✨');
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _editCountdown(BuildContext context, GlowlyCloudService cloud) async {
    final titleCtrl = TextEditingController(text: (cloud.profile['countdownTitle'] ?? '').toString());
    final dateCtrl = TextEditingController(text: (cloud.profile['countdownDate'] ?? '2027-01-01').toString());
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Edit Countdown',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Event name')),
          const SizedBox(height: 10),
          TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)')),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              Navigator.pop(ctx);
              cloud.updateProfile((p) {
                p['countdownTitle'] = titleCtrl.text.trim();
                p['countdownDate'] = dateCtrl.text.trim();
              }, toastMsg: 'Countdown updated ✨');
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _editWaterGoal(BuildContext context, GlowlyCloudService cloud) async {
    final goalCtrl = TextEditingController(text: '${cloud.profile['waterGoal'] ?? 8}');
    final countCtrl = TextEditingController(text: '${cloud.profile['waterCount'] ?? 0}');
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Edit Hydration Goal 💧',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: TextField(controller: countCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Today (glasses)'))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: goalCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Daily goal (1-30)'))),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              Navigator.pop(ctx);
              cloud.updateProfile((p) {
                p['waterGoal'] = clampInt(goalCtrl.text, 1, 30, 8);
                p['waterCount'] = clampInt(countCtrl.text, 0, 30, 0);
              }, toastMsg: 'Water goal saved 💧');
            },
            child: const Text('Save Hydration'),
          ),
        ],
      ),
    );
  }
}
