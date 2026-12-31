import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/planner_models.dart';
import '../services/glowly_cloud_service.dart';
import '../theme/glowly_theme.dart';
import '../widgets/common_widgets.dart';

const List<(String, String, Color)> _kBoardTextures = [
  ('craft', 'Craft Paper', Color(0xFFEBDCC6)),
  ('blush', 'Dot Studio', Color(0xFFF3F8EE)),
  ('cork', 'Cork Board', Color(0xFFD2A679)),
  ('grid', 'Notebook Grid', Color(0xFFFAF9F5)),
  ('midnight', 'Midnight', Color(0xFF121A16)),
];

const List<(String, String)> _kTapeColors = [
  ('#C8F29A', 'Mint'),
  ('#FFDCC2', 'Peach'),
  ('#D1E6FF', 'Sky'),
  ('#F6BDD1', 'Blush'),
  ('#FCE89D', 'Butter'),
  ('#DFD3FE', 'Lavender'),
];

const List<(String, String, Color, Color)> _kNoteThemes = [
  ('cream', 'Butter', Color(0xFFFFF4C7), Color(0xFF2B2112)),
  ('mint', 'Mint', Color(0xFFD9F7BE), Color(0xFF112A1C)),
  ('peach', 'Peach', Color(0xFFFFDFC7), Color(0xFF331B0E)),
  ('sky', 'Sky', Color(0xFFD7EAFF), Color(0xFF102A49)),
  ('lavender', 'Lilac', Color(0xFFECE4FF), Color(0xFF2B1C4E)),
  ('espresso', 'Ink Dark', Color(0xFF13221B), Color(0xFFF5FAF6)),
];

const List<String> _kStickerPresets = [
  '✨ 2027 GLOW',
  '💸 ABUNDANCE',
  '✈️ TRAVEL MORE',
  '🌿 SOFT LIFE',
  '🔥 LOCKED IN',
  '🥂 MAIN CHARACTER',
  '💪 STRONG & FIT',
  '🧘‍♀️ INNER PEACE',
  '🏠 DREAM HOME',
  '📚 KEEP LEARNING',
  '🦋 NEW ERA',
  '💻 BUILD & WIN',
];

class VisionBoardScreen extends StatefulWidget {
  final GlowlyCloudService cloud;
  const VisionBoardScreen({super.key, required this.cloud});

  @override
  State<VisionBoardScreen> createState() => _VisionBoardScreenState();
}

class _VisionBoardScreenState extends State<VisionBoardScreen> {
  String _tab = 'canvas'; // canvas | grid | blueprint
  String _galleryFilter = 'All';
  String? _selectedPinId;
  String? _draggingPinId;
  int _collageSeed = 0;

  // 60fps local overrides during drag / slider interaction (commits once on release!)
  final Map<String, Offset> _dragOverrides = {};
  final Map<String, double> _sizeOverrides = {};
  final Map<String, double> _rotOverrides = {};

  @override
  Widget build(BuildContext context) {
    final cloud = widget.cloud;
    final palette = cloud.palette;
    final isHi = cloud.isHi;
    final yearMeta = cloud.profile['yearMeta'] is Map
        ? Map<String, dynamic>.from(cloud.profile['yearMeta'] as Map)
        : <String, dynamic>{};
    final boardBg = (yearMeta['boardBg'] ?? 'craft').toString();
    final boardRatio = (yearMeta['boardRatio'] ?? 'phone').toString();
    final yearWord = (yearMeta['word'] ?? 'RADIANT').toString();
    final yearMantra = (yearMeta['mantra'] ?? '').toString();

    final pins = List<Map<String, dynamic>>.from(cloud.visionPins)
      ..sort((a, b) => clampInt(a['z'], 1, 500, 5).compareTo(clampInt(b['z'], 1, 500, 5)));
    final selectedPin = _selectedPinId == null
        ? null
        : pins.cast<Map<String, dynamic>?>().firstWhere((p) => p?['id'] == _selectedPinId, orElse: () => null);

    return ListView(
      physics: _draggingPinId != null ? const NeverScrollableScrollPhysics() : null,
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 118),
      children: [
        // Top Mintday Header Row
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Vision Board', style: palette.serif(size: 29)),
                  const SizedBox(height: 2),
                  Text(
                    isHi
                        ? '${pins.length} pins · Drag karo, wallpaper banao ✨'
                        : '${pins.length} pins · Drag, layer & design your 2027 wallpaper',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: palette.inkMuted),
                  ),
                ],
              ),
            ),
            Tooltip(
              message: 'Fullscreen Wallpaper Mode',
              child: GestureDetector(
                onTap: () => _openFullscreenStudio(context, cloud),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: palette.cardSoft, shape: BoxShape.circle),
                  child: Icon(Icons.fullscreen_rounded, size: 21, color: palette.ink),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: palette.btnDark,
                foregroundColor: palette.btnDarkText,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
              onPressed: () => _showAddHubSheet(context, cloud),
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('Add', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Mintday Segmented Tab Control (Canvas | Gallery | Blueprint)
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: palette.cardSoft, borderRadius: BorderRadius.circular(999)),
          child: Row(
            children: [
              _segTab(palette, 'canvas', 'Chart Paper'),
              _segTab(palette, 'grid', 'Gallery'),
              _segTab(palette, 'blueprint', '2027 Blueprint'),
            ],
          ),
        ),
        const SizedBox(height: 14),

        if (_tab == 'canvas') ...[
          // Paper Texture + Ratio + Magic Collage Strip
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Magic Auto-Collage Button
                GestureDetector(
                  onTap: () => _applyMagicCollage(cloud, pins),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: palette.mintCard,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_fix_high_rounded, size: 14, color: palette.mintInk),
                        const SizedBox(width: 5),
                        Text(
                          'Magic Layout',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: palette.mintInk),
                        ),
                      ],
                    ),
                  ),
                ),
                // Ratio Toggle Pill
                GestureDetector(
                  onTap: () {
                    final next = boardRatio == 'phone'
                        ? 'free'
                        : boardRatio == 'free'
                            ? 'wide'
                            : 'phone';
                    cloud.updateProfile((p) {
                      final ym = Map<String, dynamic>.from(p['yearMeta'] as Map? ?? {});
                      ym['boardRatio'] = next;
                      p['yearMeta'] = ym;
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                    decoration: BoxDecoration(
                      color: palette.card,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: palette.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.aspect_ratio_rounded, size: 14, color: palette.inkMuted),
                        const SizedBox(width: 5),
                        Text(
                          boardRatio == 'phone'
                              ? '9:16 Wall'
                              : boardRatio == 'free'
                                  ? '4:5 Board'
                                  : '1:1 Square',
                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.ink),
                        ),
                      ],
                    ),
                  ),
                ),
                // Paper Textures
                for (final bg in _kBoardTextures)
                  GestureDetector(
                    onTap: () {
                      cloud.updateProfile((p) {
                        final ym = Map<String, dynamic>.from(p['yearMeta'] as Map? ?? {});
                        ym['boardBg'] = bg.$1;
                        p['yearMeta'] = ym;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      margin: const EdgeInsets.only(right: 7),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: boardBg == bg.$1 ? palette.btnDark : palette.card,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: boardBg == bg.$1 ? Colors.transparent : palette.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: bg.$3,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.black26, width: 0.8),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            bg.$2,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: boardBg == bg.$1 ? palette.btnDarkText : palette.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // INTERACTIVE TEXTURED CHART-PAPER / WALLPAPER CANVAS
          LayoutBuilder(
            builder: (ctx, constraints) {
              final canvasW = constraints.maxWidth;
              final aspectFactor = boardRatio == 'phone'
                  ? 1.56
                  : boardRatio == 'free'
                      ? 1.25
                      : 1.0;
              final canvasH = (canvasW * aspectFactor).clamp(360.0, 680.0);
              return _buildInteractiveBoard(
                context: context,
                cloud: cloud,
                palette: palette,
                pins: pins,
                boardBg: boardBg,
                yearWord: yearWord,
                yearMantra: yearMantra,
                canvasW: canvasW,
                canvasH: canvasH,
                showFullscreenButton: true,
              );
            },
          ),
          const SizedBox(height: 12),

          // Quick Add Pill Bar right under Canvas
          Row(
            children: [
              Expanded(
                child: _quickActionPill(
                  palette: palette,
                  icon: Icons.photo_library_outlined,
                  label: '+ Photo',
                  bg: palette.peachCard,
                  fg: palette.peachInk,
                  onTap: () => _showPhotoPickerSheet(context, cloud),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _quickActionPill(
                  palette: palette,
                  icon: Icons.sticky_note_2_outlined,
                  label: '+ Note',
                  bg: palette.skyCard,
                  fg: palette.ink,
                  onTap: () => _openPinEditorModal(context, cloud, defaultKind: 'quote'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _quickActionPill(
                  palette: palette,
                  icon: Icons.auto_awesome_outlined,
                  label: '+ Sticker',
                  bg: palette.mintCard,
                  fg: palette.mintInk,
                  onTap: () => _addStickerModal(context, cloud),
                ),
              ),
            ],
          ),

          // SELECTED PIN STUDIO INSPECTOR
          if (selectedPin != null) ...[
            const SizedBox(height: 12),
            _buildSelectedPinInspector(context, cloud, palette, selectedPin, pins),
          ] else ...[
            const SizedBox(height: 10),
            Center(
              child: Text(
                isHi
                    ? 'Tip: Kisi bhi photo ko drag karo · Tap karke frame/size badlo · Double-tap se edit karo'
                    : 'Tip: Drag any pin · Tap for frames, tape & size · Double-tap to edit',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: palette.inkMuted),
              ),
            ),
          ],
        ] else if (_tab == 'grid') ...[
          _buildMasonryGallery(context, cloud, palette, pins),
        ] else ...[
          _buildBlueprintTab(context, cloud, palette, yearMeta),
        ],
      ],
    );
  }

  Widget _buildInteractiveBoard({
    required BuildContext context,
    required GlowlyCloudService cloud,
    required GlowlyPalette palette,
    required List<Map<String, dynamic>> pins,
    required String boardBg,
    required String yearWord,
    required String yearMantra,
    required double canvasW,
    required double canvasH,
    required bool showFullscreenButton,
    bool cleanWallpaperMode = false,
  }) {
    final isDarkBg = boardBg == 'midnight';
    return GestureDetector(
      onTap: () {
        if (_selectedPinId != null) setState(() => _selectedPinId = null);
      },
      child: Container(
        width: canvasW,
        height: canvasH,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(cleanWallpaperMode ? 0 : 28),
          boxShadow: cleanWallpaperMode
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.10),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(cleanWallpaperMode ? 0 : 28),
          child: Stack(
            children: [
              // 1. Custom Painted Tactile Paper/Cork/Dot/Grid/Midnight Texture
              Positioned.fill(
                child: CustomPaint(
                  painter: _BoardTexturePainter(boardBg: boardBg),
                ),
              ),

              // 2. Subtle Editorial Wallpaper Stamp ("2027 · RADIANT")
              Positioned(
                left: 16,
                right: 16,
                top: cleanWallpaperMode ? 52 : 14,
                child: IgnorePointer(
                  child: Column(
                    children: [
                      Text(
                        '2027 · ${yearWord.toUpperCase()}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3.4,
                          color: isDarkBg
                              ? Colors.white.withValues(alpha: 0.48)
                              : const Color(0xFF2B221B).withValues(alpha: 0.36),
                        ),
                      ),
                      if (yearMantra.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          yearMantra,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            fontStyle: FontStyle.italic,
                            color: isDarkBg
                                ? Colors.white.withValues(alpha: 0.34)
                                : const Color(0xFF2B221B).withValues(alpha: 0.28),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // 3. Empty state prompt
              if (pins.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 36,
                          color: isDarkBg ? Colors.white54 : Colors.black38,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Tap + Photo, + Note, or + Sticker\nto craft your 2027 wallpaper ✨',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: isDarkBg ? Colors.white70 : Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // 4. Draggable, Layered Pins
              ...pins.map((pin) {
                final id = pin['id'].toString();
                final pos = _dragOverrides[id] ??
                    Offset(
                      clampNum(pin['x'], 0, 92, 10),
                      clampNum(pin['y'], 0, 92, 10),
                    );
                final wPct = _sizeOverrides[id] ?? clampNum(pin['w'], 18, 78, 42);
                final rotDeg = _rotOverrides[id] ?? clampNum(pin['rot'], -45, 45, 0);
                final left = (pos.dx / 100.0) * canvasW;
                final top = (pos.dy / 100.0) * canvasH;
                final pinW = (wPct / 100.0) * canvasW;
                final selected = !cleanWallpaperMode && _selectedPinId == id;
                final isDragging = _draggingPinId == id;

                return Positioned(
                  left: left,
                  top: top,
                  width: pinW,
                  child: GestureDetector(
                    onTap: cleanWallpaperMode
                        ? null
                        : () => setState(() => _selectedPinId = (_selectedPinId == id ? null : id)),
                    onDoubleTap: cleanWallpaperMode
                        ? null
                        : () => _openPinEditorModal(context, cloud, existing: pin),
                    onPanStart: cleanWallpaperMode
                        ? null
                        : (_) {
                            setState(() {
                              _draggingPinId = id;
                              _selectedPinId = id;
                              _dragOverrides[id] = pos;
                            });
                          },
                    onPanUpdate: cleanWallpaperMode
                        ? null
                        : (details) {
                            final cur = _dragOverrides[id] ?? pos;
                            final maxX = (100.0 - (wPct * 0.45)).clamp(15.0, 92.0);
                            final nx = (cur.dx + (details.delta.dx / canvasW) * 100).clamp(0.0, maxX);
                            final ny = (cur.dy + (details.delta.dy / canvasH) * 100).clamp(0.0, 90.0);
                            setState(() => _dragOverrides[id] = Offset(nx, ny));
                          },
                    onPanEnd: cleanWallpaperMode
                        ? null
                        : (_) async {
                            final finalPos = _dragOverrides.remove(id);
                            setState(() => _draggingPinId = null);
                            if (finalPos == null) return;
                            final maxZ = pins.fold<int>(2, (m, x) => math.max(m, clampInt(x['z'], 1, 500, 2)));
                            await cloud.saveItem('visionPins', {
                              ...pin,
                              'x': double.parse(finalPos.dx.toStringAsFixed(1)),
                              'y': double.parse(finalPos.dy.toStringAsFixed(1)),
                              'z': math.min(490, maxZ + 1),
                            });
                          },
                    onPanCancel: cleanWallpaperMode
                        ? null
                        : () {
                            setState(() {
                              _dragOverrides.remove(id);
                              _draggingPinId = null;
                            });
                          },
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 140),
                      scale: isDragging ? 1.05 : 1.0,
                      child: Transform.rotate(
                        angle: rotDeg * math.pi / 180,
                        child: _ScrapbookPinWidget(
                          pin: pin,
                          selected: selected,
                          isDragging: isDragging,
                          palette: palette,
                        ),
                      ),
                    ),
                  ),
                );
              }),

              // 5. Floating Fullscreen Wallpaper Corner Pill
              if (showFullscreenButton && !cleanWallpaperMode)
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: GestureDetector(
                    onTap: () => _openFullscreenStudio(context, cloud),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xCC0E251B),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.wallpaper_rounded, size: 14, color: Colors.white),
                          SizedBox(width: 5),
                          Text(
                            'Wallpaper View',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedPinInspector(
    BuildContext context,
    GlowlyCloudService cloud,
    GlowlyPalette palette,
    Map<String, dynamic> pin,
    List<Map<String, dynamic>> allPins,
  ) {
    final id = pin['id'].toString();
    final kind = (pin['kind'] ?? 'photo').toString();
    final frame = (pin['frame'] ?? 'polaroid').toString();
    final curW = _sizeOverrides[id] ?? clampNum(pin['w'], 18, 78, 42);
    final curRot = _rotOverrides[id] ?? clampNum(pin['rot'], -30, 30, 0);

    return GlowlyCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(color: palette.mintCard, borderRadius: BorderRadius.circular(999)),
                child: Text(
                  kind.toUpperCase(),
                  style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: palette.mintInk),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  (pin['title'] ?? 'Pin').toString(),
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                tooltip: 'Edit Pin',
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.edit_outlined, size: 18, color: palette.ink),
                onPressed: () => _openPinEditorModal(context, cloud, existing: pin),
              ),
              IconButton(
                tooltip: 'Bring to Front',
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.flip_to_front_rounded, size: 18, color: palette.inkMuted),
                onPressed: () {
                  final maxZ = allPins.fold<int>(2, (m, x) => math.max(m, clampInt(x['z'], 1, 500, 2)));
                  cloud.saveItem('visionPins', {...pin, 'z': math.min(495, maxZ + 2)});
                },
              ),
              IconButton(
                tooltip: 'Send to Back',
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.flip_to_back_rounded, size: 18, color: palette.inkMuted),
                onPressed: () {
                  final minZ = allPins.fold<int>(10, (m, x) => math.min(m, clampInt(x['z'], 1, 500, 10)));
                  cloud.saveItem('visionPins', {...pin, 'z': math.max(1, minZ - 1)});
                },
              ),
              IconButton(
                tooltip: 'Delete Pin',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFFDC2626)),
                onPressed: () {
                  setState(() => _selectedPinId = null);
                  cloud.deleteItem('visionPins', id, toastMsg: 'Pin removed');
                },
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Frame Style Selector (for photos & quotes)
          if (kind == 'photo') ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final f in const [
                    ('polaroid', 'Polaroid'),
                    ('tape', 'Washi Tape'),
                    ('pin', 'Pushpin'),
                    ('clean', 'Wallpaper Tile'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: GestureDetector(
                        onTap: () => cloud.saveItem('visionPins', {...pin, 'frame': f.$1}),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                          decoration: BoxDecoration(
                            color: frame == f.$1 ? palette.btnDark : palette.cardSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            f.$2,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: frame == f.$1 ? palette.btnDarkText : palette.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  // Portrait / Square toggle
                  GestureDetector(
                    onTap: () => cloud.saveItem('visionPins', {...pin, 'tall': pin['tall'] != true}),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                      decoration: BoxDecoration(
                        color: pin['tall'] == true ? palette.skyCard : palette.cardSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        pin['tall'] == true ? 'Portrait ↕' : 'Square □',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.ink),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (frame == 'tape') ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('Tape:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.inkMuted)),
                  const SizedBox(width: 8),
                  ..._kTapeColors.map((tc) {
                    final sel = (pin['tape'] ?? '#C8F29A').toString().toUpperCase() == tc.$1.toUpperCase();
                    return GestureDetector(
                      onTap: () => cloud.saveItem('visionPins', {...pin, 'tape': tc.$1}),
                      child: Container(
                        width: 22,
                        height: 22,
                        margin: const EdgeInsets.only(right: 7),
                        decoration: BoxDecoration(
                          color: parseHexColor(tc.$1),
                          shape: BoxShape.circle,
                          border: Border.all(color: sel ? palette.ink : palette.border, width: sel ? 2.2 : 1),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ],
          ] else if (kind == 'quote') ...[
            Row(
              children: [
                Text('Note color:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.inkMuted)),
                const SizedBox(width: 8),
                ..._kNoteThemes.map((nt) {
                  final sel = (pin['bg'] ?? 'cream') == nt.$1;
                  return GestureDetector(
                    onTap: () => cloud.saveItem('visionPins', {...pin, 'bg': nt.$1}),
                    child: Container(
                      width: 24,
                      height: 24,
                      margin: const EdgeInsets.only(right: 7),
                      decoration: BoxDecoration(
                        color: nt.$3,
                        shape: BoxShape.circle,
                        border: Border.all(color: sel ? palette.ink : palette.border, width: sel ? 2.2 : 1),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ],

          const SizedBox(height: 10),
          // 60fps Size & Tilt Sliders (only saves to DB on release!)
          Row(
            children: [
              SizedBox(
                width: 36,
                child: Text('Size', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.inkMuted)),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                    activeTrackColor: palette.accent,
                    thumbColor: palette.btnDark,
                  ),
                  child: Slider(
                    min: 20,
                    max: 76,
                    value: curW.clamp(20.0, 76.0),
                    onChanged: (v) => setState(() => _sizeOverrides[id] = v),
                    onChangeEnd: (v) {
                      _sizeOverrides.remove(id);
                      cloud.saveItem('visionPins', {...pin, 'w': v.round()});
                    },
                  ),
                ),
              ),
              SizedBox(
                width: 30,
                child: Text('Tilt', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.inkMuted)),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                    activeTrackColor: palette.skyAccent,
                    thumbColor: palette.btnDark,
                  ),
                  child: Slider(
                    min: -25,
                    max: 25,
                    value: curRot.clamp(-25.0, 25.0),
                    onChanged: (v) => setState(() => _rotOverrides[id] = v),
                    onChangeEnd: (v) {
                      _rotOverrides.remove(id);
                      cloud.saveItem('visionPins', {...pin, 'rot': v.round()});
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// True 2-column Pinterest-style Masonry Gallery with category filters
  Widget _buildMasonryGallery(
    BuildContext context,
    GlowlyCloudService cloud,
    GlowlyPalette palette,
    List<Map<String, dynamic>> pins,
  ) {
    final cats = <String>{'All', 'Starred ★'};
    for (final p in pins) {
      final c = (p['category'] ?? '').toString().trim();
      if (c.isNotEmpty) cats.add(c);
    }
    final filtered = pins.where((p) {
      if (_galleryFilter == 'All') return true;
      if (_galleryFilter == 'Starred ★') return p['starred'] == true;
      return (p['category'] ?? '') == _galleryFilter;
    }).toList();

    final leftCol = <Map<String, dynamic>>[];
    final rightCol = <Map<String, dynamic>>[];
    for (int i = 0; i < filtered.length; i++) {
      (i.isEven ? leftCol : rightCol).add(filtered[i]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: cats.map((cat) {
              final active = _galleryFilter == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 7),
                child: GestureDetector(
                  onTap: () => setState(() => _galleryFilter = cat),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                    decoration: BoxDecoration(
                      color: active ? palette.btnDark : palette.card,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: active ? Colors.transparent : palette.border),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: active ? palette.btnDarkText : palette.inkMuted,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),
        if (filtered.isEmpty)
          GlowlyCard(
            child: Center(
              child: Text('No pins in this category yet ✨', style: TextStyle(color: palette.inkMuted)),
            ),
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: leftCol.map((pin) => _galleryTile(context, cloud, palette, pin)).toList(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: rightCol.map((pin) => _galleryTile(context, cloud, palette, pin)).toList(),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _galleryTile(
    BuildContext context,
    GlowlyCloudService cloud,
    GlowlyPalette palette,
    Map<String, dynamic> pin,
  ) {
    final kind = (pin['kind'] ?? 'photo').toString();
    final starred = pin['starred'] == true;
    final noteTheme = _noteThemeFor((pin['bg'] ?? 'cream').toString());

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlowlyCard(
        padding: EdgeInsets.zero,
        radius: 24,
        onTap: () => _openPinEditorModal(context, cloud, existing: pin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (kind == 'photo')
              Stack(
                children: [
                  AspectRatio(
                    aspectRatio: pin['tall'] == true ? 0.78 : 1.05,
                    child: GlowlyArtImage(
                      art: pin['art']?.toString(),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(23)),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: GestureDetector(
                      onTap: () => cloud.saveItem('visionPins', {...pin, 'starred': !starred}),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.88),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          starred ? Icons.star_rounded : Icons.star_outline_rounded,
                          size: 17,
                          color: starred ? const Color(0xFFE59A1A) : const Color(0xFF4B5563),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            else if (kind == 'quote')
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: noteTheme.$3,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(23)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (pin['title'] ?? '').toString().toUpperCase(),
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1, color: noteTheme.$4.withValues(alpha: 0.62)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      (pin['caption']?.toString().isNotEmpty == true ? pin['caption'] : pin['title']).toString(),
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, height: 1.35, color: noteTheme.$4),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 22),
                decoration: BoxDecoration(
                  color: palette.mintCard,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(23)),
                ),
                alignment: Alignment.center,
                child: Text(
                  (pin['title'] ?? '✨ 2027').toString(),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w900, color: palette.mintInk),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (pin['title'] ?? '').toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          (pin['category'] ?? 'Dream Life').toString(),
                          style: TextStyle(fontSize: 11, color: palette.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => cloud.deleteItem('visionPins', pin['id'].toString(), toastMsg: 'Pin removed'),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(Icons.delete_outline_rounded, size: 17, color: palette.inkMuted),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Mintday-styled Editable 2027 Blueprint Tab
  Widget _buildBlueprintTab(
    BuildContext context,
    GlowlyCloudService cloud,
    GlowlyPalette palette,
    Map<String, dynamic> yearMeta,
  ) {
    final quarters = (yearMeta['quarters'] as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    final pillars = (yearMeta['pillars'] as List? ?? []).map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    final qColors = [palette.mintCard, palette.skyCard, palette.peachCard, palette.pastelBg('lavender')];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Lime-Mint Word of 2027 Hero Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [palette.mintCard, palette.mintCardDeep]),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('WORD OF 2027', style: palette.eyebrow(color: palette.mintInk.withValues(alpha: 0.65))),
                  GestureDetector(
                    onTap: () => _editYearWord(context, cloud),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(999)),
                      child: Text('Edit ✎', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.mintInk)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                (yearMeta['word'] ?? 'RADIANT').toString(),
                style: palette.amount(size: 36, color: palette.mintInk),
              ),
              const SizedBox(height: 6),
              Text(
                (yearMeta['mantra']?.toString().isNotEmpty == true)
                    ? yearMeta['mantra'].toString()
                    : 'Quiet consistency beats loud motivation.',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: palette.mintInk.withValues(alpha: 0.8), height: 1.4),
              ),
              if ((yearMeta['themeSong'] ?? '').toString().isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(999)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.music_note_rounded, size: 14, color: palette.mintInk),
                      const SizedBox(width: 5),
                      Text(
                        yearMeta['themeSong'].toString(),
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.mintInk),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Core Pillars
        if (pillars.isNotEmpty) ...[
          Text('2027 LIFE PILLARS', style: palette.eyebrow()),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: pillars.map((pil) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                decoration: BoxDecoration(
                  color: palette.card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: palette.border),
                ),
                child: Text('✨ $pil', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
        ],

        // Editable Quarterly Roadmap
        Text('QUARTERLY ROADMAP', style: palette.eyebrow()),
        const SizedBox(height: 10),
        ...quarters.asMap().entries.map((entry) {
          final idx = entry.key;
          final q = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlowlyCard(
              color: qColors[idx % qColors.length],
              onTap: () => _editQuarterSheet(context, cloud, quarters, idx),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${q['q'] ?? 'Q${idx + 1}'} · ${q['title'] ?? ''}',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: palette.ink),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          (q['focus'] ?? '').toString(),
                          style: TextStyle(fontSize: 12.5, color: palette.ink.withValues(alpha: 0.72), height: 1.35),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.edit_outlined, size: 17, color: palette.ink.withValues(alpha: 0.55)),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _segTab(GlowlyPalette palette, String id, String label) {
    final active = _tab == id;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? palette.card : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            boxShadow: active ? [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 2))] : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active ? palette.ink : palette.inkMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _quickActionPill({
    required GlowlyPalette palette,
    required IconData icon,
    required String label,
    required Color bg,
    required Color fg,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: fg)),
          ],
        ),
      ),
    );
  }

  /// 1-Tap Magic Collage: cleanly arranges all pins into an aesthetic overlapping wallpaper layout!
  Future<void> _applyMagicCollage(GlowlyCloudService cloud, List<Map<String, dynamic>> pins) async {
    if (pins.isEmpty) return;
    _collageSeed = (_collageSeed + 1) % 3;

    // 3 curated aesthetic compositions: Scrapbook Collage, Editorial Overlap, Neat Moodboard
    const scrapbookSlots = [
      (4.0, 9.0, 44.0, -4.0),
      (50.0, 11.0, 44.0, 3.0),
      (8.0, 40.0, 43.0, 2.0),
      (48.0, 43.0, 44.0, -3.0),
      (26.0, 71.0, 44.0, -2.0),
      (6.0, 68.0, 38.0, 4.0),
      (56.0, 70.0, 38.0, -4.0),
      (28.0, 26.0, 40.0, 1.0),
    ];
    const editorialSlots = [
      (6.0, 10.0, 52.0, -2.0),
      (52.0, 18.0, 42.0, 3.0),
      (4.0, 46.0, 42.0, -3.0),
      (44.0, 48.0, 50.0, 2.0),
      (14.0, 74.0, 42.0, -1.0),
      (54.0, 74.0, 40.0, 2.0),
    ];
    const neatGridSlots = [
      (5.0, 10.0, 43.0, 0.0),
      (52.0, 10.0, 43.0, 0.0),
      (5.0, 41.0, 43.0, 0.0),
      (52.0, 41.0, 43.0, 0.0),
      (5.0, 71.0, 43.0, 0.0),
      (52.0, 71.0, 43.0, 0.0),
    ];

    final slots = _collageSeed == 0
        ? scrapbookSlots
        : _collageSeed == 1
            ? editorialSlots
            : neatGridSlots;
    final layoutName = _collageSeed == 0
        ? 'Scrapbook Collage ✨'
        : _collageSeed == 1
            ? 'Editorial Overlap ✨'
            : 'Clean Moodboard ✨';

    for (int i = 0; i < pins.length; i++) {
      final slot = slots[i % slots.length];
      final extraOffset = (i ~/ slots.length) * 6.0;
      final pin = pins[i];
      await cloud.saveItem(
        'visionPins',
        {
          ...pin,
          'x': (slot.$1 + extraOffset).clamp(2.0, 70.0),
          'y': (slot.$2 + extraOffset).clamp(8.0, 82.0),
          'w': pin['kind'] == 'sticker' ? 36.0 : slot.$3,
          'rot': slot.$4,
          'z': 10 + i * 2,
        },
        toastMsg: i == pins.length - 1 ? 'Applied $layoutName' : null,
      );
    }
  }

  /// Opens Fullscreen Edge-to-Edge Wallpaper Studio
  Future<void> _openFullscreenStudio(BuildContext context, GlowlyCloudService cloud) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _FullscreenWallpaperStudio(
          cloud: cloud,
          onMagicLayout: _applyMagicCollage,
          onAddPhoto: () => _showPhotoPickerSheet(context, cloud),
          onAddNote: () => _openPinEditorModal(context, cloud, defaultKind: 'quote'),
          onAddSticker: () => _addStickerModal(context, cloud),
        ),
      ),
    );
  }

  /// Unified "+ Add" Sheet
  Future<void> _showAddHubSheet(BuildContext context, GlowlyCloudService cloud) async {
    final palette = cloud.palette;
    await showGlowlySheet(
      context: context,
      palette: palette,
      title: 'Add to Vision Board ✨',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _addHubTile(
            palette: palette,
            bg: palette.peachCard,
            fg: palette.peachInk,
            icon: Icons.photo_library_rounded,
            title: 'Photo from Gallery or Aesthetic Library',
            subtitle: 'Upload your own photos or pick curated 2027 vibes',
            onTap: () {
              Navigator.pop(ctx);
              _showPhotoPickerSheet(context, cloud);
            },
          ),
          const SizedBox(height: 10),
          _addHubTile(
            palette: palette,
            bg: palette.skyCard,
            fg: palette.ink,
            icon: Icons.sticky_note_2_rounded,
            title: 'Sticky Affirmation Note',
            subtitle: 'Write your 2027 intention on pastel paper',
            onTap: () {
              Navigator.pop(ctx);
              _openPinEditorModal(context, cloud, defaultKind: 'quote');
            },
          ),
          const SizedBox(height: 10),
          _addHubTile(
            palette: palette,
            bg: palette.mintCard,
            fg: palette.mintInk,
            icon: Icons.auto_awesome_rounded,
            title: 'Die-Cut Sticker',
            subtitle: 'Add aesthetic 2027 stickers or type your own',
            onTap: () {
              Navigator.pop(ctx);
              _addStickerModal(context, cloud);
            },
          ),
        ],
      ),
    );
  }

  Widget _addHubTile({
    required GlowlyPalette palette,
    required Color bg,
    required Color fg,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(22)),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.72), shape: BoxShape.circle),
              child: Icon(icon, size: 20, color: fg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: fg)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 11.5, color: fg.withValues(alpha: 0.72))),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: fg),
          ],
        ),
      ),
    );
  }

  /// Photo Picker Sheet: Phone Gallery + Camera + 9 Built-in Curated Editorial Photos!
  Future<void> _showPhotoPickerSheet(BuildContext context, GlowlyCloudService cloud) async {
    final palette = cloud.palette;
    await showGlowlySheet(
      context: context,
      palette: palette,
      title: 'Pin a Photo 📸',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.btnDark,
                    foregroundColor: palette.btnDarkText,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _pickDevicePhoto(cloud, ImageSource.gallery);
                  },
                  icon: const Icon(Icons.photo_library_rounded, size: 17),
                  label: const Text('Phone Gallery', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _pickDevicePhoto(cloud, ImageSource.camera);
                  },
                  icon: const Icon(Icons.camera_alt_outlined, size: 17),
                  label: const Text('Camera', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text('CURATED 2027 AESTHETIC LIBRARY', style: palette.eyebrow()),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: kPresetAssetPaths.keys.map((k) {
              return GestureDetector(
                onTap: () async {
                  Navigator.pop(ctx);
                  final id = await cloud.saveItem(
                    'visionPins',
                    {
                      'kind': 'photo',
                      'title': k[0].toUpperCase() + k.substring(1),
                      'caption': '',
                      'category': 'Dream Life',
                      'quarter': '2027',
                      'art': k,
                      'bg': 'blush',
                      'tall': math.Random().nextBool(),
                      'starred': true,
                      'x': 12 + math.Random().nextInt(38),
                      'y': 14 + math.Random().nextInt(44),
                      'w': 43,
                      'rot': (math.Random().nextInt(7) - 3),
                      'z': 30,
                      'frame': 'polaroid',
                      'tape': '#C8F29A',
                    },
                    toastMsg: 'Photo pinned to board ✨',
                  );
                  if (id != null && mounted) setState(() => _selectedPinId = id);
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      GlowlyArtImage(art: k),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          color: Colors.black.withValues(alpha: 0.45),
                          child: Text(
                            k[0].toUpperCase() + k.substring(1),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white),
                          ),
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
  }

  Future<void> _pickDevicePhoto(GlowlyCloudService cloud, ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source, maxWidth: 480, imageQuality: 65);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final b64 = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      if (b64.length > 340000) {
        // Re-pick hint if image somehow still too huge for Firestore doc cap
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo thoda bada hai — chhota/cropped photo try karo.')),
        );
        return;
      }
      final cleanTitle = picked.name.split('.').first.replaceAll(RegExp(r'[_-]+'), ' ').trim();
      final id = await cloud.saveItem(
        'visionPins',
        {
          'kind': 'photo',
          'title': cleanTitle.isEmpty ? 'My Vision' : cleanTitle,
          'caption': '',
          'category': 'Dream Life',
          'quarter': '2027',
          'art': b64,
          'bg': 'blush',
          'tall': false,
          'starred': true,
          'x': 14 + math.Random().nextInt(34),
          'y': 14 + math.Random().nextInt(42),
          'w': 44,
          'rot': math.Random().nextBool() ? -3 : 3,
          'z': 32,
          'frame': 'polaroid',
          'tape': '#C8F29A',
        },
        toastMsg: 'Photo pinned to Vision Board ✨',
      );
      if (id != null && mounted) setState(() => _selectedPinId = id);
    } catch (_) {
      if (mounted) _showPhotoPickerSheet(context, cloud);
    }
  }

  /// Full Add / Edit Pin Modal (works for Photo, Quote/Note, and Sticker!)
  Future<void> _openPinEditorModal(
    BuildContext context,
    GlowlyCloudService cloud, {
    Map<String, dynamic>? existing,
    String defaultKind = 'quote',
  }) async {
    final palette = cloud.palette;
    final kind = (existing?['kind'] ?? defaultKind).toString();
    final tCtrl = TextEditingController(text: existing?['title']?.toString() ?? '');
    final cCtrl = TextEditingController(text: existing?['caption']?.toString() ?? '');
    String cat = (existing?['category'] ?? (kind == 'quote' ? 'Affirmations' : 'Dream Life')).toString();
    String bg = (existing?['bg'] ?? 'cream').toString();
    String frame = (existing?['frame'] ?? (kind == 'quote' ? 'sticky' : 'polaroid')).toString();
    String art = (existing?['art'] ?? '').toString();
    const cats = ['Dream Life', 'Travel', 'Career & Money', 'Home', 'Wellness', 'Affirmations'];

    await showGlowlySheet(
      context: context,
      palette: palette,
      title: existing == null
          ? (kind == 'quote' ? 'Add Sticky Note 📝' : 'Add Pin ✨')
          : 'Edit Vision Pin ✨',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: tCtrl,
              autofocus: existing == null,
              decoration: InputDecoration(
                labelText: kind == 'sticker' ? 'Sticker text' : 'Title',
              ),
            ),
            if (kind != 'sticker') ...[
              const SizedBox(height: 10),
              TextField(
                controller: cCtrl,
                maxLines: kind == 'quote' ? 3 : 2,
                decoration: InputDecoration(
                  labelText: kind == 'quote' ? 'Affirmation / quote' : 'Short caption (optional)',
                ),
              ),
            ],
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: cats.contains(cat) ? cat : 'Dream Life',
              decoration: const InputDecoration(labelText: 'Category'),
              items: cats.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setS(() => cat = v ?? 'Dream Life'),
            ),
            if (kind == 'quote') ...[
              const SizedBox(height: 12),
              Text('Note paper color', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.inkMuted)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _kNoteThemes.map((nt) {
                  final sel = bg == nt.$1;
                  return GestureDetector(
                    onTap: () => setS(() => bg = nt.$1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(
                        color: nt.$3,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: sel ? palette.ink : palette.border, width: sel ? 2 : 1),
                      ),
                      child: Text(nt.$2, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: nt.$4)),
                    ),
                  );
                }).toList(),
              ),
            ],
            if (kind == 'photo') ...[
              const SizedBox(height: 12),
              Text('Swap curated aesthetic photo (optional)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: palette.inkMuted)),
              const SizedBox(height: 8),
              SizedBox(
                height: 62,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: kPresetAssetPaths.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final key = kPresetAssetPaths.keys.elementAt(i);
                    final sel = art == key;
                    return GestureDetector(
                      onTap: () => setS(() => art = key),
                      child: Container(
                        width: 62,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: sel ? palette.accent : Colors.transparent, width: 2.5),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: GlowlyArtImage(art: key),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: palette.btnDark,
                foregroundColor: palette.btnDarkText,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
              onPressed: () async {
                final title = tCtrl.text.trim();
                if (title.isEmpty) return;
                Navigator.pop(ctx);
                final id = await cloud.saveItem(
                  'visionPins',
                  {
                    if (existing != null) ...existing,
                    'kind': kind,
                    'title': title,
                    'caption': cCtrl.text.trim(),
                    'category': cat,
                    'quarter': existing?['quarter'] ?? '2027',
                    'bg': bg,
                    'art': art,
                    'tall': existing?['tall'] == true,
                    'starred': existing?['starred'] == true,
                    'x': existing?['x'] ?? (18 + math.Random().nextInt(32)),
                    'y': existing?['y'] ?? (18 + math.Random().nextInt(38)),
                    'w': existing?['w'] ?? (kind == 'sticker' ? 38 : 44),
                    'rot': existing?['rot'] ?? -2,
                    'z': existing?['z'] ?? 32,
                    'frame': frame,
                    'tape': existing?['tape'] ?? '#C8F29A',
                  },
                  toastMsg: existing == null ? 'Added to Vision Board ✨' : 'Pin updated ✨',
                );
                if (id != null && mounted) setState(() => _selectedPinId = id);
              },
              child: Text(existing == null ? 'Pin to Board' : 'Save Changes', style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addStickerModal(BuildContext context, GlowlyCloudService cloud) async {
    final customCtrl = TextEditingController();
    final palette = cloud.palette;
    await showGlowlySheet(
      context: context,
      palette: palette,
      title: 'Die-Cut Stickers ✨',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: customCtrl,
                  decoration: const InputDecoration(hintText: 'Type custom sticker (e.g. 🚀 2027)'),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: palette.btnDark,
                  foregroundColor: palette.btnDarkText,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () {
                  final txt = customCtrl.text.trim();
                  if (txt.isEmpty) return;
                  Navigator.pop(ctx);
                  _saveSticker(cloud, txt);
                },
                child: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _kStickerPresets.map((s) {
              return GestureDetector(
                onTap: () {
                  Navigator.pop(ctx);
                  _saveSticker(cloud, s);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                  decoration: BoxDecoration(
                    color: palette.cardSoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: palette.border),
                  ),
                  child: Text(s, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Future<void> _saveSticker(GlowlyCloudService cloud, String text) async {
    final id = await cloud.saveItem(
      'visionPins',
      {
        'kind': 'sticker',
        'title': text,
        'caption': '',
        'category': 'Affirmations',
        'quarter': '2027',
        'art': '',
        'bg': 'mint',
        'tall': false,
        'starred': false,
        'x': 20 + math.Random().nextInt(36),
        'y': 22 + math.Random().nextInt(44),
        'w': 38,
        'rot': math.Random().nextBool() ? -4 : 4,
        'z': 40,
        'frame': 'clean',
        'tape': '#C8F29A',
      },
      toastMsg: 'Sticker added ✨',
    );
    if (id != null && mounted) setState(() => _selectedPinId = id);
  }

  Future<void> _editYearWord(BuildContext context, GlowlyCloudService cloud) async {
    final ym = Map<String, dynamic>.from(cloud.profile['yearMeta'] as Map? ?? {});
    final wCtrl = TextEditingController(text: (ym['word'] ?? 'RADIANT').toString());
    final mCtrl = TextEditingController(text: (ym['mantra'] ?? '').toString());
    final sCtrl = TextEditingController(text: (ym['themeSong'] ?? '').toString());
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: '2027 Word & Mantra ✨',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: wCtrl, decoration: const InputDecoration(labelText: 'Word of 2027')),
          const SizedBox(height: 10),
          TextField(controller: mCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Personal mantra')),
          const SizedBox(height: 10),
          TextField(controller: sCtrl, decoration: const InputDecoration(labelText: 'Theme song (optional)')),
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
                final cur = Map<String, dynamic>.from(p['yearMeta'] as Map? ?? {});
                cur['word'] = wCtrl.text.trim().isEmpty ? 'RADIANT' : wCtrl.text.trim().toUpperCase();
                cur['mantra'] = mCtrl.text.trim();
                cur['themeSong'] = sCtrl.text.trim();
                p['yearMeta'] = cur;
              }, toastMsg: '2027 blueprint saved ✨');
            },
            child: const Text('Save Blueprint'),
          ),
        ],
      ),
    );
  }

  Future<void> _editQuarterSheet(
    BuildContext context,
    GlowlyCloudService cloud,
    List<Map<String, dynamic>> quarters,
    int index,
  ) async {
    final q = quarters[index];
    final tCtrl = TextEditingController(text: (q['title'] ?? '').toString());
    final fCtrl = TextEditingController(text: (q['focus'] ?? '').toString());
    await showGlowlySheet(
      context: context,
      palette: cloud.palette,
      title: 'Edit ${q['q'] ?? 'Q${index + 1}'} Roadmap',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(controller: tCtrl, decoration: const InputDecoration(labelText: 'Quarter theme')),
          const SizedBox(height: 10),
          TextField(controller: fCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Main focus & milestones')),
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
                final cur = Map<String, dynamic>.from(p['yearMeta'] as Map? ?? {});
                final list = List<Map<String, dynamic>>.from(
                  (cur['quarters'] as List? ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)),
                );
                if (index < list.length) {
                  list[index] = {...list[index], 'title': tCtrl.text.trim(), 'focus': fCtrl.text.trim()};
                  cur['quarters'] = list;
                  p['yearMeta'] = cur;
                }
              }, toastMsg: 'Quarter updated ✨');
            },
            child: const Text('Save Quarter'),
          ),
        ],
      ),
    );
  }
}

(String, String, Color, Color) _noteThemeFor(String key) {
  return _kNoteThemes.firstWhere((e) => e.$1 == key, orElse: () => _kNoteThemes.first);
}

/// Aesthetic Tactile Scrapbook Pin Widget (Polaroid, Washi Tape, 3D Pushpin, Sticky Note, Die-Cut Sticker)
class _ScrapbookPinWidget extends StatelessWidget {
  final Map<String, dynamic> pin;
  final bool selected;
  final bool isDragging;
  final GlowlyPalette palette;

  const _ScrapbookPinWidget({
    required this.pin,
    required this.selected,
    required this.isDragging,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final kind = (pin['kind'] ?? 'photo').toString();
    final frame = (pin['frame'] ?? 'polaroid').toString();
    final shadowBlur = isDragging ? 22.0 : 12.0;
    final shadowY = isDragging ? 11.0 : 5.0;

    Widget content;
    if (kind == 'sticker') {
      content = Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.22), blurRadius: shadowBlur, offset: Offset(0, shadowY)),
          ],
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFD8F6BE),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            (pin['title'] ?? '✨ 2027').toString(),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, letterSpacing: 0.3, color: Color(0xFF10281B)),
          ),
        ),
      );
    } else if (kind == 'quote') {
      final nt = _noteThemeFor((pin['bg'] ?? 'cream').toString());
      content = Container(
        padding: const EdgeInsets.fromLTRB(13, 14, 13, 14),
        decoration: BoxDecoration(
          color: nt.$3,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.20), blurRadius: shadowBlur, offset: Offset(0, shadowY)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              (pin['title'] ?? '').toString().toUpperCase(),
              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, letterSpacing: 0.9, color: nt.$4.withValues(alpha: 0.62)),
            ),
            const SizedBox(height: 5),
            Text(
              (pin['caption']?.toString().isNotEmpty == true ? pin['caption'] : pin['title']).toString(),
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                fontStyle: FontStyle.italic,
                height: 1.32,
                color: nt.$4,
              ),
            ),
          ],
        ),
      );
    } else {
      final isPolaroid = frame == 'polaroid';
      final isClean = frame == 'clean';
      content = Container(
        padding: isPolaroid
            ? const EdgeInsets.fromLTRB(7, 7, 7, 16)
            : isClean
                ? EdgeInsets.zero
                : const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: isClean ? Colors.transparent : const Color(0xFFFCFBF8),
          borderRadius: BorderRadius.circular(isClean ? 16 : 6),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.24), blurRadius: shadowBlur, offset: Offset(0, shadowY)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: pin['tall'] == true ? 0.78 : 1.05,
              child: GlowlyArtImage(
                art: pin['art']?.toString(),
                borderRadius: BorderRadius.circular(isClean ? 16 : 3),
              ),
            ),
            if (isPolaroid) ...[
              const SizedBox(height: 7),
              Text(
                (pin['title'] ?? '').toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                  color: Color(0xFF222A25),
                ),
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
                  borderRadius: BorderRadius.circular(frame == 'clean' ? 18 : 10),
                  border: Border.all(color: palette.accent, width: 2.5),
                )
              : null,
          child: content,
        ),
        // Translucent Washi Tape Strip (for 'tape' photos & 'quote' sticky notes)
        if ((frame == 'tape' && kind == 'photo') || kind == 'quote')
          Positioned(
            top: -9,
            left: 0,
            right: 0,
            child: Center(
              child: Transform.rotate(
                angle: -0.05,
                child: Container(
                  width: 52,
                  height: 16,
                  decoration: BoxDecoration(
                    color: parseHexColor((pin['tape'] ?? '#C8F29A').toString()).withValues(alpha: 0.82),
                    borderRadius: BorderRadius.circular(3),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 3, offset: const Offset(0, 1))],
                  ),
                ),
              ),
            ),
          ),
        // 3D Glossy Pushpin
        if (frame == 'pin' && kind == 'photo')
          Positioned(
            top: -9,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    center: Alignment(-0.3, -0.3),
                    colors: [Color(0xFFFF9B85), Color(0xFFD94A38)],
                  ),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 5, offset: const Offset(1, 3)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Custom Painter for Authentic Tactile Chart Paper, Dot Grid, Cork Board, Notebook Grid & Starry Midnight
class _BoardTexturePainter extends CustomPainter {
  final String boardBg;
  const _BoardTexturePainter({required this.boardBg});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    if (boardBg == 'blush') {
      // Crisp Mint-Cream Studio Paper with subtle dot grid
      canvas.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF6FBF2), Color(0xFFEEF6F4)],
          ).createShader(rect),
      );
      final dotPaint = Paint()..color = const Color(0xFF2C8A5B).withValues(alpha: 0.16);
      for (double y = 18; y < size.height; y += 22) {
        for (double x = 18; x < size.width; x += 22) {
          canvas.drawCircle(Offset(x, y), 1.3, dotPaint);
        }
      }
      return;
    }

    if (boardBg == 'grid') {
      canvas.drawRect(rect, Paint()..color = const Color(0xFFFAF9F4));
      final linePaint = Paint()
        ..color = const Color(0xFF1F3B2D).withValues(alpha: 0.08)
        ..strokeWidth = 1;
      for (double x = 22; x < size.width; x += 22) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
      }
      for (double y = 22; y < size.height; y += 22) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
      }
      return;
    }

    if (boardBg == 'cork') {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFDAB68C), Color(0xFFC5996B)],
          ).createShader(rect),
      );
      final rng = math.Random(42);
      final darkSpeck = Paint()..color = const Color(0xFF7B5028).withValues(alpha: 0.16);
      final lightSpeck = Paint()..color = const Color(0xFFFFEBD2).withValues(alpha: 0.18);
      for (int i = 0; i < 240; i++) {
        final ox = rng.nextDouble() * size.width;
        final oy = rng.nextDouble() * size.height;
        final r = 0.8 + rng.nextDouble() * 1.8;
        canvas.drawCircle(Offset(ox, oy), r, i.isEven ? darkSpeck : lightSpeck);
      }
      // Wooden frame inner border
      canvas.drawRect(
        rect.deflate(4),
        Paint()
          ..color = const Color(0xFF6B4423).withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8,
      );
      return;
    }

    if (boardBg == 'midnight') {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0E1814), Color(0xFF162520)],
          ).createShader(rect),
      );
      final rng = math.Random(99);
      for (int i = 0; i < 75; i++) {
        final ox = rng.nextDouble() * size.width;
        final oy = rng.nextDouble() * size.height;
        final r = 0.6 + rng.nextDouble() * 1.3;
        canvas.drawCircle(
          Offset(ox, oy),
          r,
          Paint()..color = Colors.white.withValues(alpha: 0.12 + rng.nextDouble() * 0.28),
        );
      }
      return;
    }

    // Default: Warm Artisanal Craft Paper with organic fibers
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF6EFE2), Color(0xFFEADBC5)],
        ).createShader(rect),
    );
    final rng = math.Random(7);
    final fiberPaint = Paint()..color = const Color(0xFF9C7B56).withValues(alpha: 0.12);
    for (int i = 0; i < 160; i++) {
      final ox = rng.nextDouble() * size.width;
      final oy = rng.nextDouble() * size.height;
      canvas.drawCircle(Offset(ox, oy), 0.7 + rng.nextDouble() * 1.1, fiberPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BoardTexturePainter oldDelegate) => oldDelegate.boardBg != boardBg;
}

/// Edge-to-Edge Fullscreen Wallpaper Preview & Drag Studio!
class _FullscreenWallpaperStudio extends StatefulWidget {
  final GlowlyCloudService cloud;
  final Future<void> Function(GlowlyCloudService, List<Map<String, dynamic>>) onMagicLayout;
  final VoidCallback onAddPhoto;
  final VoidCallback onAddNote;
  final VoidCallback onAddSticker;

  const _FullscreenWallpaperStudio({
    required this.cloud,
    required this.onMagicLayout,
    required this.onAddPhoto,
    required this.onAddNote,
    required this.onAddSticker,
  });

  @override
  State<_FullscreenWallpaperStudio> createState() => _FullscreenWallpaperStudioState();
}

class _FullscreenWallpaperStudioState extends State<_FullscreenWallpaperStudio> {
  bool _cleanWallpaper = false;
  String? _draggingId;
  final Map<String, Offset> _dragOverrides = {};

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.cloud,
      builder: (context, _) {
        final cloud = widget.cloud;
        final palette = cloud.palette;
        final ym = cloud.profile['yearMeta'] is Map ? Map<String, dynamic>.from(cloud.profile['yearMeta'] as Map) : <String, dynamic>{};
        final boardBg = (ym['boardBg'] ?? 'craft').toString();
        final yearWord = (ym['word'] ?? 'RADIANT').toString();
        final yearMantra = (ym['mantra'] ?? '').toString();
        final pins = List<Map<String, dynamic>>.from(cloud.visionPins)
          ..sort((a, b) => clampInt(a['z'], 1, 500, 5).compareTo(clampInt(b['z'], 1, 500, 5)));

        return Scaffold(
          backgroundColor: Colors.black,
          body: LayoutBuilder(
            builder: (ctx, c) {
              final w = c.maxWidth;
              final h = c.maxHeight;
              final isDark = boardBg == 'midnight';
              return GestureDetector(
                onTap: _cleanWallpaper ? () => setState(() => _cleanWallpaper = false) : null,
                child: Stack(
                  children: [
                    Positioned.fill(child: CustomPaint(painter: _BoardTexturePainter(boardBg: boardBg))),
                    Positioned(
                      left: 20,
                      right: 20,
                      top: MediaQuery.of(context).padding.top + 16,
                      child: IgnorePointer(
                        child: Column(
                          children: [
                            Text(
                              '2027 · ${yearWord.toUpperCase()}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 4,
                                color: isDark ? Colors.white.withValues(alpha: 0.52) : const Color(0xFF2B221B).withValues(alpha: 0.42),
                              ),
                            ),
                            if (yearMantra.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                yearMantra,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                  color: isDark ? Colors.white.withValues(alpha: 0.36) : const Color(0xFF2B221B).withValues(alpha: 0.32),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    ...pins.map((pin) {
                      final id = pin['id'].toString();
                      final pos = _dragOverrides[id] ?? Offset(clampNum(pin['x'], 0, 92, 10), clampNum(pin['y'], 0, 92, 10));
                      final wPct = clampNum(pin['w'], 18, 78, 42);
                      final rotDeg = clampNum(pin['rot'], -45, 45, 0);
                      final isDrag = _draggingId == id;

                      return Positioned(
                        left: (pos.dx / 100.0) * w,
                        top: (pos.dy / 100.0) * h,
                        width: (wPct / 100.0) * w,
                        child: GestureDetector(
                          onPanStart: _cleanWallpaper
                              ? null
                              : (_) => setState(() {
                                    _draggingId = id;
                                    _dragOverrides[id] = pos;
                                  }),
                          onPanUpdate: _cleanWallpaper
                              ? null
                              : (d) {
                                  final cur = _dragOverrides[id] ?? pos;
                                  final nx = (cur.dx + (d.delta.dx / w) * 100).clamp(0.0, 90.0);
                                  final ny = (cur.dy + (d.delta.dy / h) * 100).clamp(0.0, 90.0);
                                  setState(() => _dragOverrides[id] = Offset(nx, ny));
                                },
                          onPanEnd: _cleanWallpaper
                              ? null
                              : (_) async {
                                  final fp = _dragOverrides.remove(id);
                                  setState(() => _draggingId = null);
                                  if (fp == null) return;
                                  final maxZ = pins.fold<int>(2, (m, x) => math.max(m, clampInt(x['z'], 1, 500, 2)));
                                  await cloud.saveItem('visionPins', {
                                    ...pin,
                                    'x': double.parse(fp.dx.toStringAsFixed(1)),
                                    'y': double.parse(fp.dy.toStringAsFixed(1)),
                                    'z': math.min(490, maxZ + 1),
                                  });
                                },
                          child: AnimatedScale(
                            duration: const Duration(milliseconds: 140),
                            scale: isDrag ? 1.05 : 1.0,
                            child: Transform.rotate(
                              angle: rotDeg * math.pi / 180,
                              child: _ScrapbookPinWidget(
                                pin: pin,
                                selected: false,
                                isDragging: isDrag,
                                palette: palette,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),

                    // Floating Controls (hidden completely in Clean Wallpaper Mode for clean phone screenshots!)
                    if (!_cleanWallpaper) ...[
                      Positioned(
                        top: MediaQuery.of(context).padding.top + 10,
                        left: 14,
                        right: 14,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: const BoxDecoration(color: Color(0xCC0E251B), shape: BoxShape.circle),
                                child: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => setState(() => _cleanWallpaper = true),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                                decoration: BoxDecoration(color: const Color(0xCC0E251B), borderRadius: BorderRadius.circular(999)),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.visibility_off_outlined, size: 15, color: Colors.white),
                                    SizedBox(width: 6),
                                    Text('Clean Wallpaper', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: MediaQuery.of(context).padding.bottom + 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xE60E251B),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _fsBtn(Icons.auto_fix_high_rounded, 'Magic', () => widget.onMagicLayout(cloud, pins)),
                              _fsBtn(Icons.photo_library_outlined, 'Photo', widget.onAddPhoto),
                              _fsBtn(Icons.sticky_note_2_outlined, 'Note', widget.onAddNote),
                              _fsBtn(Icons.auto_awesome_outlined, 'Sticker', widget.onAddSticker),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _fsBtn(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0xFFC8F29A)),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
        ],
      ),
    );
  }
}
