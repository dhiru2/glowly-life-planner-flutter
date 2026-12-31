import 'package:flutter/material.dart';
import '../models/planner_models.dart';
import '../services/glowly_cloud_service.dart';
import '../theme/glowly_theme.dart';
import '../widgets/common_widgets.dart';

class TravelScreen extends StatefulWidget {
  final GlowlyCloudService cloud;
  const TravelScreen({super.key, required this.cloud});

  @override
  State<TravelScreen> createState() => _TravelScreenState();
}

class _TravelScreenState extends State<TravelScreen> {
  String? _selectedTripId;

  @override
  Widget build(BuildContext context) {
    final cloud = widget.cloud;
    final palette = cloud.palette;
    final trips = (cloud.profile['trips'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    final active = trips.isEmpty
        ? null
        : trips.firstWhere((t) => t['id'] == _selectedTripId, orElse: () => trips.first);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'WANDERLUST',
          title: 'Travel',
          subtitle: 'Boarding passes, itineraries & packing checklists',
          trailing: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))),
            onPressed: () => _addTrip(context, cloud),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Trip', style: TextStyle(fontSize: 12)),
          ),
        ),
        if (trips.isNotEmpty) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: trips.map((tr) {
                final sel = tr['id'] == active?['id'];
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('${tr['dest']}'),
                    selected: sel,
                    onSelected: (_) => setState(() => _selectedTripId = tr['id'].toString()),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (active != null) ...[
          // Boarding Pass Hero Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF1B1418), Color(0xFF2E1E28)]),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('BOARDING PASS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.5, color: Colors.white60)),
                    Text('LEAVING IN ${active['daysLeft'] ?? 0} DAYS', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFFFFA8C7))),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text((active['from'] ?? 'DEL').toString(), style: palette.serif(size: 36, color: Colors.white)),
                    const Expanded(child: Center(child: Icon(Icons.flight_takeoff_rounded, color: Colors.white70))),
                    Text((active['to'] ?? 'MXP').toString(), style: palette.serif(size: 36, color: Colors.white)),
                  ],
                ),
                Text('${active['dest']} · ${active['subtitle'] ?? ''}', style: const TextStyle(fontSize: 12.5, color: Colors.white70)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Flight ${active['flight'] ?? 'GL 2027'} · Seat ${active['seat'] ?? '12A'}', style: const TextStyle(fontSize: 11.5, color: Colors.white60)),
                    Text('${formatMoney((active['saved'] as num?) ?? 0, cloud.currency)} / ${formatMoney((active['budget'] as num?) ?? 0, cloud.currency)}',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF7CE0A6))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlowlyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Itinerary', style: palette.serif(size: 22)),
                const SizedBox(height: 8),
                ...((active['itinerary'] as List? ?? []).whereType<Map>()).map((it) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: palette.accentSoft, borderRadius: BorderRadius.circular(8)),
                            child: Text((it['day'] ?? 'Day').toString(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: palette.accentInk)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text((it['plan'] ?? '').toString(), style: const TextStyle(fontSize: 13))),
                        ],
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GlowlyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Packing List', style: palette.serif(size: 22)),
                ...((active['packing'] as List? ?? []).asMap().entries).map((entry) {
                  final idx = entry.key;
                  final item = Map<String, dynamic>.from(entry.value as Map);
                  final done = item['done'] == true;
                  return CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: done,
                    title: Text((item['text'] ?? '').toString(), style: TextStyle(decoration: done ? TextDecoration.lineThrough : null)),
                    onChanged: (_) => cloud.updateProfile((p) {
                      final list = List<Map<String, dynamic>>.from((p['trips'] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)));
                      final ti = list.indexWhere((x) => x['id'] == active['id']);
                      if (ti >= 0) {
                        final pk = List<Map<String, dynamic>>.from((list[ti]['packing'] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)));
                        if (idx < pk.length) pk[idx]['done'] = !done;
                        list[ti]['packing'] = pk;
                      }
                      p['trips'] = list;
                    }),
                  );
                }),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _addTrip(BuildContext context, GlowlyCloudService cloud) async {
    final destCtrl = TextEditingController();
    final toCtrl = TextEditingController(text: 'CDG');
    final budCtrl = TextEditingController(text: '120000');
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Plan a Trip ✈️',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: destCtrl, autofocus: true, decoration: const InputDecoration(labelText: 'Destination')),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: TextField(controller: toCtrl, decoration: const InputDecoration(labelText: 'Airport code'))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: budCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Budget'))),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              if (destCtrl.text.trim().isEmpty) return;
              final id = genId('tr');
              Navigator.pop(ctx);
              cloud.updateProfile((p) {
                final l = List<dynamic>.from(p['trips'] as List? ?? []);
                l.insert(0, {
                  'id': id, 'dest': destCtrl.text.trim(), 'subtitle': '2027 Escape', 'from': 'DEL', 'to': toCtrl.text.trim().toUpperCase(),
                  'depart': '09:30', 'arrive': '14:15', 'flight': 'GL 2027', 'seat': '12A', 'daysLeft': 60,
                  'budget': clampNum(budCtrl.text, 0, 1e10, 100000), 'saved': 0, 'art': 'paris',
                  'itinerary': [{'day': 'Day 1', 'plan': 'Arrive & explore local cafes'}],
                  'packing': [{'text': 'Passport & travel essentials', 'done': false}],
                });
                p['trips'] = l;
              }, toastMsg: 'Trip created ✈️');
              setState(() => _selectedTripId = id);
            },
            child: const Text('Save Trip'),
          ),
        ],
      ),
    );
  }
}

class LibraryScreen extends StatelessWidget {
  final GlowlyCloudService cloud;
  const LibraryScreen({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    final palette = cloud.palette;
    final books = (cloud.profile['library'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'READING LIST',
          title: 'Library',
          trailing: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))),
            onPressed: () => _addBook(context, cloud),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Book', style: TextStyle(fontSize: 12)),
          ),
        ),
        ...books.map((b) {
          final prog = clampNum(b['progress'], 0, 100, 0);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlowlyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text((b['title'] ?? '').toString(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
                      Chip(label: Text((b['status'] ?? 'Reading').toString(), style: const TextStyle(fontSize: 11))),
                    ],
                  ),
                  Text((b['author'] ?? '').toString(), style: TextStyle(fontSize: 12, color: palette.inkMuted)),
                  Slider(
                    min: 0,
                    max: 100,
                    value: prog,
                    onChanged: (v) => cloud.updateProfile((p) {
                      final l = List<Map<String, dynamic>>.from((p['library'] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)));
                      final i = l.indexWhere((x) => x['id'] == b['id']);
                      if (i >= 0) {
                        l[i]['progress'] = v.round();
                        l[i]['status'] = v.round() == 100 ? 'Finished' : v.round() > 0 ? 'Reading' : 'Want to read';
                      }
                      p['library'] = l;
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

  Future<void> _addBook(BuildContext context, GlowlyCloudService cloud) async {
    final tCtrl = TextEditingController();
    final aCtrl = TextEditingController();
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Add Book 📚',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: tCtrl, autofocus: true, decoration: const InputDecoration(labelText: 'Book title')),
          const SizedBox(height: 10),
          TextField(controller: aCtrl, decoration: const InputDecoration(labelText: 'Author')),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              if (tCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              cloud.updateProfile((p) {
                final l = List<dynamic>.from(p['library'] as List? ?? []);
                l.insert(0, {'id': genId('lb'), 'title': tCtrl.text.trim(), 'author': aCtrl.text.trim(), 'status': 'Want to read', 'progress': 0, 'rating': 0});
                p['library'] = l;
              }, toastMsg: 'Book added 📚');
            },
            child: const Text('Save Book'),
          ),
        ],
      ),
    );
  }
}

class LearningScreen extends StatelessWidget {
  final GlowlyCloudService cloud;
  const LearningScreen({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    final palette = cloud.palette;
    final list = (cloud.profile['learning'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'UPSKILL',
          title: 'Learning',
          trailing: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))),
            onPressed: () => _addSkill(context, cloud),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Skill', style: TextStyle(fontSize: 12)),
          ),
        ),
        ...list.map((s) {
          final hrs = clampNum(s['hours'], 0, 10000, 0);
          final target = clampNum(s['targetHours'], 1, 10000, 20);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlowlyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text((s['title'] ?? '').toString(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
                      FilledButton.tonal(
                        onPressed: () => cloud.updateProfile((p) {
                          final l = List<Map<String, dynamic>>.from((p['learning'] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)));
                          final i = l.indexWhere((x) => x['id'] == s['id']);
                          if (i >= 0) l[i]['hours'] = hrs + 1;
                          p['learning'] = l;
                        }, toastMsg: '+1 hr studied 🎓'),
                        child: const Text('+1 hr', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  Text('${s['platform'] ?? 'Self-paced'} · ${hrs.round()}/${target.round()} hrs', style: TextStyle(fontSize: 12, color: palette.inkMuted)),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(value: (hrs / target).clamp(0.0, 1.0), minHeight: 7, backgroundColor: palette.cardSoft, color: palette.accent),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Future<void> _addSkill(BuildContext context, GlowlyCloudService cloud) async {
    final tCtrl = TextEditingController();
    final hCtrl = TextEditingController(text: '20');
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Add Skill 🎓',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: tCtrl, autofocus: true, decoration: const InputDecoration(labelText: 'Skill or course')),
          const SizedBox(height: 10),
          TextField(controller: hCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Target hours')),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              if (tCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              cloud.updateProfile((p) {
                final l = List<dynamic>.from(p['learning'] as List? ?? []);
                l.insert(0, {'id': genId('ln'), 'title': tCtrl.text.trim(), 'platform': 'Self-paced', 'hours': 0, 'targetHours': clampInt(hCtrl.text, 1, 500, 20), 'nextStep': ''});
                p['learning'] = l;
              }, toastMsg: 'Skill added 🎓');
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class HouseholdScreen extends StatelessWidget {
  final GlowlyCloudService cloud;
  const HouseholdScreen({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    final palette = cloud.palette;
    final list = (cloud.profile['household'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'HOME SANCTUARY',
          title: 'Household',
          trailing: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))),
            onPressed: () => _addChore(context, cloud),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Chore', style: TextStyle(fontSize: 12)),
          ),
        ),
        ...list.map((h) {
          final done = h['done'] == true;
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
                    final l = List<Map<String, dynamic>>.from((p['household'] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)));
                    final i = l.indexWhere((x) => x['id'] == h['id']);
                    if (i >= 0) l[i]['done'] = !done;
                    p['household'] = l;
                  }),
                ),
                title: Text((h['title'] ?? '').toString(), style: TextStyle(fontWeight: FontWeight.w600, decoration: done ? TextDecoration.lineThrough : null)),
                subtitle: Text('${h['room'] ?? 'Home'} · ${h['freq'] ?? 'Weekly'}', style: TextStyle(fontSize: 11.5, color: palette.inkMuted)),
                trailing: IconButton(
                  icon: Icon(Icons.delete_outline, size: 18, color: palette.inkMuted),
                  onPressed: () => cloud.updateProfile((p) {
                    p['household'] = (p['household'] as List? ?? []).where((x) => x is Map && x['id'] != h['id']).toList();
                  }),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Future<void> _addChore(BuildContext context, GlowlyCloudService cloud) async {
    final ctrl = TextEditingController();
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Add Household Task 🏡',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'Chore or bill')),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              if (ctrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              cloud.updateProfile((p) {
                final l = List<dynamic>.from(p['household'] as List? ?? []);
                l.insert(0, {'id': genId('hh'), 'title': ctrl.text.trim(), 'freq': 'Weekly', 'room': 'Home', 'done': false});
                p['household'] = l;
              });
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class GroceriesScreen extends StatelessWidget {
  final GlowlyCloudService cloud;
  const GroceriesScreen({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    final palette = cloud.palette;
    final list = (cloud.profile['groceries'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'MARKET RUN',
          title: 'Groceries',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: () => cloud.updateProfile((p) {
                  p['groceries'] = (p['groceries'] as List? ?? []).where((x) => x is Map && x['done'] != true).toList();
                }, toastMsg: 'Cleared checked items'),
                child: const Text('Clear ✓', style: TextStyle(fontSize: 12)),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))),
                onPressed: () => _addGrocery(context, cloud),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Item', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
        ...list.map((g) {
          final done = g['done'] == true;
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
                    final l = List<Map<String, dynamic>>.from((p['groceries'] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)));
                    final i = l.indexWhere((x) => x['id'] == g['id']);
                    if (i >= 0) l[i]['done'] = !done;
                    p['groceries'] = l;
                  }),
                ),
                title: Text((g['name'] ?? '').toString(), style: TextStyle(fontWeight: FontWeight.w600, decoration: done ? TextDecoration.lineThrough : null)),
                subtitle: Text((g['cat'] ?? 'Pantry').toString(), style: TextStyle(fontSize: 11.5, color: palette.inkMuted)),
                trailing: IconButton(
                  icon: Icon(Icons.delete_outline, size: 18, color: palette.inkMuted),
                  onPressed: () => cloud.updateProfile((p) {
                    p['groceries'] = (p['groceries'] as List? ?? []).where((x) => x is Map && x['id'] != g['id']).toList();
                  }),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Future<void> _addGrocery(BuildContext context, GlowlyCloudService cloud) async {
    final ctrl = TextEditingController();
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Add Grocery Item 🧺',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'Item name')),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              if (ctrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              cloud.updateProfile((p) {
                final l = List<dynamic>.from(p['groceries'] as List? ?? []);
                l.insert(0, {'id': genId('gr'), 'name': ctrl.text.trim(), 'cat': 'Produce', 'done': false});
                p['groceries'] = l;
              });
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class PeopleScreen extends StatelessWidget {
  final GlowlyCloudService cloud;
  const PeopleScreen({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    final palette = cloud.palette;
    final people = (cloud.profile['people'] as List? ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'INNER CIRCLE',
          title: 'People',
          subtitle: 'Birthdays, weekly check-ins & thoughtful gift ideas',
          trailing: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: palette.btnDark, foregroundColor: palette.btnDarkText, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99))),
            onPressed: () => _addPerson(context, cloud),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: const Text('Person', style: TextStyle(fontSize: 12)),
          ),
        ),
        ...people.map((pe) {
          final days = daysUntilMmDd((pe['birthday'] ?? '').toString());
          final checked = pe['checkedIn'] == true;
          final c = parseHexColor((pe['color'] ?? '#D9467A').toString());
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlowlyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(backgroundColor: c, radius: 18, child: Text((pe['name'] ?? 'P').toString().substring(0, 1).toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text((pe['name'] ?? '').toString(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                            Text('${pe['relation'] ?? 'Friend'} · Bday in $days days', style: TextStyle(fontSize: 12, color: palette.inkMuted)),
                          ],
                        ),
                      ),
                      FilterChip(
                        label: Text(checked ? 'Checked in ✓' : 'Check in', style: const TextStyle(fontSize: 11)),
                        selected: checked,
                        onSelected: (_) => cloud.updateProfile((p) {
                          final l = List<Map<String, dynamic>>.from((p['people'] as List? ?? []).whereType<Map>().map((x) => Map<String, dynamic>.from(x)));
                          final i = l.indexWhere((x) => x['id'] == pe['id']);
                          if (i >= 0) l[i]['checkedIn'] = !checked;
                          p['people'] = l;
                        }),
                      ),
                    ],
                  ),
                  if ((pe['gift'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('🎁 Gift idea: ${pe['gift']}', style: TextStyle(fontSize: 12, color: palette.inkMuted)),
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Future<void> _addPerson(BuildContext context, GlowlyCloudService cloud) async {
    final nCtrl = TextEditingController();
    final bCtrl = TextEditingController(text: '05-15');
    final gCtrl = TextEditingController();
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Add Person ✨',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: nCtrl, autofocus: true, decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 10),
          TextField(controller: bCtrl, decoration: const InputDecoration(labelText: 'Birthday (MM-DD)')),
          const SizedBox(height: 10),
          TextField(controller: gCtrl, decoration: const InputDecoration(labelText: 'Gift idea')),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              if (nCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              cloud.updateProfile((p) {
                final l = List<dynamic>.from(p['people'] as List? ?? []);
                l.insert(0, {'id': genId('pe'), 'name': nCtrl.text.trim(), 'relation': 'Friend', 'birthday': bCtrl.text.trim(), 'gift': gCtrl.text.trim(), 'color': '#D9467A', 'checkedIn': false});
                p['people'] = l;
              }, toastMsg: 'Added ✨');
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
