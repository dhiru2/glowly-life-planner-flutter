import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/planner_models.dart';
import '../services/glowly_cloud_service.dart';
import '../widgets/common_widgets.dart';
import '../widgets/mintday_illustrations.dart';
import 'money_screen.dart';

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
  String _quickColor = 'sage';
  bool _hideBalance = false;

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
    final dayPct = totalItems > 0 ? (totalDone / totalItems).clamp(0.0, 1.0) : 0.0;

    final waterCount = clampInt(p['waterCount'], 0, 30, 0);
    final waterGoal = clampInt(p['waterGoal'], 1, 30, 8);
    final waterPct = (waterCount / waterGoal).clamp(0.0, 1.0);

    final money = p['money'] is Map ? Map<String, dynamic>.from(p['money'] as Map) : <String, dynamic>{};
    final txs = (money['transactions'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    final incomeBase = (money['monthlyIncome'] as num?)?.toDouble() ?? 0;
    final extraInc = txs.where((x) => x['type'] == 'income').fold<double>(0, (a, b) => a + ((b['amount'] as num?)?.toDouble() ?? 0));
    final totalIncome = incomeBase + extraInc;
    final spent = txs.where((x) => x['type'] == 'expense').fold<double>(0, (a, b) => a + ((b['amount'] as num?)?.toDouble() ?? 0));
    final leftToSpend = (totalIncome - spent).clamp(0.0, 1e12).toDouble();
    final budgetPct = totalIncome > 0 ? ((spent / totalIncome) * 100).round().clamp(0, 100) : 0;

    final savedSoFar = (money['savedSoFar'] as num?)?.toDouble() ?? 0;
    final savingsGoal = ((money['savingsGoal'] as num?)?.toDouble() ?? 1).clamp(1.0, 1e12);
    final vaultPct = (savedSoFar / savingsGoal).clamp(0.0, 1.0);

    final topPin = cloud.visionPins.firstWhere(
      (vp) => vp['kind'] == 'photo',
      orElse: () => cloud.visionPins.isNotEmpty ? cloud.visionPins.first : <String, dynamic>{},
    );

    const weekdaysShort = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    const weekdaysFull = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const monthsFull = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    final selectedDate = now.add(Duration(days: widget.selectedDayOffset));
    final selectedDateLabel = widget.selectedDayOffset == 0
        ? (isHi ? 'Aaj · ${selectedDate.day} ${months[selectedDate.month - 1]}' : 'Today · ${selectedDate.day} ${months[selectedDate.month - 1]}')
        : '${weekdaysFull[selectedDate.weekday - 1]}, ${selectedDate.day} ${months[selectedDate.month - 1]}';
    final monthPillLabel = '${monthsFull[now.month - 1]} ${now.year}';

    // Daily rhythm heights for 7 days based on task counts + activity
    final dayCounts = List<int>.generate(7, (i) {
      final list = cloud.tasks.where((t) => (t['day'] is num ? (t['day'] as num).round() : 0) == i).toList();
      return list.length;
    });
    final maxDayCount = dayCounts.fold<int>(2, (a, b) => math.max(a, b));

    final cur = cloud.currency;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
      children: [
        // 1. MINTDAY SIGNATURE LIME HERO CARD ("Available now" + Wallet Illustration)
        GestureDetector(
          onTap: () => widget.onNavigate('money'),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 16, 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [palette.mintCard, palette.mintCardDeep],
              ),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                isHi ? 'Available now · ${(p['userName'] ?? 'Friend')}' : 'Available now',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: palette.mintInk.withValues(alpha: 0.78),
                                ),
                              ),
                              const SizedBox(width: 6),
                              GestureDetector(
                                onTap: () => setState(() => _hideBalance = !_hideBalance),
                                child: Icon(
                                  _hideBalance ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                  size: 16,
                                  color: palette.mintInk.withValues(alpha: 0.65),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          AnimatedMoneyText(
                            amount: leftToSpend,
                            currency: cur,
                            hidden: _hideBalance,
                            style: palette.amount(size: 34, color: palette.mintInk),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              GestureDetector(
                                onTap: () => _editCountdown(context, cloud),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '$monthPillLabel · $daysLeft d',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: palette.mintInk,
                                        ),
                                      ),
                                      const SizedBox(width: 3),
                                      Icon(Icons.keyboard_arrow_down_rounded, size: 15, color: palette.mintInk),
                                    ],
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () => _editUserName(context, cloud),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Hi, ${(p['userName'] ?? 'Friend')}',
                                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.mintInk),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    const MintdayWalletArt(size: 86),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.42),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.72),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.south_west_rounded, size: 15, color: palette.mintInk),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Income', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: palette.mintInk.withValues(alpha: 0.72))),
                                  AnimatedMoneyText(
                                    amount: totalIncome,
                                    currency: cur,
                                    hidden: _hideBalance,
                                    style: palette.amount(size: 14, color: palette.mintInk, weight: FontWeight.w800),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.42),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.72),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.north_east_rounded, size: 15, color: palette.mintInk),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Expenses', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: palette.mintInk.withValues(alpha: 0.72))),
                                  AnimatedMoneyText(
                                    amount: spent,
                                    currency: cur,
                                    hidden: _hideBalance,
                                    style: palette.amount(size: 14, color: palette.mintInk, weight: FontWeight.w800),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // 2. MINTDAY 2-COLUMN SPLIT PASTEL CARDS (Sky Blue Spending + Warm Peach Savings)
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => widget.onNavigate('money'),
                child: Container(
                  height: 172,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: palette.skyCard,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Spending', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: palette.ink)),
                          Icon(Icons.north_east_rounded, size: 16, color: palette.ink.withValues(alpha: 0.65)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      AnimatedMoneyText(
                        amount: spent,
                        currency: cur,
                        hidden: _hideBalance,
                        style: palette.amount(size: 22, color: palette.ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$budgetPct% of budget',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: palette.ink.withValues(alpha: 0.62)),
                      ),
                      const Spacer(),
                      MintdaySparkline(
                        values: const [18, 22, 16, 26, 24, 34, 29],
                        color: palette.skyAccent,
                        height: 44,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => widget.onNavigate('money'),
                child: Container(
                  height: 172,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: palette.peachCard,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Savings', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: palette.peachInk)),
                          Icon(Icons.north_east_rounded, size: 16, color: palette.peachInk.withValues(alpha: 0.65)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      AnimatedMoneyText(
                        amount: savedSoFar,
                        currency: cur,
                        hidden: _hideBalance,
                        style: palette.amount(size: 22, color: palette.peachInk),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Freedom vault',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: palette.peachInk.withValues(alpha: 0.65)),
                      ),
                      const Spacer(),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${(vaultPct * 100).round()}%',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: palette.peachInk),
                            ),
                          ),
                          const Spacer(),
                          const MintdayCameraArt(size: 66),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 3. INTERACTIVE SKY-BLUE "YOUR DAILY RHYTHM" 7-DAY PLANNER CARD
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: palette.skyCard,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('YOUR DAILY RHYTHM', style: palette.eyebrow(color: palette.ink.withValues(alpha: 0.6))),
                        const SizedBox(height: 4),
                        Text(selectedDateLabel, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: palette.ink)),
                        const SizedBox(height: 4),
                        Text(
                          '${(dayPct * 100).round()}% done',
                          style: palette.amount(size: 30, color: palette.ink),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$doneTasks/${dayTasks.length} tasks · $doneHabits/${cloud.habits.length} habits',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: palette.ink.withValues(alpha: 0.62)),
                        ),
                      ],
                    ),
                  ),
                  const MintdayCoffeeArt(size: 66),
                ],
              ),
              const SizedBox(height: 18),
              // 7 Tappable Mintday Vertical Rhythm Bars
              SizedBox(
                height: 118,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (i) {
                    final d = now.add(Duration(days: i));
                    final active = widget.selectedDayOffset == i;
                    final count = dayCounts[i];
                    final ratio = count == 0 ? 0.24 : (0.34 + 0.66 * (count / maxDayCount)).clamp(0.32, 1.0);
                    final barHeight = 68.0 * ratio;

                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => widget.onSelectDay(i),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutCubic,
                              width: active ? 24 : 20,
                              height: barHeight,
                              decoration: BoxDecoration(
                                color: active ? palette.skyAccent : palette.skyBarMuted,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              weekdaysShort[d.weekday - 1],
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: palette.ink.withValues(alpha: active ? 0.9 : 0.48),
                              ),
                            ),
                            const SizedBox(height: 3),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: active ? palette.btnDark : Colors.transparent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${d.day}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: active ? palette.btnDarkText : palette.ink.withValues(alpha: 0.72),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 4. INLINE QUICK TASK COMPOSER + TODAY'S PLAN
        GlowlyCard(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(color: palette.navActivePill, shape: BoxShape.circle),
                    child: Icon(Icons.add_rounded, size: 18, color: palette.navActiveInk),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _quickTaskCtrl,
                      decoration: InputDecoration(
                        hintText: isHi ? 'Aaj kya plan hai? Task likho...' : "Add a task for $selectedDateLabel...",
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
              Divider(height: 12, color: palette.border),
              Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () async {
                      final picked = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                      if (picked != null) {
                        setState(() {
                          _quickTime = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                        });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(color: palette.cardSoft, borderRadius: BorderRadius.circular(999)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.schedule_rounded, size: 13, color: palette.inkMuted),
                          const SizedBox(width: 4),
                          Text(_quickTime.isEmpty ? '+ Time' : _quickTime, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.inkMuted)),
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
                  ...['sage', 'sky', 'peach', 'lavender', 'cream'].map((c) {
                    final sel = _quickColor == c;
                    return GestureDetector(
                      onTap: () => setState(() => _quickColor = c),
                      child: Container(
                        width: 21,
                        height: 21,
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
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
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

        // Today's Tasks List
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(isHi ? 'Aaj ka plan' : "Today's plan", style: palette.serif(size: 20)),
            TextButton(
              onPressed: () => widget.onNavigate('plan'),
              child: Text('Weekly →', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.accent)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (dayTasks.isEmpty)
          GlowlyCard(
            child: Center(
              child: Text(
                isHi ? 'Aaj koi task nahi — upar se add karo ✨' : 'A calm, open day — add your first task above ✨',
                style: TextStyle(fontSize: 13, color: palette.inkMuted),
              ),
            ),
          )
        else
          ...dayTasks.map((task) {
            final done = task['done'] == true;
            final col = (task['color'] ?? 'sage').toString();
            final tm = (task['time'] ?? '').toString();
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlowlyCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                radius: 22,
                color: done ? palette.cardSoft : palette.card,
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => cloud.saveItem('tasks', {...task, 'done': !done}),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: done ? palette.btnDark : palette.pastelBg(col),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          done ? Icons.check_rounded : Icons.circle_outlined,
                          size: 18,
                          color: done ? palette.btnDarkText : palette.pastelFg(col),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => cloud.saveItem('tasks', {...task, 'done': !done}),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (task['title'] ?? '').toString(),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: palette.ink.withValues(alpha: done ? 0.45 : 1),
                                decoration: done ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            if (tm.isNotEmpty)
                              Text(tm, style: TextStyle(fontSize: 11.5, color: palette.inkMuted)),
                          ],
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => showTaskEditorSheet(context: context, cloud: cloud, existing: task),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: palette.cardSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          tm.isEmpty ? '+ time' : 'Edit',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: palette.inkMuted),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () => cloud.deleteItem('tasks', task['id'].toString()),
                      child: Padding(
                        padding: const EdgeInsets.all(5),
                        child: Icon(Icons.delete_outline_rounded, size: 18, color: palette.inkMuted.withValues(alpha: 0.7)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 16),

        // 5. MINTDAY RECENT ACTIVITY (Tapping opens Scalloped Receipt Sheet!)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(isHi ? 'Recent activity' : 'Recent activity', style: palette.serif(size: 20)),
            TextButton(
              onPressed: () => widget.onNavigate('money'),
              child: Text('See all', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: palette.accent)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (txs.isEmpty)
          GlowlyCard(
            onTap: () => widget.onNavigate('money'),
            child: Center(
              child: Text('Tap to log your first expense or income 💸', style: TextStyle(color: palette.inkMuted)),
            ),
          )
        else
          ...txs.take(3).map((tx) {
            final type = (tx['type'] ?? 'expense').toString();
            final amt = (tx['amount'] as num?)?.toDouble() ?? 0;
            final isExp = type == 'expense';
            final iconMeta = txCategoryVisual((tx['category'] ?? '').toString(), type, palette);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlowlyCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                radius: 22,
                onTap: () => showMintdayReceiptSheet(context: context, cloud: cloud, tx: tx),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(color: iconMeta.$1, borderRadius: BorderRadius.circular(14)),
                      child: Icon(iconMeta.$3, size: 20, color: iconMeta.$2),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text((tx['title'] ?? '').toString(), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                          Text('${tx['category'] ?? 'General'} · ${tx['date'] ?? 'Today'}', style: TextStyle(fontSize: 11.5, color: palette.inkMuted)),
                        ],
                      ),
                    ),
                    Text(
                      '${isExp ? '−' : '+'}${formatMoney(amt, cur)}',
                      style: palette.amount(
                        size: 14.5,
                        color: isExp ? palette.ink : palette.success,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 16),

        // 6. HABITS + HYDRATION (WITH MINTDAY 10-BLOCK SEGMENTED METER)
        GlowlyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(isHi ? 'Daily Habits' : 'Daily Habits', style: palette.serif(size: 19)),
                  GestureDetector(
                    onTap: () => widget.onNavigate('habits'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: palette.successSoft, borderRadius: BorderRadius.circular(999)),
                      child: Text(
                        '✓ $doneHabits/${cloud.habits.length} done',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: palette.accentInk),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: cloud.habits.map((hb) {
                  final done = hb['doneToday'] == true;
                  return InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () {
                      final wk = List<int>.from((hb['week'] as List? ?? [0, 0, 0, 0, 0, 0, 0]).map((e) => e == 1 ? 1 : 0));
                      while (wk.length < 7) {
                        wk.add(0);
                      }
                      wk[6] = done ? 0 : 1;
                      cloud.saveItem('habits', {...hb, 'doneToday': !done, 'week': wk});
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                      decoration: BoxDecoration(
                        color: done ? palette.mintCard : palette.cardSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                            size: 15,
                            color: done ? palette.mintInk : palette.inkMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            (hb['name'] ?? '').toString(),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: done ? palette.mintInk : palette.ink,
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
        const SizedBox(height: 14),

        // Hydration Card with Mintday 10-Block Segmented Meter
        GlowlyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: palette.skyCard, borderRadius: BorderRadius.circular(14)),
                    child: Icon(Icons.water_drop_rounded, color: palette.skyAccent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(isHi ? 'Paani tracker' : 'Hydration', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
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
              const SizedBox(height: 14),
              SegmentedMeter(
                progress: waterPct,
                segments: 10,
                activeColor: palette.skyAccent,
                inactiveColor: palette.cardSoft,
                height: 28,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  SizedBox(
                    width: 46,
                    height: 42,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      ),
                      onPressed: () => cloud.updateProfile((pr) => pr['waterCount'] = (waterCount - 1).clamp(0, 30)),
                      child: const Text('−', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.btnDark,
                        foregroundColor: palette.btnDarkText,
                        minimumSize: const Size.fromHeight(42),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      ),
                      onPressed: () => cloud.updateProfile((pr) => pr['waterCount'] = (waterCount + 1).clamp(0, 30)),
                      child: const Text('+1 Glass Water 💧', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 7. VISION BOARD CARD + LIFE SPACES QUICK CHIPS
        GestureDetector(
          onTap: () => widget.onNavigate('year'),
          child: SizedBox(
            height: 134,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  GlowlyArtImage(art: topPin['art']?.toString() ?? 'santorini'),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x22000000), Color(0xC80D2016)],
                      ),
                    ),
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('2027 VISION BOARD', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: Colors.white70)),
                              const SizedBox(height: 3),
                              Text('${cloud.visionPins.length} pins · Drag & arrange your wallpaper',
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
                            ],
                          ),
                        ),
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: const Icon(Icons.north_east_rounded, size: 18, color: Color(0xFF0E251B)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Quick Jump to Life Spaces (Travel, Library, Learning, Household, Groceries, People)
        Text('EXPLORE ALL LIFE SPACES', style: palette.eyebrow()),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in [
              ('goals', 'Goals', Icons.track_changes_rounded),
              ('projects', 'Projects', Icons.folder_outlined),
              ('travel', 'Travel', Icons.flight_takeoff_rounded),
              ('library', 'Library', Icons.menu_book_outlined),
              ('learning', 'Learning', Icons.school_outlined),
              ('groceries', 'Groceries', Icons.shopping_bag_outlined),
              ('household', 'Household', Icons.cottage_outlined),
              ('people', 'People', Icons.people_outline_rounded),
            ])
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => widget.onNavigate(item.$1),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                  decoration: BoxDecoration(
                    color: palette.card,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: palette.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(item.$3, size: 14, color: palette.accent),
                      const SizedBox(width: 6),
                      Text(item.$2, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.ink)),
                    ],
                  ),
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
            style: FilledButton.styleFrom(
              backgroundColor: cloud.palette.btnDark,
              foregroundColor: cloud.palette.btnDarkText,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            ),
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
            style: FilledButton.styleFrom(
              backgroundColor: cloud.palette.btnDark,
              foregroundColor: cloud.palette.btnDarkText,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            ),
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
            style: FilledButton.styleFrom(
              backgroundColor: cloud.palette.btnDark,
              foregroundColor: cloud.palette.btnDarkText,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            ),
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
