import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/planner_models.dart';
import '../services/glowly_cloud_service.dart';
import '../theme/glowly_theme.dart';

class SpaceItemDef {
  final String id;
  final String name;
  final IconData icon;
  const SpaceItemDef(this.id, this.name, this.icon);
}

class LifeSpaceDef {
  final String id;
  final String label;
  final String hiLabel;
  final IconData icon;
  final List<SpaceItemDef> items;
  const LifeSpaceDef({
    required this.id,
    required this.label,
    required this.hiLabel,
    required this.icon,
    required this.items,
  });
}

const List<LifeSpaceDef> kLifeSpaces = [
  LifeSpaceDef(
    id: 'today',
    label: 'Today',
    hiLabel: 'Aaj',
    icon: Icons.home_rounded,
    items: [
      SpaceItemDef('home', 'Focus', Icons.home_rounded),
      SpaceItemDef('plan', 'Weekly Plan', Icons.calendar_today_rounded),
      SpaceItemDef('habits', 'Habits', Icons.water_drop_outlined),
      SpaceItemDef('routines', 'Routines', Icons.wb_sunny_outlined),
      SpaceItemDef('notes', 'Notes', Icons.description_outlined),
      SpaceItemDef('journal', 'Journal', Icons.auto_stories_outlined),
    ],
  ),
  LifeSpaceDef(
    id: 'vision',
    label: 'Vision',
    hiLabel: 'Vision',
    icon: Icons.auto_awesome_rounded,
    items: [
      SpaceItemDef('year', 'Vision Board', Icons.auto_awesome_rounded),
      SpaceItemDef('goals', 'Goals', Icons.track_changes_rounded),
      SpaceItemDef('projects', 'Projects', Icons.folder_outlined),
      SpaceItemDef('bucket', 'Bucket List', Icons.star_outline_rounded),
    ],
  ),
  LifeSpaceDef(
    id: 'wellness',
    label: 'Wellness',
    hiLabel: 'Self Care',
    icon: Icons.favorite_border_rounded,
    items: [
      SpaceItemDef('challenges', 'Challenges', Icons.emoji_events_outlined),
      SpaceItemDef('workouts', 'Workouts', Icons.fitness_center_rounded),
      SpaceItemDef('meals', 'Meals', Icons.restaurant_outlined),
      SpaceItemDef('glow', 'Glow & Cycle', Icons.nightlight_round_outlined),
    ],
  ),
  LifeSpaceDef(
    id: 'money',
    label: 'Money',
    hiLabel: 'Money',
    icon: Icons.account_balance_wallet_outlined,
    items: [
      SpaceItemDef('money', 'Money & Vault', Icons.account_balance_wallet_outlined),
    ],
  ),
  LifeSpaceDef(
    id: 'life',
    label: 'Life',
    hiLabel: 'Lifestyle',
    icon: Icons.grid_view_rounded,
    items: [
      SpaceItemDef('travel', 'Travel', Icons.flight_takeoff_rounded),
      SpaceItemDef('library', 'Library', Icons.menu_book_outlined),
      SpaceItemDef('learning', 'Learning', Icons.school_outlined),
      SpaceItemDef('household', 'Household', Icons.cottage_outlined),
      SpaceItemDef('groceries', 'Groceries', Icons.shopping_bag_outlined),
      SpaceItemDef('people', 'People', Icons.people_outline_rounded),
    ],
  ),
];

LifeSpaceDef spaceForSection(String sectionId) {
  return kLifeSpaces.firstWhere(
    (s) => s.items.any((it) => it.id == sectionId),
    orElse: () => kLifeSpaces.first,
  );
}

class GlowlyCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;
  final double radius;
  final bool showBorder;

  const GlowlyCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.onTap,
    this.radius = 26,
    this.showBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = color ?? theme.cardTheme.color ?? theme.colorScheme.surface;
    final isTinted = color != null && color != theme.cardTheme.color;
    final borderColor = (theme.cardTheme.shape is RoundedRectangleBorder)
        ? ((theme.cardTheme.shape as RoundedRectangleBorder).side.color)
        : theme.dividerColor.withValues(alpha: 0.1);

    final box = Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: (showBorder || !isTinted) ? Border.all(color: borderColor) : null,
        boxShadow: isTinted
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: theme.brightness == Brightness.dark ? 0.24 : 0.035),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Padding(padding: padding, child: child),
    );

    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: box,
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final GlowlyPalette palette;
  final String kicker;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const SectionHeader({
    super.key,
    required this.palette,
    required this.kicker,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (kicker.isNotEmpty) ...[
                  Text(kicker.toUpperCase(), style: palette.eyebrow()),
                  const SizedBox(height: 3),
                ],
                Text(title, style: palette.serif(size: 30)),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: TextStyle(fontSize: 12.5, color: palette.inkMuted, height: 1.35),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class GlowlyArtImage extends StatelessWidget {
  final String? art;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const GlowlyArtImage({
    super.key,
    required this.art,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final key = (art ?? '').trim();
    Widget img;
    if (key.startsWith('data:image/')) {
      try {
        final comma = key.indexOf(',');
        final bytes = base64Decode(key.substring(comma + 1));
        img = Image.memory(bytes, width: width, height: height, fit: fit);
      } catch (_) {
        img = Image.asset(kPresetAssetPaths['desk']!, width: width, height: height, fit: fit);
      }
    } else if (key.startsWith('http://') || key.startsWith('https://')) {
      img = Image.network(
        key,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => Image.asset(kPresetAssetPaths['desk']!, width: width, height: height, fit: fit),
      );
    } else {
      final cleaned = key.replaceAll('/assets/', '').replaceAll('.jpg', '');
      final path = kPresetAssetPaths[cleaned] ?? kPresetAssetPaths['desk']!;
      img = Image.asset(path, width: width, height: height, fit: fit);
    }
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: img);
    }
    return img;
  }
}

Future<T?> showGlowlySheet<T>({
  required BuildContext context,
  required GlowlyPalette palette,
  required String title,
  required Widget Function(BuildContext sheetCtx) builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: palette.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) {
      final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
      return SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: palette.inkMuted.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(child: Text(title, style: palette.serif(size: 26))),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: Icon(Icons.close_rounded, color: palette.inkMuted, size: 20),
                    ),
                  ],
                ),
                Divider(color: palette.border),
                const SizedBox(height: 10),
                builder(ctx),
              ],
            ),
          ),
        ),
      );
    },
  );
}

Future<void> showTaskEditorSheet({
  required BuildContext context,
  required GlowlyCloudService cloud,
  Map<String, dynamic>? existing,
  int defaultDay = 0,
}) async {
  final palette = cloud.palette;
  final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
  final timeCtrl = TextEditingController(text: existing?['time']?.toString() ?? '');
  String color = (existing?['color'] ?? 'pink').toString();
  int day = existing?['day'] is num ? (existing!['day'] as num).round() : defaultDay;
  const days = ['Today', 'Tomorrow', 'Day 3', 'Day 4', 'Day 5', 'Day 6', 'Day 7'];
  const colors = ['pink', 'peach', 'lavender', 'sky', 'sage', 'cream'];

  await showGlowlySheet(
    context: context,
    palette: palette,
    title: existing == null ? 'Add Task' : 'Edit Task',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: titleCtrl,
            autofocus: existing == null,
            decoration: const InputDecoration(labelText: 'Task title'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: timeCtrl,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Time (optional)',
                    hintText: 'Anytime',
                    suffixIcon: timeCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 16),
                            onPressed: () => setState(() => timeCtrl.clear()),
                          )
                        : const Icon(Icons.schedule_rounded, size: 18),
                  ),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: ctx,
                      initialTime: TimeOfDay.now(),
                    );
                    if (picked != null) {
                      final hh = picked.hour.toString().padLeft(2, '0');
                      final mm = picked.minute.toString().padLeft(2, '0');
                      setState(() => timeCtrl.text = '$hh:$mm');
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: day.clamp(0, 6),
                  decoration: const InputDecoration(labelText: 'Day'),
                  items: List.generate(7, (i) => DropdownMenuItem(value: i, child: Text(days[i]))),
                  onChanged: (v) => setState(() => day = v ?? 0),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: colors.map((c) {
              final selected = color == c;
              return ChoiceChip(
                label: Text(c[0].toUpperCase() + c.substring(1)),
                selected: selected,
                selectedColor: palette.pastelBg(c),
                onSelected: (_) => setState(() => color = c),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: palette.btnDark,
              foregroundColor: palette.btnDarkText,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
            ),
            onPressed: () async {
              final t = titleCtrl.text.trim();
              if (t.isEmpty) return;
              Navigator.pop(ctx);
              await cloud.saveItem(
                'tasks',
                {
                  if (existing != null) ...existing,
                  'title': t,
                  'time': timeCtrl.text.trim(),
                  'color': color,
                  'day': day,
                  'done': existing?['done'] == true,
                },
                toastMsg: existing == null ? 'Task added ✨' : 'Task updated ✨',
              );
            },
            child: Text(existing == null ? 'Add Task' : 'Save Changes'),
          ),
        ],
      ),
    ),
  );
}

Future<void> showQuickAddSheet({
  required BuildContext context,
  required GlowlyCloudService cloud,
  required int selectedDay,
}) async {
  final palette = cloud.palette;
  final ctrl = TextEditingController();
  await showGlowlySheet(
    context: context,
    palette: palette,
    title: cloud.isHi ? 'Glowly ko batao ✨' : 'Quick Add Anything ✨',
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          cloud.isHi
              ? 'Try karo: "spent 450 coffee", "buy oat milk", "note 2027 ideas", ya koi bhi task!'
              : 'Try: "spent 450 coffee", "buy oat milk", "note 2027 ideas", or any task!',
          style: TextStyle(fontSize: 12, color: palette.inkMuted),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Type anything...'),
          onSubmitted: (_) async => _submitQuickAdd(ctx, cloud, ctrl.text, selectedDay),
        ),
        const SizedBox(height: 14),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: palette.btnDark,
            foregroundColor: palette.btnDarkText,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
          ),
          onPressed: () => _submitQuickAdd(ctx, cloud, ctrl.text, selectedDay),
          child: const Text('Save Now'),
        ),
      ],
    ),
  );
}

Future<void> _submitQuickAdd(
  BuildContext ctx,
  GlowlyCloudService cloud,
  String rawInput,
  int selectedDay,
) async {
  final raw = rawInput.trim();
  if (raw.isEmpty) return;
  Navigator.pop(ctx);

  final spentMatch = RegExp(r'^(?:spent|paid|expense)\s+(\d+(?:\.\d+)?)\s*(.*)$', caseSensitive: false).firstMatch(raw);
  if (spentMatch != null) {
    final amt = double.tryParse(spentMatch.group(1) ?? '0') ?? 0;
    final label = (spentMatch.group(2) ?? '').trim();
    await cloud.updateProfile((p) {
      final txs = List<dynamic>.from((p['money'] as Map)['transactions'] as List? ?? []);
      txs.insert(0, {
        'id': genId('tx'),
        'title': label.isEmpty ? 'Quick expense' : label,
        'category': 'Lifestyle',
        'amount': amt,
        'type': 'expense',
        'date': 'Today',
      });
      (p['money'] as Map)['transactions'] = txs;
    }, toastMsg: 'Logged ${formatMoney(amt, cloud.currency)} 💸');
    return;
  }

  final buyMatch = RegExp(r'^(?:buy|grocery|groceries|get)\s+(.+)$', caseSensitive: false).firstMatch(raw);
  if (buyMatch != null) {
    final item = buyMatch.group(1)!.trim();
    await cloud.updateProfile((p) {
      final list = List<dynamic>.from(p['groceries'] as List? ?? []);
      list.insert(0, {'id': genId('gr'), 'name': item, 'cat': 'Pantry', 'done': false});
      p['groceries'] = list;
    }, toastMsg: 'Added "$item" to Groceries 🧺');
    return;
  }

  final noteMatch = RegExp(r'^note\s+(.+)$', caseSensitive: false).firstMatch(raw);
  if (noteMatch != null) {
    final body = noteMatch.group(1)!.trim();
    await cloud.updateProfile((p) {
      final list = List<dynamic>.from(p['notes'] as List? ?? []);
      list.insert(0, {'id': genId('n'), 'title': 'Quick Note', 'tag': 'Glowly', 'pinned': false, 'body': body});
      p['notes'] = list;
    }, toastMsg: 'Saved to Notes 📝');
    return;
  }

  await cloud.saveItem(
    'tasks',
    {'day': selectedDay, 'time': '', 'title': raw, 'color': 'pink', 'done': false},
    toastMsg: 'Added "$raw" ✨',
  );
}

Future<void> showQuickJumpSheet({
  required BuildContext context,
  required GlowlyCloudService cloud,
  required String activeSection,
  required void Function(String sectionId) onSelect,
}) async {
  final palette = cloud.palette;
  String query = '';
  await showGlowlySheet(
    context: context,
    palette: palette,
    title: cloud.isHi ? 'Sab 21 Sections' : 'All 21 Spaces',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final q = query.trim().toLowerCase();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded, size: 18),
                hintText: 'Search section...',
              ),
              onChanged: (v) => setState(() => query = v),
            ),
            const SizedBox(height: 14),
            ...kLifeSpaces.map((sp) {
              final items = sp.items
                  .where((it) => q.isEmpty || it.name.toLowerCase().contains(q) || sp.label.toLowerCase().contains(q))
                  .toList();
              if (items.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (cloud.isHi ? sp.hiLabel : sp.label).toUpperCase(),
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: palette.inkMuted),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: items.map((it) {
                        final active = it.id == activeSection;
                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            Navigator.pop(ctx);
                            onSelect(it.id);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                            decoration: BoxDecoration(
                              color: active ? palette.btnDark : palette.cardSoft,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: palette.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(it.icon, size: 15, color: active ? palette.btnDarkText : palette.ink),
                                const SizedBox(width: 7),
                                Text(
                                  it.name,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: active ? palette.btnDarkText : palette.ink,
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
              );
            }),
          ],
        );
      },
    ),
  );
}
