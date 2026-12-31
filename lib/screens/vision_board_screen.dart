import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/planner_models.dart';
import '../services/glowly_cloud_service.dart';
import '../theme/glowly_theme.dart';
import '../widgets/common_widgets.dart';

class VisionBoardScreen extends StatefulWidget {
  final GlowlyCloudService cloud;
  const VisionBoardScreen({super.key, required this.cloud});

  @override
  State<VisionBoardScreen> createState() => _VisionBoardScreenState();
}

class _VisionBoardScreenState extends State<VisionBoardScreen> {
  String _tab = 'canvas'; // canvas | grid | blueprint
  String? _selectedPinId;
  final Map<String, Offset> _dragOverrides = {};

  @override
  Widget build(BuildContext context) {
    final cloud = widget.cloud;
    final palette = cloud.palette;
    final yearMeta = cloud.profile['yearMeta'] is Map
        ? Map<String, dynamic>.from(cloud.profile['yearMeta'] as Map)
        : <String, dynamic>{};
    final boardBg = (yearMeta['boardBg'] ?? 'craft').toString();
    final pins = List<Map<String, dynamic>>.from(cloud.visionPins)
      ..sort((a, b) => clampInt(a['z'], 1, 500, 5).compareTo(clampInt(b['z'], 1, 500, 5)));
    final selectedPin = _selectedPinId == null
        ? null
        : pins.cast<Map<String, dynamic>?>().firstWhere((p) => p?['id'] == _selectedPinId, orElse: () => null);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        SectionHeader(
          palette: palette,
          kicker: 'VISION 2027',
          title: 'Vision Board',
          subtitle: cloud.isHi
              ? 'Chart paper pe photos drag-drop karo, rotate/resize karo, wallpaper jaisa banao ✨'
              : 'Drag & drop photos, sticky notes, and stickers on your chart-paper board ✨',
          trailing: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: palette.btnDark,
              foregroundColor: palette.btnDarkText,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
            ),
            onPressed: () => _pickAndAddPhoto(cloud),
            icon: const Icon(Icons.add_photo_alternate_outlined, size: 16),
            label: const Text('Photo', style: TextStyle(fontSize: 12)),
          ),
        ),

        // Mode Tabs + Quick Add Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _modeChip(palette, 'canvas', 'Chart Paper'),
              const SizedBox(width: 6),
              _modeChip(palette, 'grid', 'Gallery'),
              const SizedBox(width: 6),
              _modeChip(palette, 'blueprint', '2027 Blueprint'),
              const SizedBox(width: 10),
              ActionChip(
                label: const Text('+ Sticky Note', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                onPressed: () => _addQuoteModal(context, cloud),
              ),
              const SizedBox(width: 6),
              ActionChip(
                label: const Text('+ Sticker', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                onPressed: () => _addStickerModal(context, cloud),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (_tab == 'canvas') ...[
          // Paper Texture Selector
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final bg in const [
                  ('craft', 'Craft Paper', Color(0xFFEFE5D5)),
                  ('blush', 'Blush Dots', Color(0xFFFAF0F4)),
                  ('cork', 'Cork Board', Color(0xFFCFA87E)),
                  ('grid', 'Studio Grid', Color(0xFFFAF8F4)),
                  ('midnight', 'Midnight', Color(0xFF141018)),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: bg.$3, radius: 7),
                      label: Text(bg.$2, style: const TextStyle(fontSize: 11.5)),
                      selected: boardBg == bg.$1,
                      onSelected: (_) {
                        cloud.updateProfile((p) {
                          final ym = Map<String, dynamic>.from(p['yearMeta'] as Map? ?? {});
                          ym['boardBg'] = bg.$1;
                          p['yearMeta'] = ym;
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Freeform Interactive Chart-Paper Canvas
          LayoutBuilder(
            builder: (ctx, constraints) {
              final canvasW = constraints.maxWidth;
              final canvasH = (canvasW * 1.32).clamp(440.0, 620.0);
              return GestureDetector(
                onTap: () => setState(() => _selectedPinId = null),
                child: Container(
                  width: canvasW,
                  height: canvasH,
                  clipBehavior: Clip.antiAlias,
                  decoration: _boardDecoration(boardBg),
                  child: Stack(
                    children: [
                      if (pins.isEmpty)
                        Center(
                          child: Text(
                            'Tap + Photo or + Sticky Note to start your board ✨',
                            style: TextStyle(color: boardBg == 'midnight' ? Colors.white70 : Colors.black54),
                          ),
                        ),
                      ...pins.map((pin) {
                        final id = pin['id'].toString();
                        final pos = _dragOverrides[id] ??
                            Offset(
                              clampNum(pin['x'], 0, 92, 10),
                              clampNum(pin['y'], 0, 92, 10),
                            );
                        final wPct = clampNum(pin['w'], 18, 72, 42);
                        final rotDeg = clampNum(pin['rot'], -45, 45, 0);
                        final left = (pos.dx / 100.0) * canvasW;
                        final top = (pos.dy / 100.0) * canvasH;
                        final pinW = (wPct / 100.0) * canvasW;
                        final selected = _selectedPinId == id;

                        return Positioned(
                          left: left,
                          top: top,
                          width: pinW,
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedPinId = id),
                            onPanStart: (_) {
                              setState(() {
                                _selectedPinId = id;
                                _dragOverrides[id] = pos;
                              });
                            },
                            onPanUpdate: (details) {
                              final cur = _dragOverrides[id] ?? pos;
                              final nx = (cur.dx + (details.delta.dx / canvasW) * 100).clamp(0.0, 90.0);
                              final ny = (cur.dy + (details.delta.dy / canvasH) * 100).clamp(0.0, 90.0);
                              setState(() => _dragOverrides[id] = Offset(nx, ny));
                            },
                            onPanEnd: (_) async {
                              final finalPos = _dragOverrides.remove(id);
                              if (finalPos == null) return;
                              final maxZ = pins.fold<int>(2, (m, x) => math.max(m, clampInt(x['z'], 1, 500, 2)));
                              await cloud.saveItem('visionPins', {
                                ...pin,
                                'x': double.parse(finalPos.dx.toStringAsFixed(1)),
                                'y': double.parse(finalPos.dy.toStringAsFixed(1)),
                                'z': math.min(490, maxZ + 1),
                              });
                            },
                            child: Transform.rotate(
                              angle: rotDeg * math.pi / 180,
                              child: _buildPinWidget(pin, selected, palette),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              );
            },
          ),

          // Selected Pin Quick Inspector Bar
          if (selectedPin != null) ...[
            const SizedBox(height: 12),
            GlowlyCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Selected: ${selectedPin['title'] ?? 'Pin'}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                        onPressed: () {
                          final id = selectedPin['id'].toString();
                          setState(() => _selectedPinId = null);
                          cloud.deleteItem('visionPins', id, toastMsg: 'Pin removed');
                        },
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final frame in const ['polaroid', 'tape', 'pin', 'clean', 'sticky'])
                        ChoiceChip(
                          label: Text(frame, style: const TextStyle(fontSize: 11)),
                          selected: (selectedPin['frame'] ?? 'polaroid') == frame,
                          onSelected: (_) => cloud.saveItem('visionPins', {...selectedPin, 'frame': frame}),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text('Size', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                      Expanded(
                        child: Slider(
                          min: 22,
                          max: 72,
                          value: clampNum(selectedPin['w'], 22, 72, 42),
                          onChanged: (v) => cloud.saveItem('visionPins', {...selectedPin, 'w': v.round()}),
                        ),
                      ),
                      const Text('Tilt', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                      Expanded(
                        child: Slider(
                          min: -20,
                          max: 20,
                          value: clampNum(selectedPin['rot'], -20, 20, 0),
                          onChanged: (v) => cloud.saveItem('visionPins', {...selectedPin, 'rot': v.round()}),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ] else if (_tab == 'grid') ...[
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.85,
            ),
            itemCount: pins.length,
            itemBuilder: (_, i) {
              final pin = pins[i];
              return GlowlyCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: pin['kind'] == 'photo'
                          ? GlowlyArtImage(
                              art: pin['art']?.toString(),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
                            )
                          : Container(
                              decoration: BoxDecoration(
                                color: palette.accentSoft,
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
                              ),
                              padding: const EdgeInsets.all(14),
                              child: Center(
                                child: Text(
                                  (pin['caption']?.toString().isNotEmpty == true ? pin['caption'] : pin['title']).toString(),
                                  textAlign: TextAlign.center,
                                  style: palette.serif(size: 18, italic: true),
                                ),
                              ),
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              (pin['title'] ?? '').toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => cloud.deleteItem('visionPins', pin['id'].toString()),
                            child: Icon(Icons.delete_outline, size: 16, color: palette.inkMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ] else ...[
          // 2027 Blueprint Tab (Word of the Year, Mantra & Quarterly Roadmap)
          GlowlyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('WORD OF 2027', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: palette.inkMuted)),
                    IconButton(
                      icon: Icon(Icons.edit_outlined, size: 18, color: palette.inkMuted),
                      onPressed: () => _editYearWord(context, cloud),
                    ),
                  ],
                ),
                Text((yearMeta['word'] ?? 'RADIANT').toString(), style: palette.serif(size: 40, color: palette.accent)),
                const SizedBox(height: 6),
                Text((yearMeta['mantra'] ?? '').toString(), style: TextStyle(fontSize: 13.5, color: palette.inkMuted, height: 1.45)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...((yearMeta['quarters'] as List? ?? []).whereType<Map>()).map((q) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlowlyCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${q['q']} · ${q['title']}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text((q['focus'] ?? '').toString(), style: TextStyle(fontSize: 12.5, color: palette.inkMuted)),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _modeChip(GlowlyPalette palette, String id, String label) {
    final active = _tab == id;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: active ? palette.btnDarkText : palette.ink)),
      selected: active,
      selectedColor: palette.btnDark,
      onSelected: (_) => setState(() => _tab = id),
    );
  }

  BoxDecoration _boardDecoration(String bg) {
    switch (bg) {
      case 'blush':
        return BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFFDF6F9), Color(0xFFF7E5ED)]),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFF0CEDB), width: 2),
        );
      case 'cork':
        return BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFD8B48B), Color(0xFFC29668)]),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF6E4B32), width: 5),
        );
      case 'grid':
        return BoxDecoration(
          color: const Color(0xFFFAF8F4),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE4DBD1), width: 2),
        );
      case 'midnight':
        return BoxDecoration(
          color: const Color(0xFF141018),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF2E2436), width: 2),
        );
      default:
        return BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFF5EDE0), Color(0xFFE9DBC7)]),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFDCCBB2), width: 2),
        );
    }
  }

  Widget _buildPinWidget(Map<String, dynamic> pin, bool selected, GlowlyPalette palette) {
    final kind = (pin['kind'] ?? 'photo').toString();
    final frame = (pin['frame'] ?? 'polaroid').toString();

    Widget content;
    if (kind == 'sticker') {
      content = Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E8),
          borderRadius: BorderRadius.circular(99),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 4))],
        ),
        child: Text(
          (pin['title'] ?? '✨ 2027').toString(),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF1E171B)),
        ),
      );
    } else if (kind == 'quote') {
      final isDark = pin['bg'] == 'espresso';
      content = Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E171B) : const Color(0xFFFDF3D0),
          borderRadius: BorderRadius.circular(6),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 5))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              (pin['title'] ?? '').toString(),
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: isDark ? Colors.white70 : Colors.black54),
            ),
            const SizedBox(height: 4),
            Text(
              (pin['caption'] ?? '').toString(),
              style: palette.serif(size: 16, italic: true, color: isDark ? Colors.white : const Color(0xFF1E171B)),
            ),
          ],
        ),
      );
    } else {
      content = Container(
        padding: frame == 'polaroid'
            ? const EdgeInsets.fromLTRB(6, 6, 6, 16)
            : frame == 'clean'
                ? EdgeInsets.zero
                : const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(frame == 'clean' ? 12 : 4),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: pin['tall'] == true ? 0.82 : 1.08,
              child: GlowlyArtImage(
                art: pin['art']?.toString(),
                borderRadius: BorderRadius.circular(frame == 'clean' ? 12 : 2),
              ),
            ),
            if (frame == 'polaroid') ...[
              const SizedBox(height: 5),
              Text(
                (pin['title'] ?? '').toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Color(0xFF1E171B)),
              ),
            ],
          ],
        ),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: selected
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: palette.accent, width: 2.2),
                )
              : null,
          child: content,
        ),
        if (frame == 'tape' && kind != 'sticker')
          Positioned(
            top: -8,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 46,
                height: 14,
                decoration: BoxDecoration(
                  color: parseHexColor((pin['tape'] ?? '#F5B8CE').toString()).withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        if (frame == 'pin' && kind != 'sticker')
          const Positioned(
            top: -7,
            left: 0,
            right: 0,
            child: Center(
              child: CircleAvatar(radius: 6.5, backgroundColor: Color(0xFFD9467A)),
            ),
          ),
      ],
    );
  }

  Future<void> _pickAndAddPhoto(GlowlyCloudService cloud) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 540, imageQuality: 70);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final b64 = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      final id = await cloud.saveItem(
        'visionPins',
        {
          'kind': 'photo',
          'title': picked.name.split('.').first.replaceAll(RegExp(r'[_-]+'), ' '),
          'caption': '',
          'category': 'Dream Life',
          'quarter': '2027',
          'art': b64,
          'bg': 'blush',
          'tall': false,
          'starred': true,
          'x': 16 + math.Random().nextInt(32),
          'y': 14 + math.Random().nextInt(36),
          'w': 42,
          'rot': math.Random().nextBool() ? -3 : 3,
          'z': 20,
          'frame': 'polaroid',
          'tape': '#F5B8CE',
        },
        toastMsg: 'Photo pinned to Vision Board ✨',
      );
      if (id != null && mounted) setState(() => _selectedPinId = id);
    } catch (_) {
      // Fallback: let user pick from preset aesthetic photos
      if (!mounted) return;
      await showGlowlySheet(
        context: context,
        palette: cloud.palette,
        title: 'Add Aesthetic Photo ✨',
        builder: (ctx) => Wrap(
          spacing: 10,
          runSpacing: 10,
          children: kPresetAssetPaths.keys.map((k) {
            return GestureDetector(
              onTap: () async {
                Navigator.pop(ctx);
                await cloud.saveItem(
                  'visionPins',
                  {
                    'kind': 'photo',
                    'title': k[0].toUpperCase() + k.substring(1),
                    'caption': '',
                    'category': 'Dream Life',
                    'quarter': '2027',
                    'art': k,
                    'bg': 'blush',
                    'tall': false,
                    'starred': true,
                    'x': 16 + math.Random().nextInt(32),
                    'y': 14 + math.Random().nextInt(36),
                    'w': 42,
                    'rot': -2,
                    'z': 20,
                    'frame': 'polaroid',
                    'tape': '#F5B8CE',
                  },
                  toastMsg: 'Photo pinned ✨',
                );
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: GlowlyArtImage(art: k, width: 92, height: 92),
              ),
            );
          }).toList(),
        ),
      );
    }
  }

  Future<void> _addQuoteModal(BuildContext context, GlowlyCloudService cloud) async {
    final tCtrl = TextEditingController();
    final cCtrl = TextEditingController();
    String bg = 'cream';
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Add Sticky Affirmation 📝',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: tCtrl, decoration: const InputDecoration(labelText: 'Short title')),
            const SizedBox(height: 10),
            TextField(controller: cCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Affirmation / quote')),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(label: const Text('Butter Yellow'), selected: bg == 'cream', onSelected: (_) => setS(() => bg = 'cream')),
                ChoiceChip(label: const Text('Espresso Dark'), selected: bg == 'espresso', onSelected: (_) => setS(() => bg = 'espresso')),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
              onPressed: () {
                if (tCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                cloud.saveItem('visionPins', {
                  'kind': 'quote',
                  'title': tCtrl.text.trim(),
                  'caption': cCtrl.text.trim(),
                  'category': 'Affirmations',
                  'quarter': '2027',
                  'bg': bg,
                  'art': '',
                  'tall': false,
                  'starred': false,
                  'x': 20,
                  'y': 22,
                  'w': 44,
                  'rot': -2,
                  'z': 22,
                  'frame': 'sticky',
                  'tape': '#F3C1D4',
                }, toastMsg: 'Sticky note added 📝');
              },
              child: const Text('Stick on Board'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addStickerModal(BuildContext context, GlowlyCloudService cloud) async {
    const presets = ['✨ 2027 GLOW', '🌸 SOFT LIFE', '✈️ TRAVEL MORE', '🥂 MAIN CHARACTER', '💸 ABUNDANCE', '🦋 NEW ERA'];
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Add Sticker ✨',
      builder: (ctx) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: presets.map((s) {
          return ActionChip(
            label: Text(s, style: const TextStyle(fontWeight: FontWeight.w700)),
            onPressed: () {
              Navigator.pop(ctx);
              cloud.saveItem('visionPins', {
                'kind': 'sticker',
                'title': s,
                'caption': '',
                'category': 'Affirmations',
                'quarter': '2027',
                'art': '',
                'bg': 'cream',
                'tall': false,
                'starred': false,
                'x': 26,
                'y': 30,
                'w': 36,
                'rot': -4,
                'z': 25,
                'frame': 'clean',
                'tape': '#F5B8CE',
              }, toastMsg: 'Sticker added ✨');
            },
          );
        }).toList(),
      ),
    );
  }

  Future<void> _editYearWord(BuildContext context, GlowlyCloudService cloud) async {
    final ym = Map<String, dynamic>.from(cloud.profile['yearMeta'] as Map? ?? {});
    final wCtrl = TextEditingController(text: (ym['word'] ?? 'RADIANT').toString());
    final mCtrl = TextEditingController(text: (ym['mantra'] ?? '').toString());
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: '2027 Word & Mantra',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: wCtrl, decoration: const InputDecoration(labelText: 'Word of the year')),
          const SizedBox(height: 10),
          TextField(controller: mCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Personal mantra')),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cloud.palette.btnDark, foregroundColor: cloud.palette.btnDarkText),
            onPressed: () {
              Navigator.pop(ctx);
              cloud.updateProfile((p) {
                final cur = Map<String, dynamic>.from(p['yearMeta'] as Map? ?? {});
                cur['word'] = wCtrl.text.trim().toUpperCase();
                cur['mantra'] = mCtrl.text.trim();
                p['yearMeta'] = cur;
              }, toastMsg: '2027 mantra saved ✨');
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
