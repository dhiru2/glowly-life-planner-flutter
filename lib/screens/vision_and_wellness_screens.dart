import 'package:flutter/material.dart';
import '../models/planner_models.dart';
import '../services/glowly_cloud_service.dart';
import '../theme/glowly_theme.dart';
import '../widgets/common_widgets.dart';

class GoalsScreen extends StatelessWidget {
  final GlowlyCloudService cloud;
  const GoalsScreen({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    final palette = cloud.palette;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: '2027 COMPLEX GOALS',
          title: 'Goals',
          subtitle: 'SMART goals with KPI steppers, milestones & if-then plans',
          trailing: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))),
            onPressed: () => _goalSheet(context, cloud),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Goal', style: TextStyle(fontSize: 12)),
          ),
        ),
        ...cloud.goals.map((g) {
          final pct = calcGoalProgress(g);
          final ms = (g['milestones'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
          final step = (g['kpiStep'] as num?)?.toDouble() ?? 1;
          final current = (g['kpiCurrent'] as num?)?.toDouble() ?? 0;
          final target = (g['kpiTarget'] as num?)?.toDouble() ?? 100;
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: GlowlyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _badge('${g['priority'] ?? 'P1'}', palette.accentSoft, palette.accentInk),
                      const SizedBox(width: 6),
                      _badge('${g['quarter'] ?? 'Q1'} · ${g['area'] ?? 'Growth'}', palette.cardSoft, palette.inkMuted),
                      const Spacer(),
                      IconButton(icon: Icon(Icons.edit_outlined, size: 18, color: palette.inkMuted), onPressed: () => _goalSheet(context, cloud, existing: g)),
                      IconButton(icon: Icon(Icons.delete_outline, size: 18, color: palette.inkMuted), onPressed: () => cloud.deleteItem('goals', g['id'].toString())),
                    ],
                  ),
                  Text((g['title'] ?? '').toString(), style: palette.serif(size: 24)),
                  if ((g['why'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text((g['why'] ?? '').toString(), style: TextStyle(fontSize: 12.5, color: palette.inkMuted)),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${g['kpiLabel'] ?? 'KPI'}: ${current.round()} / ${target.round()} ${g['kpiUnit'] ?? ''}',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: LinearProgressIndicator(value: pct / 100, minHeight: 7, backgroundColor: palette.cardSoft, color: palette.accent),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.tonal(
                        onPressed: () {
                          final next = (current + step).clamp(0, 1e12);
                          cloud.saveItem('goals', {...g, 'kpiCurrent': next}, toastMsg: 'Goal KPI updated 🎯');
                        },
                        child: Text('+${step.round()}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  if (ms.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Divider(color: palette.border),
                    ...ms.map((m) {
                      final done = m['done'] == true;
                      return CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: done,
                        title: Text((m['text'] ?? '').toString(), style: TextStyle(fontSize: 12.5, decoration: done ? TextDecoration.lineThrough : null)),
                        onChanged: (_) {
                          final updated = ms.map((x) => x['id'] == m['id'] ? {...x, 'done': !done} : x).toList();
                          cloud.saveItem('goals', {...g, 'milestones': updated});
                        },
                      );
                    }),
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _badge(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Text(text, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: fg)),
    );
  }

  Future<void> _goalSheet(BuildContext context, GlowlyCloudService cloud, {Map<String, dynamic>? existing}) async {
    final titleCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final whyCtrl = TextEditingController(text: existing?['why']?.toString() ?? '');
    final curCtrl = TextEditingController(text: '${existing?['kpiCurrent'] ?? 0}');
    final tgtCtrl = TextEditingController(text: '${existing?['kpiTarget'] ?? 100}');
    final stepCtrl = TextEditingController(text: '${existing?['kpiStep'] ?? 5}');
    final unitCtrl = TextEditingController(text: existing?['kpiUnit']?.toString() ?? 'steps');
    String area = (existing?['area'] ?? 'Career').toString();
    String prio = (existing?['priority'] ?? 'P1').toString();
    String q = (existing?['quarter'] ?? 'Q2').toString();

    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: existing == null ? 'New 2027 Goal 🎯' : 'Edit Goal 🎯',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Goal title')),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: ['Career', 'Finance', 'Health', 'Growth', 'Relationships', 'Lifestyle'].contains(area) ? area : 'Career',
                    decoration: const InputDecoration(labelText: 'Area'),
                    items: ['Career', 'Finance', 'Health', 'Growth', 'Relationships', 'Lifestyle'].map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
                    onChanged: (v) => setS(() => area = v ?? 'Career'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: ['P1', 'P2', 'P3'].contains(prio) ? prio : 'P1',
                    decoration: const InputDecoration(labelText: 'Priority'),
                    items: ['P1', 'P2', 'P3'].map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
                    onChanged: (v) => setS(() => prio = v ?? 'P1'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: ['Q1', 'Q2', 'Q3', 'Q4'].contains(q) ? q : 'Q2',
                    decoration: const InputDecoration(labelText: 'Quarter'),
                    items: ['Q1', 'Q2', 'Q3', 'Q4'].map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
                    onChanged: (v) => setS(() => q = v ?? 'Q2'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(controller: whyCtrl, decoration: const InputDecoration(labelText: 'Why it matters')),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: TextField(controller: curCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Current'))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: tgtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Target'))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: stepCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Step'))),
              ],
            ),
            const SizedBox(height: 10),
            TextField(controller: unitCtrl, decoration: const InputDecoration(labelText: 'Unit (₹, orders, books...)')),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                cloud.saveItem('goals', {
                  if (existing != null) ...existing,
                  'title': titleCtrl.text.trim(),
                  'area': area,
                  'priority': prio,
                  'quarter': q,
                  'status': existing?['status'] ?? 'On Track',
                  'why': whyCtrl.text.trim(),
                  'kpiLabel': existing?['kpiLabel'] ?? 'Progress',
                  'kpiCurrent': clampNum(curCtrl.text, 0, 1e12, 0),
                  'kpiTarget': clampNum(tgtCtrl.text, 1, 1e12, 100),
                  'kpiStep': clampNum(stepCtrl.text, 1, 1e12, 1),
                  'kpiUnit': unitCtrl.text.trim(),
                  'milestones': existing?['milestones'] ?? [],
                }, toastMsg: 'Goal saved 🎯');
              },
              child: const Text('Save Goal'),
            ),
          ],
        ),
      ),
    );
  }
}

class ProjectsScreen extends StatelessWidget {
  final GlowlyCloudService cloud;
  const ProjectsScreen({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    final palette = cloud.palette;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'CREATIVE STUDIO',
          title: 'Projects',
          trailing: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))),
            onPressed: () => _projectSheet(context, cloud),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Project', style: TextStyle(fontSize: 12)),
          ),
        ),
        ...cloud.projects.map((pr) {
          final tasks = (pr['tasks'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
          final prog = clampNum(pr['progress'], 0, 100, 0);
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: GlowlyCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 130,
                    child: GlowlyArtImage(
                      art: pr['art']?.toString(),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text((pr['title'] ?? '').toString(), style: palette.serif(size: 24))),
                            IconButton(icon: Icon(Icons.edit_outlined, size: 18, color: palette.inkMuted), onPressed: () => _projectSheet(context, cloud, existing: pr)),
                            IconButton(icon: Icon(Icons.delete_outline, size: 18, color: palette.inkMuted), onPressed: () => cloud.deleteItem('projects', pr['id'].toString())),
                          ],
                        ),
                        Text((pr['desc'] ?? '').toString(), style: TextStyle(fontSize: 12.5, color: palette.inkMuted)),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(value: prog / 100, minHeight: 7, backgroundColor: palette.cardSoft, color: palette.accent),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text('${prog.round()}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          ],
                        ),
                        ...tasks.map((tk) {
                          final done = tk['done'] == true;
                          return CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: done,
                            title: Text((tk['text'] ?? '').toString(), style: TextStyle(fontSize: 12.5, decoration: done ? TextDecoration.lineThrough : null)),
                            onChanged: (_) {
                              final updated = tasks.map((x) => x['id'] == tk['id'] ? {...x, 'done': !done} : x).toList();
                              final doneCount = updated.where((x) => x['done'] == true).length;
                              final nextProg = updated.isEmpty ? 0 : ((doneCount / updated.length) * 100).round();
                              cloud.saveItem('projects', {...pr, 'tasks': updated, 'progress': nextProg});
                            },
                          );
                        }),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Future<void> _projectSheet(BuildContext context, GlowlyCloudService cloud, {Map<String, dynamic>? existing}) async {
    final tCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final dCtrl = TextEditingController(text: existing?['desc']?.toString() ?? '');
    String art = (existing?['art'] ?? 'desk').toString();
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: existing == null ? 'New Project' : 'Edit Project',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: tCtrl, decoration: const InputDecoration(labelText: 'Project title')),
            const SizedBox(height: 10),
            TextField(controller: dCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Description')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: kPresetAssetPaths.containsKey(art) ? art : 'desk',
              decoration: const InputDecoration(labelText: 'Cover image'),
              items: kPresetAssetPaths.keys.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
              onChanged: (v) => setS(() => art = v ?? 'desk'),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
              onPressed: () {
                if (tCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                cloud.saveItem('projects', {
                  if (existing != null) ...existing,
                  'title': tCtrl.text.trim(),
                  'desc': dCtrl.text.trim(),
                  'status': existing?['status'] ?? 'In progress',
                  'progress': existing?['progress'] ?? 0,
                  'art': art,
                  'tasks': existing?['tasks'] ?? [{'id': genId('pt'), 'text': 'Define first milestone', 'done': false}],
                }, toastMsg: 'Project saved ✨');
              },
              child: const Text('Save Project'),
            ),
          ],
        ),
      ),
    );
  }
}

class BucketScreen extends StatelessWidget {
  final GlowlyCloudService cloud;
  const BucketScreen({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    final palette = cloud.palette;
    final list = (cloud.profile['bucketList'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'DREAM EXPERIENCES',
          title: 'Bucket List',
          trailing: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))),
            onPressed: () => _addBucket(context, cloud),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Dream', style: TextStyle(fontSize: 12)),
          ),
        ),
        ...list.map((b) {
          final done = b['done'] == true;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlowlyCard(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Checkbox(
                  value: done,
                  onChanged: (_) => cloud.updateProfile((p) {
                    final l = List<Map<String, dynamic>>.from((p['bucketList'] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)));
                    final i = l.indexWhere((x) => x['id'] == b['id']);
                    if (i >= 0) l[i]['done'] = !done;
                    p['bucketList'] = l;
                  }),
                ),
                title: Text((b['title'] ?? '').toString(), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, decoration: done ? TextDecoration.lineThrough : null)),
                subtitle: Text((b['tag'] ?? 'Dream').toString(), style: TextStyle(fontSize: 11, color: palette.inkMuted)),
                trailing: IconButton(
                  icon: Icon(Icons.delete_outline, size: 18, color: palette.inkMuted),
                  onPressed: () => cloud.updateProfile((p) {
                    p['bucketList'] = (p['bucketList'] as List? ?? []).where((x) => x is Map && x['id'] != b['id']).toList();
                  }),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Future<void> _addBucket(BuildContext context, GlowlyCloudService cloud) async {
    final ctrl = TextEditingController();
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Add Bucket Dream ⭐',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'Dream experience')),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              if (ctrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              cloud.updateProfile((p) {
                final l = List<dynamic>.from(p['bucketList'] as List? ?? []);
                l.insert(0, {'id': genId('b'), 'title': ctrl.text.trim(), 'tag': 'Travel', 'done': false});
                p['bucketList'] = l;
              }, toastMsg: 'Dream added ⭐');
            },
            child: const Text('Add Dream'),
          ),
        ],
      ),
    );
  }
}

class ChallengesScreen extends StatelessWidget {
  final GlowlyCloudService cloud;
  const ChallengesScreen({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    final palette = cloud.palette;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'STREAKS',
          title: 'Challenges',
          trailing: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))),
            onPressed: () => _challengeSheet(context, cloud),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('New', style: TextStyle(fontSize: 12)),
          ),
        ),
        ...cloud.challenges.map((c) {
          final doneToday = c['doneToday'] == true;
          final doneDays = clampInt(c['doneDays'], 0, 366, 0);
          final totalDays = clampInt(c['totalDays'], 1, 366, 30);
          final col = parseHexColor((c['color'] ?? '#D9467A').toString());
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlowlyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text((c['icon'] ?? '✨').toString(), style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text((c['title'] ?? '').toString(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                            Text((c['subtitle'] ?? '').toString(), style: TextStyle(fontSize: 12, color: palette.inkMuted)),
                          ],
                        ),
                      ),
                      IconButton(icon: Icon(Icons.delete_outline, size: 18, color: palette.inkMuted), onPressed: () => cloud.deleteItem('challenges', c['id'].toString())),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(value: (doneDays / totalDays).clamp(0.0, 1.0), minHeight: 8, backgroundColor: palette.cardSoft, color: col),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('$doneDays/$totalDays', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: doneToday ? palette.success : palette.btnDark,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
                      ),
                      onPressed: () {
                        final nextDone = !doneToday;
                        final nextDays = nextDone ? (doneDays + 1).clamp(0, totalDays) : (doneDays - 1).clamp(0, totalDays);
                        cloud.saveItem('challenges', {...c, 'doneToday': nextDone, 'doneDays': nextDays}, toastMsg: nextDone ? 'Promise kept today! 🔥' : null);
                      },
                      child: Text(doneToday ? 'Done today ✓' : 'I did it today ✓'),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Future<void> _challengeSheet(BuildContext context, GlowlyCloudService cloud) async {
    final tCtrl = TextEditingController();
    final sCtrl = TextEditingController();
    final dCtrl = TextEditingController(text: '30');
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Start Challenge 🏆',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: tCtrl, autofocus: true, decoration: const InputDecoration(labelText: 'Challenge title')),
          const SizedBox(height: 10),
          TextField(controller: sCtrl, decoration: const InputDecoration(labelText: 'Daily rule')),
          const SizedBox(height: 10),
          TextField(controller: dCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total days')),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              if (tCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              cloud.saveItem('challenges', {
                'title': tCtrl.text.trim(),
                'subtitle': sCtrl.text.trim(),
                'totalDays': clampInt(dCtrl.text, 1, 366, 30),
                'doneDays': 0,
                'doneToday': false,
                'icon': '🔥',
                'color': '#D9467A',
              }, toastMsg: 'Challenge started 🏆');
            },
            child: const Text('Start'),
          ),
        ],
      ),
    );
  }
}

class WorkoutsScreen extends StatelessWidget {
  final GlowlyCloudService cloud;
  const WorkoutsScreen({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    final palette = cloud.palette;
    final list = (cloud.profile['workouts'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'MOVEMENT',
          title: 'Workouts',
          trailing: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))),
            onPressed: () => _addWorkout(context, cloud),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Log', style: TextStyle(fontSize: 12)),
          ),
        ),
        ...list.map((w) {
          final done = w['done'] == true;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlowlyCard(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Checkbox(
                  value: done,
                  onChanged: (_) => cloud.updateProfile((p) {
                    final l = List<Map<String, dynamic>>.from((p['workouts'] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)));
                    final i = l.indexWhere((x) => x['id'] == w['id']);
                    if (i >= 0) l[i]['done'] = !done;
                    p['workouts'] = l;
                  }),
                ),
                title: Text((w['title'] ?? '').toString(), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, decoration: done ? TextDecoration.lineThrough : null)),
                subtitle: Text('${w['day']} · ${w['type']} · ${w['duration']} min', style: TextStyle(fontSize: 11.5, color: palette.inkMuted)),
                trailing: IconButton(
                  icon: Icon(Icons.delete_outline, size: 18, color: palette.inkMuted),
                  onPressed: () => cloud.updateProfile((p) {
                    p['workouts'] = (p['workouts'] as List? ?? []).where((x) => x is Map && x['id'] != w['id']).toList();
                  }),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Future<void> _addWorkout(BuildContext context, GlowlyCloudService cloud) async {
    final tCtrl = TextEditingController();
    final dCtrl = TextEditingController(text: '40');
    String day = 'Mon';
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Log Workout 🏋️',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: tCtrl, autofocus: true, decoration: const InputDecoration(labelText: 'Workout name')),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: day,
                    decoration: const InputDecoration(labelText: 'Day'),
                    items: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'].map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                    onChanged: (v) => setS(() => day = v ?? 'Mon'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: dCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Minutes'))),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
              onPressed: () {
                if (tCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                cloud.updateProfile((p) {
                  final l = List<dynamic>.from(p['workouts'] as List? ?? []);
                  l.add({'id': genId('w'), 'day': day, 'title': tCtrl.text.trim(), 'duration': clampInt(dCtrl.text, 5, 240, 30), 'type': 'Pilates', 'done': false});
                  p['workouts'] = l;
                }, toastMsg: 'Workout added ✨');
              },
              child: const Text('Save Workout'),
            ),
          ],
        ),
      ),
    );
  }
}

class MealsScreen extends StatefulWidget {
  final GlowlyCloudService cloud;
  const MealsScreen({super.key, required this.cloud});

  @override
  State<MealsScreen> createState() => _MealsScreenState();
}

class _MealsScreenState extends State<MealsScreen> {
  String _day = 'Mon';

  @override
  Widget build(BuildContext context) {
    final cloud = widget.cloud;
    final palette = cloud.palette;
    final mealsMap = cloud.profile['meals'] is Map ? Map<String, dynamic>.from(cloud.profile['meals'] as Map) : <String, dynamic>{};
    final dayMeals = (mealsMap[_day] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    final macros = cloud.profile['macroTargets'] is Map ? Map<String, dynamic>.from(cloud.profile['macroTargets'] as Map) : {'kcal': 1750, 'protein': 95};
    final totalKcal = dayMeals.fold<int>(0, (a, b) => a + clampInt(b['kcal'], 0, 5000, 0));
    final totalProt = dayMeals.fold<int>(0, (a, b) => a + clampInt(b['protein'], 0, 300, 0));
    final recipes = (cloud.profile['recipes'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'NOURISHMENT',
          title: 'Meals & Macros',
          trailing: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))),
            onPressed: () => _addMeal(context, cloud),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Meal', style: TextStyle(fontSize: 12)),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'].map((d) => Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(label: Text(d), selected: _day == d, onSelected: (_) => setState(() => _day = d)),
            )).toList(),
          ),
        ),
        const SizedBox(height: 12),
        GlowlyCard(
          onTap: () => _editMacros(context, cloud),
          child: Row(
            children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Calories', style: TextStyle(fontSize: 11, color: palette.inkMuted)), Text('$totalKcal / ${macros['kcal']} kcal', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))])),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Protein', style: TextStyle(fontSize: 11, color: palette.inkMuted)), Text('${totalProt}g / ${macros['protein']}g', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))])),
              Icon(Icons.edit_outlined, size: 18, color: palette.inkMuted),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...dayMeals.map((m) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlowlyCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    GlowlyArtImage(art: m['art']?.toString(), width: 54, height: 54, borderRadius: BorderRadius.circular(14)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text((m['slot'] ?? 'MEAL').toString(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: palette.accent)),
                          Text((m['title'] ?? '').toString(), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                          Text('${m['kcal'] ?? 0} kcal · ${m['protein'] ?? 0}g protein', style: TextStyle(fontSize: 11.5, color: palette.inkMuted)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline, size: 18, color: palette.inkMuted),
                      onPressed: () => cloud.updateProfile((p) {
                        final mm = Map<String, dynamic>.from(p['meals'] as Map? ?? {});
                        mm[_day] = (mm[_day] as List? ?? []).where((x) => x is Map && x['id'] != m['id']).toList();
                        p['meals'] = mm;
                      }),
                    ),
                  ],
                ),
              ),
            )),
        const SizedBox(height: 14),
        Text('Recipe Box', style: palette.serif(size: 24)),
        const SizedBox(height: 8),
        ...recipes.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlowlyCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    GlowlyArtImage(art: r['art']?.toString(), width: 50, height: 50, borderRadius: BorderRadius.circular(12)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text((r['title'] ?? '').toString(), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                          Text('${r['prep'] ?? '15 min'} · ${r['kcal']} kcal', style: TextStyle(fontSize: 11.5, color: palette.inkMuted)),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        cloud.updateProfile((p) {
                          final mm = Map<String, dynamic>.from(p['meals'] as Map? ?? {});
                          final list = List<dynamic>.from(mm[_day] as List? ?? []);
                          list.add({'id': genId('m'), 'slot': 'MEAL', 'title': r['title'], 'kcal': r['kcal'], 'protein': r['protein'], 'art': r['art']});
                          mm[_day] = list;
                          p['meals'] = mm;
                        }, toastMsg: 'Added to $_day 🍓');
                      },
                      child: const Text('+ Day'),
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }

  Future<void> _addMeal(BuildContext context, GlowlyCloudService cloud) async {
    final tCtrl = TextEditingController();
    final kCtrl = TextEditingController(text: '450');
    final pCtrl = TextEditingController(text: '25');
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Add Meal ($_day) 🍓',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: tCtrl, autofocus: true, decoration: const InputDecoration(labelText: 'Meal name')),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: TextField(controller: kCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Calories'))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: pCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Protein (g)'))),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              if (tCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              cloud.updateProfile((p) {
                final mm = Map<String, dynamic>.from(p['meals'] as Map? ?? {});
                final list = List<dynamic>.from(mm[_day] as List? ?? []);
                list.add({'id': genId('m'), 'slot': 'MEAL', 'title': tCtrl.text.trim(), 'kcal': clampInt(kCtrl.text, 0, 5000, 400), 'protein': clampInt(pCtrl.text, 0, 200, 20), 'art': 'bowl'});
                mm[_day] = list;
                p['meals'] = mm;
              }, toastMsg: 'Meal added 🍓');
            },
            child: const Text('Save Meal'),
          ),
        ],
      ),
    );
  }

  Future<void> _editMacros(BuildContext context, GlowlyCloudService cloud) async {
    final mt = Map<String, dynamic>.from(cloud.profile['macroTargets'] as Map? ?? {});
    final kCtrl = TextEditingController(text: '${mt['kcal'] ?? 1750}');
    final pCtrl = TextEditingController(text: '${mt['protein'] ?? 95}');
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Daily Macro Targets',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: kCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Daily Calories (kcal)')),
          const SizedBox(height: 10),
          TextField(controller: pCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Daily Protein (g)')),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              Navigator.pop(ctx);
              cloud.updateProfile((p) {
                p['macroTargets'] = {'kcal': clampInt(kCtrl.text, 0, 10000, 1750), 'protein': clampInt(pCtrl.text, 0, 500, 95)};
              }, toastMsg: 'Targets updated 🍓');
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class GlowScreen extends StatelessWidget {
  final GlowlyCloudService cloud;
  const GlowScreen({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    final palette = cloud.palette;
    final g = cloud.profile['glow'] is Map ? Map<String, dynamic>.from(cloud.profile['glow'] as Map) : <String, dynamic>{};
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(palette: palette, kicker: 'SELF CARE', title: 'Glow & Cycle', subtitle: 'Skincare steps & cycle phase care'),
        GlowlyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Day ${g['cycleDay'] ?? 14} of ${g['cycleLength'] ?? 28}', style: palette.serif(size: 28)),
                  Chip(label: Text((g['phase'] ?? 'Follicular').toString(), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700))),
                ],
              ),
              const SizedBox(height: 6),
              Text((g['skinNotes'] ?? '').toString(), style: TextStyle(fontSize: 12.5, color: palette.inkMuted)),
              const SizedBox(height: 10),
              Row(
                children: [
                  OutlinedButton(
                    onPressed: () => _bumpDay(cloud, -1),
                    child: const Text('−1 Day'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText),
                    onPressed: () => _bumpDay(cloud, 1),
                    child: const Text('+1 Day'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _skinCard(context, cloud, 'amRoutine', 'AM Skincare ☀️', g['amRoutine'] as List? ?? []),
        const SizedBox(height: 12),
        _skinCard(context, cloud, 'pmRoutine', 'PM Skincare 🌙', g['pmRoutine'] as List? ?? []),
      ],
    );
  }

  void _bumpDay(GlowlyCloudService cloud, int delta) {
    cloud.updateProfile((p) {
      final g = Map<String, dynamic>.from(p['glow'] as Map? ?? {});
      final len = clampInt(g['cycleLength'], 15, 60, 28);
      final cur = clampInt(g['cycleDay'], 1, 60, 14);
      g['cycleDay'] = ((cur - 1 + delta + len) % len) + 1;
      p['glow'] = g;
    });
  }

  Widget _skinCard(BuildContext context, GlowlyCloudService cloud, String key, String title, List raw) {
    final palette = cloud.palette;
    final items = raw.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    return GlowlyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: palette.serif(size: 22)),
          ...items.map((st) {
            final done = st['done'] == true;
            return CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: done,
              title: Text((st['text'] ?? '').toString(), style: TextStyle(decoration: done ? TextDecoration.lineThrough : null)),
              onChanged: (_) => cloud.updateProfile((p) {
                final g = Map<String, dynamic>.from(p['glow'] as Map? ?? {});
                final list = List<Map<String, dynamic>>.from((g[key] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)));
                final i = list.indexWhere((x) => x['id'] == st['id']);
                if (i >= 0) list[i]['done'] = !done;
                g[key] = list;
                p['glow'] = g;
              }),
            );
          }),
        ],
      ),
    );
  }
}
