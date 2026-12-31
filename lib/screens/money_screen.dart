import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/planner_models.dart';
import '../services/glowly_cloud_service.dart';
import '../theme/glowly_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/mintday_illustrations.dart';

/// Helper returning (pastelBg, iconFg, iconData) for transaction categories
(Color, Color, IconData) txCategoryVisual(String category, String type, GlowlyPalette palette) {
  if (type == 'income') {
    return (palette.successSoft, palette.accentInk, Icons.south_west_rounded);
  }
  if (type == 'savings') {
    return (palette.mintCard, palette.mintInk, Icons.savings_outlined);
  }
  final lower = category.toLowerCase();
  if (lower.contains('food') || lower.contains('coffee') || lower.contains('dining')) {
    return (palette.peachCard, const Color(0xFFB45309), Icons.local_cafe_rounded);
  }
  if (lower.contains('travel') || lower.contains('transport') || lower.contains('uber')) {
    return (palette.skyCard, palette.skyAccent, Icons.directions_car_filled_rounded);
  }
  if (lower.contains('shop')) {
    return (palette.pastelBg('lavender'), palette.pastelFg('lavender'), Icons.shopping_bag_rounded);
  }
  if (lower.contains('bill') || lower.contains('home')) {
    return (palette.pastelBg('cream'), palette.pastelFg('cream'), Icons.receipt_long_rounded);
  }
  return (palette.peachCard, palette.peachInk, Icons.north_east_rounded);
}

/// Mintday Scalloped Paper Receipt Sheet for any transaction
Future<void> showMintdayReceiptSheet({
  required BuildContext context,
  required GlowlyCloudService cloud,
  required Map<String, dynamic> tx,
  VoidCallback? onEdit,
}) async {
  final palette = cloud.palette;
  final type = (tx['type'] ?? 'expense').toString();
  final amt = (tx['amount'] as num?)?.toDouble() ?? 0;
  final isExp = type == 'expense';
  final cat = (tx['category'] ?? 'Lifestyle').toString();
  final visual = txCategoryVisual(cat, type, palette);
  final cur = cloud.currency;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
    ),
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: palette.inkMuted.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(ctx),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: palette.cardSoft, shape: BoxShape.circle),
                    child: Icon(Icons.chevron_left_rounded, color: palette.ink),
                  ),
                ),
                const Expanded(
                  child: Center(
                    child: Text('Transaction', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    if (onEdit != null) onEdit();
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: palette.cardSoft, shape: BoxShape.circle),
                    child: Icon(Icons.edit_outlined, size: 17, color: palette.ink),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Scalloped Paper Receipt Top Card
            ClipPath(
              clipper: const ScallopedReceiptClipper(scallopRadius: 7.5, topRadius: 24),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 34),
                color: visual.$1,
                child: Column(
                  children: [
                    if (cat.toLowerCase().contains('food') || cat.toLowerCase().contains('coffee'))
                      const MintdayCoffeeArt(size: 74)
                    else
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.72),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(visual.$3, size: 32, color: visual.$2),
                      ),
                    const SizedBox(height: 16),
                    Text(
                      (tx['title'] ?? 'Transaction').toString(),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: palette.ink),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${isExp ? '−' : '+'}${formatMoney(amt, cur)}',
                      style: palette.amount(size: 36, color: palette.ink),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        cat,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.ink),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Receipt Metadata Rows
            _ReceiptRow(label: 'Date', value: (tx['date'] ?? 'Today').toString(), palette: palette),
            Divider(height: 22, color: palette.border),
            _ReceiptRow(label: 'Payment method', value: type == 'income' ? 'Bank Transfer' : 'UPI', palette: palette),
            Divider(height: 22, color: palette.border),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Status', style: TextStyle(fontSize: 13.5, color: palette.inkMuted, fontWeight: FontWeight.w500)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(color: palette.successSoft, borderRadius: BorderRadius.circular(999)),
                  child: Text(
                    isExp ? '✓ Paid' : '✓ Credited',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.accentInk),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB91C1C),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      cloud.updateProfile((p) {
                        final m = Map<String, dynamic>.from(p['money'] as Map? ?? {});
                        m['transactions'] = (m['transactions'] as List? ?? []).where((x) => x is Map && x['id'] != tx['id']).toList();
                        p['money'] = m;
                      }, toastMsg: 'Transaction deleted');
                    },
                    icon: const Icon(Icons.delete_outline_rounded, size: 17),
                    label: const Text('Delete', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
                if (onEdit != null) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.btnDark,
                        foregroundColor: palette.btnDarkText,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        onEdit();
                      },
                      child: const Text('Edit details', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final GlowlyPalette palette;

  const _ReceiptRow({required this.label, required this.value, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 13.5, color: palette.inkMuted, fontWeight: FontWeight.w500)),
        Text(value, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: palette.ink)),
      ],
    );
  }
}

class MoneyScreen extends StatefulWidget {
  final GlowlyCloudService cloud;
  const MoneyScreen({super.key, required this.cloud});

  @override
  State<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends State<MoneyScreen> {
  int _mode = 0; // 0 = Spending, 1 = Savings & Vault
  int _selectedBar = 6; // rightmost (today)
  double _transferAmount = 3000;
  bool _justTransferred = false;

  @override
  Widget build(BuildContext context) {
    final cloud = widget.cloud;
    final palette = cloud.palette;
    final money = cloud.profile['money'] is Map
        ? Map<String, dynamic>.from(cloud.profile['money'] as Map)
        : <String, dynamic>{};
    final txs = (money['transactions'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    final income = (money['monthlyIncome'] as num?)?.toDouble() ?? 0;
    final savingsGoal = ((money['savingsGoal'] as num?)?.toDouble() ?? 1).clamp(1.0, 1e12);
    final savedSoFar = (money['savedSoFar'] as num?)?.toDouble() ?? 0;
    final spent = txs.where((x) => x['type'] == 'expense').fold<double>(0, (a, b) => a + ((b['amount'] as num?)?.toDouble() ?? 0));
    final extraInc = txs.where((x) => x['type'] == 'income').fold<double>(0, (a, b) => a + ((b['amount'] as num?)?.toDouble() ?? 0));
    final totalBudget = (income + extraInc).clamp(0.0, 1e12);
    final left = (totalBudget - spent).clamp(0.0, 1e12);
    final vaultPct = (savedSoFar / savingsGoal).clamp(0.0, 1.0);
    final toGo = (savingsGoal - savedSoFar).clamp(0.0, 1e12);
    final cur = cloud.currency;

    final now = DateTime.now();
    const monthsFull = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    const monthsShort = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const wdShort = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    const wdFull = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

    // Distribute expense transactions across 7 rhythm bars deterministically
    final expenseTxs = txs.where((t) => t['type'] == 'expense').toList();
    final barBuckets = List<List<Map<String, dynamic>>>.generate(7, (_) => []);
    for (int i = 0; i < expenseTxs.length; i++) {
      final dText = (expenseTxs[i]['date'] ?? '').toString().toLowerCase();
      final idx = dText.contains('today')
          ? 6
          : dText.contains('yesterday')
              ? 5
              : (6 - ((i + 1) % 7)).clamp(0, 6);
      barBuckets[idx].add(expenseTxs[i]);
    }
    final barTotals = barBuckets
        .map((b) => b.fold<double>(0, (a, e) => a + ((e['amount'] as num?)?.toDouble() ?? 0)))
        .toList();
    final maxBar = barTotals.fold<double>(100, (a, b) => math.max(a, b));
    final selectedBarTotal = barTotals[_selectedBar];
    final selectedBarCount = barBuckets[_selectedBar].length;
    final selectedDate = now.subtract(Duration(days: 6 - _selectedBar));
    final selectedDayHeading = _selectedBar == 6
        ? 'Today'
        : '${wdFull[selectedDate.weekday - 1]}, ${selectedDate.day} ${monthsShort[selectedDate.month - 1]}';
    final shareOfMonth = spent > 0 ? ((selectedBarTotal / spent) * 100).round() : 0;

    // Category totals for "The bigger picture"
    final catTotals = <String, double>{};
    for (final e in expenseTxs) {
      final c = (e['category'] ?? 'General').toString();
      catTotals[c] = (catTotals[c] ?? 0) + ((e['amount'] as num?)?.toDouble() ?? 0);
    }
    final sortedCats = catTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 114),
      children: [
        // Top Mintday Header Row
        Row(
          children: [
            Expanded(
              child: Text(
                _mode == 0 ? 'Spending' : 'Savings',
                style: palette.serif(size: 30),
              ),
            ),
            GestureDetector(
              onTap: () => _openSettingsSheet(context, cloud),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: palette.card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: palette.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${monthsFull[now.month - 1]} ${now.year}',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.ink),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: palette.inkMuted),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _openTxSheet(context, cloud),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: palette.btnDark, shape: BoxShape.circle),
                child: Icon(Icons.add_rounded, size: 20, color: palette.btnDarkText),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Mintday Segmented Switcher (Spending | Savings & Vault)
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: palette.cardSoft,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            children: [
              Expanded(
                child: _ModeTab(
                  label: 'Spending & Rhythm',
                  active: _mode == 0,
                  palette: palette,
                  onTap: () => setState(() => _mode = 0),
                ),
              ),
              Expanded(
                child: _ModeTab(
                  label: 'Savings & Move Money',
                  active: _mode == 1,
                  palette: palette,
                  onTap: () => setState(() => _mode = 1),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (_mode == 0) ...[
          // SKY BLUE "YOUR DAILY RHYTHM" BAR CHART CARD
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
                          Text(selectedDayHeading, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: palette.ink)),
                          const SizedBox(height: 4),
                          AnimatedMoneyText(
                            amount: selectedBarTotal,
                            currency: cur,
                            style: palette.amount(size: 32, color: palette.ink),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '$selectedBarCount purchases · $shareOfMonth% of this month',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: palette.ink.withValues(alpha: 0.62)),
                          ),
                        ],
                      ),
                    ),
                    const MintdayCoffeeArt(size: 68),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 120,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(7, (i) {
                      final d = now.subtract(Duration(days: 6 - i));
                      final active = _selectedBar == i;
                      final val = barTotals[i];
                      final h = val <= 0 ? 18.0 : (22.0 + 52.0 * (val / maxBar)).clamp(22.0, 74.0);
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _selectedBar = i),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 240),
                                curve: Curves.easeOutCubic,
                                width: active ? 24 : 20,
                                height: h,
                                decoration: BoxDecoration(
                                  color: active ? palette.skyAccent : palette.skyBarMuted,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                wdShort[d.weekday - 1],
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: palette.ink.withValues(alpha: active ? 0.9 : 0.45),
                                ),
                              ),
                              const SizedBox(height: 3),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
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

          // MONTHLY SPENDING + BUDGET BAR
          GlowlyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('MONTHLY SPENDING', style: palette.eyebrow()),
                          const SizedBox(height: 4),
                          AnimatedMoneyText(
                            amount: spent,
                            currency: cur,
                            style: palette.amount(size: 28, color: palette.ink),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _openSettingsSheet(context, cloud),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: palette.cardSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Budget ${formatMoney(totalBudget, cur)}',
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.ink),
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.edit_outlined, size: 13, color: palette.inkMuted),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: totalBudget > 0 ? (spent / totalBudget).clamp(0.0, 1.0) : 0.0,
                    minHeight: 7,
                    backgroundColor: palette.cardSoft,
                    color: palette.success,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${formatMoney(left, cur)} left in your budget',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: palette.inkMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ALL TRANSACTIONS (Tap any for Scalloped Paper Receipt!)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Purchases & activity', style: palette.serif(size: 19)),
              Text('${txs.length} entries', style: TextStyle(fontSize: 12, color: palette.inkMuted)),
            ],
          ),
          const SizedBox(height: 10),
          if (txs.isEmpty)
            GlowlyCard(
              child: Center(child: Text('No transactions yet — tap + above 💸', style: TextStyle(color: palette.inkMuted))),
            )
          else
            ...txs.map((tx) {
              final type = (tx['type'] ?? 'expense').toString();
              final amt = (tx['amount'] as num?)?.toDouble() ?? 0;
              final isExp = type == 'expense';
              final visual = txCategoryVisual((tx['category'] ?? '').toString(), type, palette);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GlowlyCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  radius: 22,
                  onTap: () => showMintdayReceiptSheet(
                    context: context,
                    cloud: cloud,
                    tx: tx,
                    onEdit: () => _openTxSheet(context, cloud, existing: tx),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(color: visual.$1, borderRadius: BorderRadius.circular(14)),
                        child: Icon(visual.$3, size: 20, color: visual.$2),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text((tx['title'] ?? '').toString(), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                            Text('${tx['category'] ?? 'General'} · ${tx['date'] ?? 'Today'}',
                                style: TextStyle(fontSize: 11.5, color: palette.inkMuted)),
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

          if (sortedCats.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('The bigger picture', style: palette.serif(size: 19)),
                Text('This month', style: TextStyle(fontSize: 12, color: palette.inkMuted)),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: sortedCats.map((entry) {
                final v = txCategoryVisual(entry.key, 'expense', palette);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                  decoration: BoxDecoration(
                    color: palette.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: palette.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 8, height: 8, decoration: BoxDecoration(color: v.$2, shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Text(entry.key, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: palette.inkMuted)),
                      const SizedBox(width: 10),
                      Text(formatMoney(entry.value, cur), style: palette.amount(size: 13, color: palette.ink)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 18),

          // Compact Preview Card linking straight to Savings Vault tab (also keeps '2027 Freedom Vault' visible)
          GlowlyCard(
            color: palette.peachCard,
            onTap: () => setState(() => _mode = 1),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('YOUR GOAL', style: palette.eyebrow(color: palette.peachInk.withValues(alpha: 0.6))),
                      const SizedBox(height: 3),
                      Text('2027 Freedom Vault', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: palette.peachInk)),
                      const SizedBox(height: 4),
                      Text(
                        '${formatMoney(savedSoFar, cur)} of ${formatMoney(savingsGoal, cur)} · ${(vaultPct * 100).round()}% saved',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: palette.peachInk.withValues(alpha: 0.72)),
                      ),
                    ],
                  ),
                ),
                const MintdayCameraArt(size: 62),
              ],
            ),
          ),
        ] else ...[
          // WARM PEACH "YOUR GOAL" SAVINGS HERO CARD (EXACT MINTDAY CAMERA FUND)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: palette.peachCard,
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
                          Text('YOUR GOAL', style: palette.eyebrow(color: palette.peachInk.withValues(alpha: 0.6))),
                          const SizedBox(height: 4),
                          Text('2027 Freedom Vault', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: palette.peachInk)),
                          const SizedBox(height: 8),
                          AnimatedMoneyText(
                            amount: savedSoFar,
                            currency: cur,
                            style: palette.amount(size: 32, color: palette.peachInk),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'of ${formatMoney(savingsGoal, cur)}',
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: palette.peachInk.withValues(alpha: 0.68)),
                          ),
                        ],
                      ),
                    ),
                    const MintdayCameraArt(size: 86),
                  ],
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: vaultPct,
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.6),
                    color: palette.btnDark,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${(vaultPct * 100).round()}% saved', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: palette.peachInk)),
                    Text('${formatMoney(toGo, cur)} to go', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: palette.peachInk.withValues(alpha: 0.72))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // INTERACTIVE "MOVE MONEY" CARD
          Text('Move money', style: palette.serif(size: 20)),
          const SizedBox(height: 10),
          GlowlyCard(
            color: palette.cardSoft,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: palette.mintCard, borderRadius: BorderRadius.circular(13)),
                  child: Icon(Icons.account_balance_wallet_outlined, size: 19, color: palette.mintInk),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Available balance', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                      Text('Glowly wallet', style: TextStyle(fontSize: 11.5, color: palette.inkMuted)),
                    ],
                  ),
                ),
                AnimatedMoneyText(
                  amount: left,
                  currency: cur,
                  style: palette.amount(size: 16, color: palette.ink),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          GlowlyCard(
            color: palette.cardSoft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Transfer amount', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: palette.inkMuted)),
                const SizedBox(height: 4),
                AnimatedMoneyText(
                  amount: _transferAmount,
                  currency: cur,
                  style: palette.amount(size: 32, color: palette.ink),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [1000.0, 3000.0, 6000.0].map((amt) {
                    final sel = _transferAmount == amt;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: amt == 6000.0 ? 0 : 8),
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _transferAmount = amt;
                            _justTransferred = false;
                          }),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            decoration: BoxDecoration(
                              color: sel ? palette.mintCard : palette.card,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              formatMoney(amt, cur),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: sel ? palette.mintInk : palette.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // DEEP FOREST CTA BUTTON ("Transfer to Vault" -> "✓ Transfer complete")
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: palette.btnDark,
                foregroundColor: palette.btnDarkText,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
              onPressed: () async {
                final ok = await cloud.updateProfile((p) {
                  final mm = Map<String, dynamic>.from(p['money'] as Map? ?? {});
                  mm['savedSoFar'] = ((mm['savedSoFar'] as num?)?.toDouble() ?? 0) + _transferAmount;
                  final list = List<Map<String, dynamic>>.from(
                    (mm['transactions'] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)),
                  );
                  list.insert(0, {
                    'id': genId('tx'),
                    'title': 'Vault Transfer',
                    'category': 'Savings',
                    'amount': _transferAmount,
                    'type': 'savings',
                    'date': 'Today',
                  });
                  mm['transactions'] = list;
                  p['money'] = mm;
                }, toastMsg: 'Moved ${formatMoney(_transferAmount, cur)} to Vault ✓');
                if (ok && mounted) {
                  setState(() => _justTransferred = true);
                }
              },
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Text(
                  _justTransferred ? '✓ Transfer complete' : 'Move ${formatMoney(_transferAmount, cur)} to Vault',
                  key: ValueKey(_justTransferred),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // 10-BLOCK SEGMENTED MONTHLY PLAN CARD (EXACT MINTDAY MONTHLY PLAN)
          GlowlyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Freedom Vault Plan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(color: palette.successSoft, borderRadius: BorderRadius.circular(999)),
                      child: Text(
                        '✓ On track',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.accentInk),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('Saved so far', style: TextStyle(fontSize: 12, color: palette.inkMuted)),
                const SizedBox(height: 4),
                AnimatedMoneyText(
                  amount: savedSoFar,
                  currency: cur,
                  style: palette.amount(size: 30, color: palette.ink),
                ),
                const SizedBox(height: 14),
                SegmentedMeter(
                  progress: vaultPct,
                  segments: 10,
                  activeColor: palette.success,
                  inactiveColor: palette.cardSoft,
                  height: 42,
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${(vaultPct * 100).round()}% saved', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                    Text('Target ${formatMoney(savingsGoal, cur)}', style: TextStyle(fontSize: 12, color: palette.inkMuted)),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(height: 1, color: palette.border),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Monthly spending', style: TextStyle(fontSize: 13, color: palette.inkMuted)),
                    Text(formatMoney(spent, cur), style: palette.amount(size: 14, color: palette.ink)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Budget remaining', style: TextStyle(fontSize: 13, color: palette.inkMuted)),
                    Text(formatMoney(left, cur), style: palette.amount(size: 14, color: palette.ink)),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.btnDark,
                      foregroundColor: palette.btnDarkText,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                    onPressed: () => _openSettingsSheet(context, cloud),
                    child: Text(
                      _justTransferred ? '✓ Savings updated · Edit target' : 'Edit Vault Goal & Budget',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _openSettingsSheet(BuildContext context, GlowlyCloudService cloud) async {
    final m = Map<String, dynamic>.from(cloud.profile['money'] as Map? ?? {});
    final incCtrl = TextEditingController(text: '${m['monthlyIncome'] ?? 0}');
    final savedCtrl = TextEditingController(text: '${m['savedSoFar'] ?? 0}');
    final goalCtrl = TextEditingController(text: '${m['savingsGoal'] ?? 0}');
    String cur = cloud.currency;

    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Edit Income & Vault 💸',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: incCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monthly Income / Budget')),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: TextField(controller: savedCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Saved So Far'))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: goalCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Vault Goal'))),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: ['₹', '\$', '€', '£']
                  .map((c) => ChoiceChip(
                        label: Text(c),
                        selected: cur == c,
                        onSelected: (_) => setS(() => cur = c),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 16),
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
                  p['currency'] = cur;
                  final mm = Map<String, dynamic>.from(p['money'] as Map? ?? {});
                  mm['monthlyIncome'] = clampNum(incCtrl.text, 0, 1e12, 0);
                  mm['savedSoFar'] = clampNum(savedCtrl.text, 0, 1e12, 0);
                  mm['savingsGoal'] = clampNum(goalCtrl.text, 0, 1e12, 0);
                  p['money'] = mm;
                }, toastMsg: 'Money settings updated 💸');
              },
              child: const Text('Save Money Settings'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openTxSheet(BuildContext context, GlowlyCloudService cloud, {Map<String, dynamic>? existing}) async {
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final amtCtrl = TextEditingController(text: existing != null ? '${existing['amount'] ?? 0}' : '');
    final dateCtrl = TextEditingController(text: existing?['date']?.toString() ?? 'Today');
    String type = (existing?['type'] ?? 'expense').toString();
    String cat = (existing?['category'] ?? 'Food').toString();
    const cats = ['Food', 'Transport', 'Lifestyle', 'Self Care', 'Home', 'Travel', 'Bills', 'Shopping', 'Income', 'Savings'];

    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: existing == null ? 'Log Transaction 💸' : 'Edit Transaction',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: titleCtrl, autofocus: existing == null, decoration: const InputDecoration(labelText: 'Description')),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount'))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Date'))),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: ['expense', 'income', 'savings'].contains(type) ? type : 'expense',
              decoration: const InputDecoration(labelText: 'Type'),
              items: const [
                DropdownMenuItem(value: 'expense', child: Text('Expense (−)')),
                DropdownMenuItem(value: 'income', child: Text('Extra Income (+)')),
                DropdownMenuItem(value: 'savings', child: Text('Savings Vault (+)')),
              ],
              onChanged: (v) => setS(() => type = v ?? 'expense'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: cats.contains(cat) ? cat : 'Food',
              decoration: const InputDecoration(labelText: 'Category'),
              items: cats.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setS(() => cat = v ?? 'Food'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: cloud.palette.btnDark,
                foregroundColor: cloud.palette.btnDarkText,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
              onPressed: () {
                final title = titleCtrl.text.trim();
                final amt = clampNum(amtCtrl.text, 0, 1e12, 0);
                if (title.isEmpty) return;
                Navigator.pop(ctx);
                cloud.updateProfile((p) {
                  final mm = Map<String, dynamic>.from(p['money'] as Map? ?? {});
                  final list = List<Map<String, dynamic>>.from(
                    (mm['transactions'] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)),
                  );
                  if (existing != null) {
                    final idx = list.indexWhere((x) => x['id'] == existing['id']);
                    if (idx >= 0) {
                      list[idx] = {...list[idx], 'title': title, 'amount': amt, 'type': type, 'category': cat, 'date': dateCtrl.text.trim()};
                    }
                  } else {
                    list.insert(0, {'id': genId('tx'), 'title': title, 'amount': amt, 'type': type, 'category': cat, 'date': dateCtrl.text.trim()});
                    if (type == 'savings') {
                      mm['savedSoFar'] = ((mm['savedSoFar'] as num?)?.toDouble() ?? 0) + amt;
                    }
                  }
                  mm['transactions'] = list;
                  p['money'] = mm;
                }, toastMsg: existing == null ? 'Logged 💸' : 'Updated 💸');
              },
              child: Text(existing == null ? 'Add Transaction' : 'Save Changes'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  final String label;
  final bool active;
  final GlowlyPalette palette;
  final VoidCallback onTap;

  const _ModeTab({
    required this.label,
    required this.active,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? palette.card : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          boxShadow: active
              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))]
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
            color: active ? palette.ink : palette.inkMuted,
          ),
        ),
      ),
    );
  }
}
