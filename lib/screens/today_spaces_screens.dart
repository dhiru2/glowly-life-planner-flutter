import 'package:flutter/material.dart';
import '../models/planner_models.dart';
import '../services/glowly_cloud_service.dart';
import '../theme/glowly_theme.dart';
import '../widgets/common_widgets.dart';

class PlanScreen extends StatefulWidget {
  final GlowlyCloudService cloud;
  const PlanScreen({super.key, required this.cloud});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  bool _showFocus = false;
  late TextEditingController _dumpCtrl;

  @override
  void initState() {
    super.initState();
    _dumpCtrl = TextEditingController(text: (widget.cloud.profile['brainDump'] ?? '').toString());
  }

  @override
  void dispose() {
    _dumpCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cloud = widget.cloud;
    final palette = cloud.palette;
    const days = [
      (0, 'Today', 'pink'),
      (1, 'Tomorrow', 'lavender'),
      (2, 'Day 3', 'sky'),
      (3, 'Day 4', 'peach'),
      (4, 'Day 5', 'sage'),
      (5, 'Day 6', 'cream'),
      (6, 'Day 7', 'pink'),
    ];
    final priorities = (cloud.profile['priorities'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'PRODUCTIVITY',
          title: 'Weekly Plan',
          subtitle: cloud.isHi ? 'Poore hafte ke pastel columns, priorities aur brain dump' : 'Color-coded weekly pastel board & top priorities',
          trailing: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Week', style: TextStyle(fontSize: 11.5))),
              ButtonSegment(value: true, label: Text('Dump', style: TextStyle(fontSize: 11.5))),
            ],
            selected: {_showFocus},
            onSelectionChanged: (s) => setState(() => _showFocus = s.first),
          ),
        ),
        if (!_showFocus)
          ...days.map((d) {
            final list = cloud.tasks.where((t) => (t['day'] ?? 0) == d.$1).toList();
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: palette.pastelBg(d.$3),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: palette.pastelFg(d.$3).withValues(alpha: 0.14)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(d.$2, style: palette.serif(size: 22, color: palette.pastelFg(d.$3))),
                        IconButton(
                          icon: Icon(Icons.add_circle_outline, size: 20, color: palette.pastelFg(d.$3)),
                          onPressed: () => showTaskEditorSheet(context: context, cloud: cloud, defaultDay: d.$1),
                        ),
                      ],
                    ),
                    if (list.isEmpty)
                      Text('No tasks scheduled', style: TextStyle(fontSize: 12, color: palette.pastelFg(d.$3).withValues(alpha: 0.6)))
                    else
                      ...list.map((tk) {
                        final done = tk['done'] == true;
                        final tm = (tk['time'] ?? '').toString();
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Checkbox(
                            value: done,
                            onChanged: (_) => cloud.saveItem('tasks', {...tk, 'done': !done}),
                          ),
                          title: Text(
                            (tk['title'] ?? '').toString(),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: palette.pastelFg(d.$3),
                              decoration: done ? TextDecoration.lineThrough : null,
                            ),
                          ),
                          subtitle: tm.isNotEmpty ? Text(tm, style: TextStyle(fontSize: 11, color: palette.pastelFg(d.$3).withValues(alpha: 0.7))) : null,
                          trailing: IconButton(
                            icon: Icon(Icons.edit_outlined, size: 17, color: palette.pastelFg(d.$3)),
                            onPressed: () => showTaskEditorSheet(context: context, cloud: cloud, existing: tk),
                          ),
                        );
                      }),
                  ],
                ),
              ),
            );
          })
        else ...[
          GlowlyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Top Priorities', style: palette.serif(size: 24)),
                    IconButton(
                      icon: const Icon(Icons.add_rounded),
                      onPressed: () => _addPriority(context, cloud),
                    ),
                  ],
                ),
                ...priorities.map((pr) {
                  final done = pr['done'] == true;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Checkbox(
                      value: done,
                      onChanged: (_) {
                        cloud.updateProfile((p) {
                          final list = List<Map<String, dynamic>>.from((p['priorities'] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)));
                          final i = list.indexWhere((x) => x['id'] == pr['id']);
                          if (i >= 0) list[i]['done'] = !done;
                          p['priorities'] = list;
                        });
                      },
                    ),
                    title: Text((pr['text'] ?? '').toString(), style: TextStyle(decoration: done ? TextDecoration.lineThrough : null)),
                    trailing: IconButton(
                      icon: Icon(Icons.delete_outline, size: 18, color: palette.inkMuted),
                      onPressed: () {
                        cloud.updateProfile((p) {
                          p['priorities'] = (p['priorities'] as List? ?? []).where((x) => x is Map && x['id'] != pr['id']).toList();
                        });
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlowlyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Brain Dump', style: palette.serif(size: 24)),
                const SizedBox(height: 8),
                TextField(
                  controller: _dumpCtrl,
                  maxLines: 6,
                  decoration: const InputDecoration(hintText: 'Drop random thoughts & reminders here...'),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText),
                  onPressed: () => cloud.updateProfile((p) => p['brainDump'] = _dumpCtrl.text, toastMsg: 'Brain dump saved ✨'),
                  child: const Text('Save Brain Dump'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _addPriority(BuildContext context, GlowlyCloudService cloud) async {
    final ctrl = TextEditingController();
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'New Priority',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'Priority')),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              if (ctrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              cloud.updateProfile((p) {
                final list = List<dynamic>.from(p['priorities'] as List? ?? []);
                list.add({'id': genId('p'), 'text': ctrl.text.trim(), 'done': false});
                p['priorities'] = list;
              });
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class HabitsScreen extends StatelessWidget {
  final GlowlyCloudService cloud;
  const HabitsScreen({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    final palette = cloud.palette;
    final bm = cloud.profile['bodyMetrics'] is Map
        ? Map<String, dynamic>.from(cloud.profile['bodyMetrics'] as Map)
        : <String, dynamic>{'sleep': 7.5, 'steps': 7000, 'energy': 4};
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'CONSISTENCY',
          title: 'Habits & Body',
          subtitle: '7-day habit matrix & daily body metrics',
          trailing: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))),
            onPressed: () => _habitSheet(context, cloud),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Habit', style: TextStyle(fontSize: 12)),
          ),
        ),
        GlowlyCard(
          onTap: () => _bodySheet(context, cloud),
          child: Row(
            children: [
              _statCol('Sleep', '${bm['sleep'] ?? 7.5}h', palette),
              _statCol('Steps', '${bm['steps'] ?? 0}', palette),
              _statCol('Energy', '${bm['energy'] ?? 5}/10', palette),
              Icon(Icons.edit_outlined, size: 18, color: palette.inkMuted),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...cloud.habits.map((hb) {
          final wk = List<int>.from((hb['week'] as List? ?? [0, 0, 0, 0, 0, 0, 0]).map((e) => e == 1 ? 1 : 0));
          while (wk.length < 7) {
            wk.add(0);
          }
          final c = parseHexColor((hb['color'] ?? '#D9467A').toString());
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlowlyCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text((hb['name'] ?? '').toString(), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700))),
                      IconButton(icon: Icon(Icons.edit_outlined, size: 17, color: palette.inkMuted), onPressed: () => _habitSheet(context, cloud, existing: hb)),
                      IconButton(icon: Icon(Icons.delete_outline, size: 17, color: palette.inkMuted), onPressed: () => cloud.deleteItem('habits', hb['id'].toString())),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(7, (i) {
                      final on = wk[i] == 1;
                      return GestureDetector(
                        onTap: () {
                          final next = List<int>.from(wk);
                          next[i] = on ? 0 : 1;
                          cloud.saveItem('habits', {...hb, 'week': next, 'doneToday': i == 6 ? next[6] == 1 : hb['doneToday'] == true});
                        },
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: on ? c : palette.cardSoft,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Center(
                            child: Text(days[i], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: on ? Colors.white : palette.inkMuted)),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _statCol(String label, String val, GlowlyPalette p) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: p.inkMuted)),
          const SizedBox(height: 2),
          Text(val, style: p.serif(size: 24)),
        ],
      ),
    );
  }

  Future<void> _habitSheet(BuildContext context, GlowlyCloudService cloud, {Map<String, dynamic>? existing}) async {
    final ctrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    String color = (existing?['color'] ?? '#D9467A').toString();
    const cols = ['#D9467A', '#8B6CE8', '#2F855A', '#3B82F6', '#D98245'];
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: existing == null ? 'New Habit ✨' : 'Edit Habit',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'Habit name')),
            const SizedBox(height: 12),
            Row(
              children: cols.map((hex) {
                final sel = color == hex;
                return GestureDetector(
                  onTap: () => setS(() => color = hex),
                  child: Container(
                    width: 30,
                    height: 30,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: parseHexColor(hex),
                      shape: BoxShape.circle,
                      border: Border.all(color: sel ? cloud.palette.ink : Colors.transparent, width: 2.5),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
              onPressed: () {
                if (ctrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                cloud.saveItem('habits', {
                  if (existing != null) ...existing,
                  'name': ctrl.text.trim(),
                  'color': color,
                  'doneToday': existing?['doneToday'] == true,
                  'week': existing?['week'] ?? [0, 0, 0, 0, 0, 0, 0],
                }, toastMsg: existing == null ? 'Habit added ✨' : 'Habit updated ✨');
              },
              child: const Text('Save Habit'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _bodySheet(BuildContext context, GlowlyCloudService cloud) async {
    final bm = Map<String, dynamic>.from(cloud.profile['bodyMetrics'] as Map? ?? {});
    final sCtrl = TextEditingController(text: '${bm['sleep'] ?? 7.5}');
    final stCtrl = TextEditingController(text: '${bm['steps'] ?? 7000}');
    final eCtrl = TextEditingController(text: '${bm['energy'] ?? 5}');
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Edit Body Stats 🌿',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: sCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Sleep (hours 0-24)')),
          const SizedBox(height: 10),
          TextField(controller: stCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Steps today')),
          const SizedBox(height: 10),
          TextField(controller: eCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Energy (0-10)')),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              Navigator.pop(ctx);
              cloud.updateProfile((p) {
                p['bodyMetrics'] = {
                  'sleep': clampNum(sCtrl.text, 0, 24, 7.5),
                  'steps': clampInt(stCtrl.text, 0, 200000, 0),
                  'energy': clampNum(eCtrl.text, 0, 10, 5),
                };
              }, toastMsg: 'Body stats saved ✨');
            },
            child: const Text('Save Stats'),
          ),
        ],
      ),
    );
  }
}

class RoutinesScreen extends StatelessWidget {
  final GlowlyCloudService cloud;
  const RoutinesScreen({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    final palette = cloud.palette;
    final routines = cloud.profile['routines'] is Map ? Map<String, dynamic>.from(cloud.profile['routines'] as Map) : <String, dynamic>{};

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(palette: palette, kicker: 'DAILY RITUALS', title: 'Routines', subtitle: 'Soft morning & evening anchors'),
        _routineCard(context, cloud, 'morning', 'Morning Ritual ☀️', routines['morning'] as List? ?? []),
        const SizedBox(height: 14),
        _routineCard(context, cloud, 'evening', 'Evening Wind-Down 🌙', routines['evening'] as List? ?? []),
      ],
    );
  }

  Widget _routineCard(BuildContext context, GlowlyCloudService cloud, String key, String title, List raw) {
    final palette = cloud.palette;
    final items = raw.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    return GlowlyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: palette.serif(size: 24)),
              IconButton(icon: const Icon(Icons.add_rounded), onPressed: () => _addStep(context, cloud, key)),
            ],
          ),
          ...items.map((st) {
            final done = st['done'] == true;
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Checkbox(
                value: done,
                onChanged: (_) => cloud.updateProfile((p) {
                  final r = Map<String, dynamic>.from(p['routines'] as Map? ?? {});
                  final list = List<Map<String, dynamic>>.from((r[key] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)));
                  final idx = list.indexWhere((x) => x['id'] == st['id']);
                  if (idx >= 0) list[idx]['done'] = !done;
                  r[key] = list;
                  p['routines'] = r;
                }),
              ),
              title: Text((st['text'] ?? '').toString(), style: TextStyle(decoration: done ? TextDecoration.lineThrough : null)),
              subtitle: Text('${st['mins'] ?? 10} min', style: TextStyle(fontSize: 11, color: palette.inkMuted)),
              trailing: IconButton(
                icon: Icon(Icons.delete_outline, size: 17, color: palette.inkMuted),
                onPressed: () => cloud.updateProfile((p) {
                  final r = Map<String, dynamic>.from(p['routines'] as Map? ?? {});
                  r[key] = (r[key] as List? ?? []).where((x) => x is Map && x['id'] != st['id']).toList();
                  p['routines'] = r;
                }),
              ),
            );
          }),
        ],
      ),
    );
  }

  Future<void> _addStep(BuildContext context, GlowlyCloudService cloud, String key) async {
    final ctrl = TextEditingController();
    final minsCtrl = TextEditingController(text: '10');
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Add Routine Step',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'Step')),
          const SizedBox(height: 10),
          TextField(controller: minsCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Minutes')),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              if (ctrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              cloud.updateProfile((p) {
                final r = Map<String, dynamic>.from(p['routines'] as Map? ?? {});
                final list = List<dynamic>.from(r[key] as List? ?? []);
                list.add({'id': genId('rt'), 'text': ctrl.text.trim(), 'mins': clampInt(minsCtrl.text, 1, 180, 10), 'done': false});
                r[key] = list;
                p['routines'] = r;
              }, toastMsg: 'Step added ✨');
            },
            child: const Text('Add Step'),
          ),
        ],
      ),
    );
  }
}

class NotesScreen extends StatelessWidget {
  final GlowlyCloudService cloud;
  const NotesScreen({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    final palette = cloud.palette;
    final notes = (cloud.profile['notes'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'SECOND BRAIN',
          title: 'Notes',
          trailing: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))),
            onPressed: () => _noteSheet(context, cloud),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Note', style: TextStyle(fontSize: 12)),
          ),
        ),
        ...notes.map((n) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GlowlyCard(
                onTap: () => _noteSheet(context, cloud, existing: n),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(color: palette.accentSoft, borderRadius: BorderRadius.circular(99)),
                          child: Text((n['tag'] ?? 'Note').toString(), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: palette.accentInk)),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: Icon(Icons.delete_outline, size: 17, color: palette.inkMuted),
                          onPressed: () => cloud.updateProfile((p) {
                            p['notes'] = (p['notes'] as List? ?? []).where((x) => x is Map && x['id'] != n['id']).toList();
                          }),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text((n['title'] ?? '').toString(), style: palette.serif(size: 22)),
                    const SizedBox(height: 6),
                    Text((n['body'] ?? '').toString(), style: TextStyle(fontSize: 13, color: palette.inkMuted, height: 1.45)),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  Future<void> _noteSheet(BuildContext context, GlowlyCloudService cloud, {Map<String, dynamic>? existing}) async {
    final tCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final tagCtrl = TextEditingController(text: existing?['tag']?.toString() ?? 'Personal');
    final bCtrl = TextEditingController(text: existing?['body']?.toString() ?? '');
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: existing == null ? 'New Note 📝' : 'Edit Note',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: tCtrl, decoration: const InputDecoration(labelText: 'Title')),
          const SizedBox(height: 10),
          TextField(controller: tagCtrl, decoration: const InputDecoration(labelText: 'Tag')),
          const SizedBox(height: 10),
          TextField(controller: bCtrl, maxLines: 5, decoration: const InputDecoration(labelText: 'Write your note...')),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              if (tCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              cloud.updateProfile((p) {
                final list = List<Map<String, dynamic>>.from((p['notes'] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)));
                if (existing != null) {
                  final i = list.indexWhere((x) => x['id'] == existing['id']);
                  if (i >= 0) list[i] = {...list[i], 'title': tCtrl.text.trim(), 'tag': tagCtrl.text.trim(), 'body': bCtrl.text.trim()};
                } else {
                  list.insert(0, {'id': genId('n'), 'title': tCtrl.text.trim(), 'tag': tagCtrl.text.trim(), 'pinned': false, 'body': bCtrl.text.trim()});
                }
                p['notes'] = list;
              }, toastMsg: 'Note saved 📝');
            },
            child: const Text('Save Note'),
          ),
        ],
      ),
    );
  }
}

class JournalScreen extends StatelessWidget {
  final GlowlyCloudService cloud;
  const JournalScreen({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    final palette = cloud.palette;
    final entries = (cloud.profile['journalEntries'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'REFLECTION',
          title: 'Journal',
          trailing: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))),
            onPressed: () => _journalSheet(context, cloud),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Reflect', style: TextStyle(fontSize: 12)),
          ),
        ),
        ...entries.map((j) {
          final grat = (j['gratitude'] as List? ?? []).map((e) => e.toString()).toList();
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlowlyCard(
              onTap: () => _journalSheet(context, cloud, existing: j),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text((j['date'] ?? 'Today').toString(), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(color: palette.accentSoft, borderRadius: BorderRadius.circular(99)),
                        child: Text((j['mood'] ?? 'Calm').toString(), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: palette.accentInk)),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: Icon(Icons.delete_outline, size: 17, color: palette.inkMuted),
                        onPressed: () => cloud.updateProfile((p) {
                          p['journalEntries'] = (p['journalEntries'] as List? ?? []).where((x) => x is Map && x['id'] != j['id']).toList();
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text((j['entry'] ?? '').toString(), style: const TextStyle(fontSize: 13.5, height: 1.5)),
                  if (grat.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: grat.map((g) => Chip(label: Text('✨ $g', style: const TextStyle(fontSize: 11)))).toList(),
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Future<void> _journalSheet(BuildContext context, GlowlyCloudService cloud, {Map<String, dynamic>? existing}) async {
    final eCtrl = TextEditingController(text: existing?['entry']?.toString() ?? '');
    final gCtrl = TextEditingController(text: ((existing?['gratitude'] as List? ?? []).join(', ')));
    String mood = (existing?['mood'] ?? 'Grateful').toString();
    const moods = ['Grateful', 'Peaceful', 'Motivated', 'Reflective', 'Tired'];

    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: existing == null ? 'New Reflection 🌙' : 'Edit Entry',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 6,
              children: moods.map((m) => ChoiceChip(label: Text(m), selected: mood == m, onSelected: (_) => setS(() => mood = m))).toList(),
            ),
            const SizedBox(height: 10),
            TextField(controller: gCtrl, decoration: const InputDecoration(labelText: 'Grateful for (comma separated)')),
            const SizedBox(height: 10),
            TextField(controller: eCtrl, maxLines: 4, decoration: const InputDecoration(labelText: 'How was today?')),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
              onPressed: () {
                if (eCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                final gr = gCtrl.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
                cloud.updateProfile((p) {
                  final list = List<Map<String, dynamic>>.from((p['journalEntries'] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)));
                  if (existing != null) {
                    final i = list.indexWhere((x) => x['id'] == existing['id']);
                    if (i >= 0) list[i] = {...list[i], 'mood': mood, 'gratitude': gr, 'entry': eCtrl.text.trim()};
                  } else {
                    final now = DateTime.now();
                    list.insert(0, {'id': genId('j'), 'date': '${now.day}/${now.month}/${now.year}', 'mood': mood, 'gratitude': gr, 'entry': eCtrl.text.trim()});
                  }
                  p['journalEntries'] = list;
                }, toastMsg: 'Journal saved ✨');
              },
              child: const Text('Save Reflection'),
            ),
          ],
        ),
      ),
    );
  }
}
