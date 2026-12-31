import 'package:flutter/material.dart';
import '../models/planner_models.dart';
import '../services/glowly_cloud_service.dart';
import '../widgets/common_widgets.dart';

class MoneyScreen extends StatelessWidget {
  final GlowlyCloudService cloud;
  const MoneyScreen({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    final palette = cloud.palette;
    final money = cloud.profile['money'] is Map
        ? Map<String, dynamic>.from(cloud.profile['money'] as Map)
        : <String, dynamic>{};
    final txs = (money['transactions'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    final income = (money['monthlyIncome'] as num?)?.toDouble() ?? 0;
    final savingsGoal = (money['savingsGoal'] as num?)?.toDouble() ?? 1;
    final savedSoFar = (money['savedSoFar'] as num?)?.toDouble() ?? 0;
    final spent = txs.where((x) => x['type'] == 'expense').fold<double>(0, (a, b) => a + ((b['amount'] as num?)?.toDouble() ?? 0));
    final extraInc = txs.where((x) => x['type'] == 'income').fold<double>(0, (a, b) => a + ((b['amount'] as num?)?.toDouble() ?? 0));
    final left = (income + extraInc - spent).clamp(0, 1e12);
    final vaultPct = savingsGoal > 0 ? (savedSoFar / savingsGoal).clamp(0.0, 1.0) : 0.0;
    final cur = cloud.currency;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'MONEY & FREEDOM VAULT',
          title: 'Money',
          subtitle: cloud.isHi ? 'Income, savings vault, aur har expense edit karo' : 'Track your monthly budget, savings vault & every transaction',
          trailing: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: palette.btnDark,
              foregroundColor: palette.btnDarkText,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
            ),
            onPressed: () => _openTxSheet(context, cloud),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Log', style: TextStyle(fontSize: 12)),
          ),
        ),

        // Budget Hero Card
        GlowlyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('LEFT TO SPEND', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1.1, color: palette.inkMuted)),
                  TextButton.icon(
                    onPressed: () => _openSettingsSheet(context, cloud),
                    icon: Icon(Icons.edit_outlined, size: 15, color: palette.accent),
                    label: Text('Edit Budget', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.accent)),
                  ),
                ],
              ),
              Text(formatMoney(left, cur), style: palette.serif(size: 42)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: palette.cardSoft, borderRadius: BorderRadius.circular(14)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Income', style: TextStyle(fontSize: 11, color: palette.inkMuted)),
                          const SizedBox(height: 2),
                          Text(formatMoney(income + extraInc, cur), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: palette.accentSoft, borderRadius: BorderRadius.circular(14)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Spent', style: TextStyle(fontSize: 11, color: palette.accentInk)),
                          const SizedBox(height: 2),
                          Text(formatMoney(spent, cur), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: palette.accentInk)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Savings Vault Card
        GlowlyCard(
          onTap: () => _openSettingsSheet(context, cloud),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('2027 Freedom Vault', style: palette.serif(size: 22)),
                  Text('${(vaultPct * 100).round()}%', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: palette.success)),
                ],
              ),
              const SizedBox(height: 6),
              Text('${formatMoney(savedSoFar, cur)} saved of ${formatMoney(savingsGoal, cur)}', style: TextStyle(fontSize: 12.5, color: palette.inkMuted)),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(value: vaultPct, minHeight: 8, backgroundColor: palette.cardSoft, color: palette.success),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Transactions List
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Transactions', style: palette.serif(size: 24)),
            Text('${txs.length} entries', style: TextStyle(fontSize: 12, color: palette.inkMuted)),
          ],
        ),
        const SizedBox(height: 10),
        if (txs.isEmpty)
          GlowlyCard(child: Center(child: Text('No transactions yet — tap + Log above 💸', style: TextStyle(color: palette.inkMuted))))
        else
          ...txs.map((tx) {
            final type = (tx['type'] ?? 'expense').toString();
            final amt = (tx['amount'] as num?)?.toDouble() ?? 0;
            final color = type == 'expense' ? palette.accent : palette.success;
            final sign = type == 'expense' ? '−' : '+';
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlowlyCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => _openTxSheet(context, cloud, existing: tx),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: type == 'expense' ? palette.accentSoft : palette.successSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        type == 'savings'
                            ? Icons.savings_outlined
                            : type == 'income'
                                ? Icons.arrow_downward_rounded
                                : Icons.arrow_upward_rounded,
                        size: 18,
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text((tx['title'] ?? '').toString(), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                          Text('${tx['category'] ?? 'General'} · ${tx['date'] ?? 'Today'}', style: TextStyle(fontSize: 11.5, color: palette.inkMuted)),
                        ],
                      ),
                    ),
                    Text('$sign${formatMoney(amt, cur)}', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: color)),
                    IconButton(
                      icon: Icon(Icons.delete_outline_rounded, size: 18, color: palette.inkMuted),
                      onPressed: () {
                        cloud.updateProfile((p) {
                          final m = Map<String, dynamic>.from(p['money'] as Map? ?? {});
                          m['transactions'] = (m['transactions'] as List? ?? []).where((x) => x is Map && x['id'] != tx['id']).toList();
                          p['money'] = m;
                        }, toastMsg: 'Transaction deleted');
                      },
                    ),
                  ],
                ),
              ),
            );
          }),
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
              children: ['₹', '\$', '€', '£'].map((c) => ChoiceChip(
                label: Text(c),
                selected: cur == c,
                onSelected: (_) => setS(() => cur = c),
              )).toList(),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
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
    const cats = ['Food', 'Lifestyle', 'Self Care', 'Home', 'Travel', 'Bills', 'Shopping', 'Income', 'Savings'];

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
              style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
              onPressed: () {
                final title = titleCtrl.text.trim();
                final amt = clampNum(amtCtrl.text, 0, 1e12, 0);
                if (title.isEmpty) return;
                Navigator.pop(ctx);
                cloud.updateProfile((p) {
                  final mm = Map<String, dynamic>.from(p['money'] as Map? ?? {});
                  final list = List<Map<String, dynamic>>.from((mm['transactions'] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)));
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
