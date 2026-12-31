import 'package:flutter/material.dart';
import 'services/glowly_cloud_service.dart';
import 'theme/glowly_theme.dart';
import 'widgets/common_widgets.dart';
import 'widgets/mintday_illustrations.dart';
import 'screens/home_screen.dart';
import 'screens/vision_board_screen.dart';
import 'screens/money_screen.dart';
import 'screens/today_spaces_screens.dart';
import 'screens/vision_and_wellness_screens.dart';
import 'screens/life_spaces_screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cloud = GlowlyCloudService();
  await cloud.init();
  runApp(GlowlyApp(cloud: cloud));
}

class GlowlyApp extends StatelessWidget {
  final GlowlyCloudService cloud;
  const GlowlyApp({super.key, required this.cloud});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: cloud,
      builder: (context, _) {
        final palette = cloud.palette;
        return MaterialApp(
          title: 'glowly — 2027 Life Planner',
          debugShowCheckedModeBanner: false,
          theme: palette.toThemeData(),
          home: GlowlyShell(cloud: cloud),
        );
      },
    );
  }
}

class GlowlyShell extends StatefulWidget {
  final GlowlyCloudService cloud;
  const GlowlyShell({super.key, required this.cloud});

  @override
  State<GlowlyShell> createState() => _GlowlyShellState();
}

class _GlowlyShellState extends State<GlowlyShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  String _activeSection = 'home';
  int _selectedDay = 0;
  final Map<String, String> _lastInSpace = {};

  @override
  void initState() {
    super.initState();
    widget.cloud.addListener(_onCloudUpdate);
  }

  @override
  void dispose() {
    widget.cloud.removeListener(_onCloudUpdate);
    super.dispose();
  }

  void _onCloudUpdate() {
    final msg = widget.cloud.lastToast;
    if (msg != null && mounted) {
      final isErr = widget.cloud.lastToastIsError;
      widget.cloud.clearToast();
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
          backgroundColor: isErr ? const Color(0xFFB91C1C) : widget.cloud.palette.btnDark,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(18, 0, 18, 92),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
          duration: Duration(milliseconds: isErr ? 3600 : 2200),
        ),
      );
    }
  }

  void _navigate(String sectionId) {
    final sp = spaceForSection(sectionId);
    setState(() {
      _activeSection = sectionId;
      _lastInSpace[sp.id] = sectionId;
    });
  }

  void _navigateSpaceId(String spaceId) {
    final sp = kLifeSpaces.firstWhere((s) => s.id == spaceId, orElse: () => kLifeSpaces.first);
    final currentSpace = spaceForSection(_activeSection);
    if (currentSpace.id == sp.id) {
      _navigate(sp.items.first.id);
    } else {
      _navigate(_lastInSpace[sp.id] ?? sp.items.first.id);
    }
  }

  Widget _buildActiveBody() {
    final cloud = widget.cloud;
    switch (_activeSection) {
      case 'home':
        return HomeScreen(
          key: const ValueKey('home'),
          cloud: cloud,
          selectedDayOffset: _selectedDay,
          onSelectDay: (d) => setState(() => _selectedDay = d),
          onNavigate: _navigate,
        );
      case 'plan':
        return PlanScreen(key: const ValueKey('plan'), cloud: cloud);
      case 'habits':
        return HabitsScreen(key: const ValueKey('habits'), cloud: cloud);
      case 'routines':
        return RoutinesScreen(key: const ValueKey('routines'), cloud: cloud);
      case 'notes':
        return NotesScreen(key: const ValueKey('notes'), cloud: cloud);
      case 'journal':
        return JournalScreen(key: const ValueKey('journal'), cloud: cloud);
      case 'year':
        return VisionBoardScreen(key: const ValueKey('year'), cloud: cloud);
      case 'goals':
        return GoalsScreen(key: const ValueKey('goals'), cloud: cloud);
      case 'projects':
        return ProjectsScreen(key: const ValueKey('projects'), cloud: cloud);
      case 'bucket':
        return BucketScreen(key: const ValueKey('bucket'), cloud: cloud);
      case 'challenges':
        return ChallengesScreen(key: const ValueKey('challenges'), cloud: cloud);
      case 'workouts':
        return WorkoutsScreen(key: const ValueKey('workouts'), cloud: cloud);
      case 'meals':
        return MealsScreen(key: const ValueKey('meals'), cloud: cloud);
      case 'glow':
        return GlowScreen(key: const ValueKey('glow'), cloud: cloud);
      case 'money':
        return MoneyScreen(key: const ValueKey('money'), cloud: cloud);
      case 'travel':
        return TravelScreen(key: const ValueKey('travel'), cloud: cloud);
      case 'library':
        return LibraryScreen(key: const ValueKey('library'), cloud: cloud);
      case 'learning':
        return LearningScreen(key: const ValueKey('learning'), cloud: cloud);
      case 'household':
        return HouseholdScreen(key: const ValueKey('household'), cloud: cloud);
      case 'groceries':
        return GroceriesScreen(key: const ValueKey('groceries'), cloud: cloud);
      case 'people':
        return PeopleScreen(key: const ValueKey('people'), cloud: cloud);
      default:
        return HomeScreen(
          key: const ValueKey('home_default'),
          cloud: cloud,
          selectedDayOffset: _selectedDay,
          onSelectDay: (d) => setState(() => _selectedDay = d),
          onNavigate: _navigate,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cloud = widget.cloud;
    final palette = cloud.palette;
    final activeSpace = spaceForSection(_activeSection);
    final isInLifeSpace = activeSpace.id == 'life';

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: palette.canvas,
      extendBody: true,
      endDrawer: _buildAllSpacesDrawer(context, cloud, palette),
      appBar: AppBar(
        backgroundColor: palette.canvas,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 62,
        titleSpacing: 16,
        title: GestureDetector(
          onTap: () => _navigate('home'),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MintdayLeafBadge(size: 30),
              const SizedBox(width: 9),
              Text(
                'glowly',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.9,
                  color: palette.ink,
                ),
              ),
            ],
          ),
        ),
        actions: [
          _buildSyncPill(cloud, palette),
          const SizedBox(width: 8),
          _MintCircleBtn(
            tooltip: 'All 21 Spaces',
            bg: isInLifeSpace ? palette.navActivePill : palette.cardSoft,
            icon: Icons.grid_view_rounded,
            iconColor: isInLifeSpace ? palette.navActiveInk : palette.ink,
            onTap: () => showQuickJumpSheet(
              context: context,
              cloud: cloud,
              activeSection: _activeSection,
              onSelect: _navigate,
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => _scaffoldKey.currentState?.openEndDrawer(),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: cloud.user != null ? palette.btnDark : palette.cardSoft,
                shape: BoxShape.circle,
                border: Border.all(color: palette.border),
              ),
              alignment: Alignment.center,
              child: cloud.user != null
                  ? Text(
                      (cloud.user!.displayName ?? cloud.user!.email ?? 'G').substring(0, 1).toUpperCase(),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: palette.btnDarkText,
                      ),
                    )
                  : Icon(Icons.person_outline_rounded, size: 19, color: palette.ink),
            ),
          ),
          const SizedBox(width: 14),
        ],
        bottom: activeSpace.items.length > 1
            ? PreferredSize(
                preferredSize: const Size.fromHeight(44),
                child: SizedBox(
                  height: 44,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                    scrollDirection: Axis.horizontal,
                    itemCount: activeSpace.items.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 7),
                    itemBuilder: (_, i) {
                      final it = activeSpace.items[i];
                      final active = _activeSection == it.id;
                      return GestureDetector(
                        onTap: () => _navigate(it.id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                          decoration: BoxDecoration(
                            color: active ? palette.navActivePill : palette.card,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: active ? Colors.transparent : palette.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(it.icon, size: 14, color: active ? palette.navActiveInk : palette.inkMuted),
                              const SizedBox(width: 6),
                              Text(
                                it.name,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                                  color: active ? palette.navActiveInk : palette.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              )
            : null,
      ),
      body: Column(
        children: [
          if (cloud.user == null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: palette.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(color: palette.navActivePill, shape: BoxShape.circle),
                    child: Icon(Icons.cloud_done_outlined, size: 15, color: palette.navActiveInk),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      cloud.isHi
                          ? 'Preview mode — Cloud & Web sync ke liye Google se sign in karo'
                          : 'Preview mode — sign in with Google for live cloud sync',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: palette.inkMuted),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.btnDark,
                      foregroundColor: palette.btnDarkText,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                    onPressed: cloud.signInWithGoogle,
                    child: const Text('Sign in', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              color: palette.accent,
              onRefresh: () async => cloud.forceRefresh(),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                child: _buildActiveBody(),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _MintdayFloatingDock(
        palette: palette,
        activeSpaceId: activeSpace.id,
        isHi: cloud.isHi,
        onSelectSpace: _navigateSpaceId,
        onCenterAdd: () => showQuickAddSheet(context: context, cloud: cloud, selectedDay: _selectedDay),
      ),
    );
  }

  Widget _buildSyncPill(GlowlyCloudService cloud, GlowlyPalette palette) {
    if (cloud.user == null) {
      return GestureDetector(
        onTap: cloud.signInWithGoogle,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: palette.btnDark,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            'Sign in',
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: palette.btnDarkText),
          ),
        ),
      );
    }

    final isSaving = cloud.syncStatus == SyncStatus.saving;
    final isErr = cloud.syncStatus == SyncStatus.error;
    final bg = isSaving ? palette.warnSoft : isErr ? const Color(0xFFFEE2E2) : palette.successSoft;
    final fg = isSaving ? palette.warn : isErr ? const Color(0xFFB91C1C) : palette.accentInk;
    final text = isSaving ? 'Saving…' : isErr ? 'Retry ↻' : '✓ Synced';

    return GestureDetector(
      onTap: isErr ? cloud.forceRefresh : () => _scaffoldKey.currentState?.openEndDrawer(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
      ),
    );
  }

  Widget _buildAllSpacesDrawer(BuildContext context, GlowlyCloudService cloud, GlowlyPalette palette) {
    return Drawer(
      backgroundColor: palette.card,
      width: 312,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 12, 10),
              child: Row(
                children: [
                  const MintdayLeafBadge(size: 26),
                  const SizedBox(width: 10),
                  Expanded(child: Text('All 21 Spaces', style: palette.serif(size: 22))),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
                ],
              ),
            ),
            if (cloud.user != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: palette.cardSoft, borderRadius: BorderRadius.circular(18)),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 17,
                        backgroundColor: palette.btnDark,
                        child: Text(
                          (cloud.user!.displayName ?? cloud.user!.email ?? 'G').substring(0, 1).toUpperCase(),
                          style: TextStyle(color: palette.btnDarkText, fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cloud.user!.displayName ?? 'My Account',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              cloud.syncStatus == SyncStatus.error ? 'Sync error' : '✓ Live cloud sync',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: palette.success),
                            ),
                          ],
                        ),
                      ),
                      IconButton(icon: const Icon(Icons.refresh_rounded, size: 19), onPressed: cloud.forceRefresh),
                      IconButton(icon: const Icon(Icons.logout_rounded, size: 18), onPressed: cloud.signOut),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: kLifeSpaces.map((sp) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text((cloud.isHi ? sp.hiLabel : sp.label).toUpperCase(), style: palette.eyebrow()),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: sp.items.map((it) {
                            final active = _activeSection == it.id;
                            return InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () {
                                Navigator.pop(context);
                                _navigate(it.id);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: active ? palette.btnDark : palette.cardSoft,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(it.icon, size: 14, color: active ? palette.btnDarkText : palette.ink),
                                    const SizedBox(width: 6),
                                    Text(
                                      it.name,
                                      style: TextStyle(
                                        fontSize: 12,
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
                }).toList(),
              ),
            ),
            Divider(height: 1, color: palette.border),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  for (final th in const [('blush', Color(0xFF8BE871)), ('ivory', Color(0xFFFFCBA8)), ('midnight', Color(0xFF0E251B))])
                    GestureDetector(
                      onTap: () => cloud.setThemeInstant(th.$1),
                      child: Container(
                        width: 28,
                        height: 28,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: th.$2,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: cloud.profile['theme'] == th.$1 ? palette.ink : palette.border,
                            width: cloud.profile['theme'] == th.$1 ? 2.5 : 1,
                          ),
                        ),
                      ),
                    ),
                  const Spacer(),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                    onPressed: cloud.toggleLangInstant,
                    child: Text(cloud.isHi ? 'HI · EN' : 'EN · HI', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MintCircleBtn extends StatelessWidget {
  final String tooltip;
  final Color bg;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  const _MintCircleBtn({
    required this.tooltip,
    required this.bg,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Icon(icon, size: 18, color: iconColor),
        ),
      ),
    );
  }
}

/// Floating pill bottom navigation dock with Mintday soft-mint active capsule & centered dark '+' FAB
class _MintdayFloatingDock extends StatelessWidget {
  final GlowlyPalette palette;
  final String activeSpaceId;
  final bool isHi;
  final ValueChanged<String> onSelectSpace;
  final VoidCallback onCenterAdd;

  const _MintdayFloatingDock({
    required this.palette,
    required this.activeSpaceId,
    required this.isHi,
    required this.onSelectSpace,
    required this.onCenterAdd,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = palette.brightness == Brightness.dark;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Container(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: palette.card.withValues(alpha: isDark ? 0.96 : 0.97),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: palette.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.09),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: _DockItem(
                  palette: palette,
                  icon: Icons.home_rounded,
                  label: isHi ? 'Aaj' : 'Today',
                  active: activeSpaceId == 'today',
                  onTap: () => onSelectSpace('today'),
                ),
              ),
              Expanded(
                child: _DockItem(
                  palette: palette,
                  icon: Icons.auto_awesome_rounded,
                  label: 'Vision',
                  active: activeSpaceId == 'vision',
                  onTap: () => onSelectSpace('vision'),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: GestureDetector(
                  onTap: onCenterAdd,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: palette.btnDark,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: palette.btnDark.withValues(alpha: 0.28),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Icon(Icons.add_rounded, size: 26, color: palette.btnDarkText),
                  ),
                ),
              ),
              Expanded(
                child: _DockItem(
                  palette: palette,
                  icon: Icons.favorite_rounded,
                  label: isHi ? 'Care' : 'Wellness',
                  active: activeSpaceId == 'wellness',
                  onTap: () => onSelectSpace('wellness'),
                ),
              ),
              Expanded(
                child: _DockItem(
                  palette: palette,
                  icon: Icons.savings_outlined,
                  label: 'Money',
                  active: activeSpaceId == 'money',
                  onTap: () => onSelectSpace('money'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  final GlowlyPalette palette;
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _DockItem({
    required this.palette,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
        decoration: BoxDecoration(
          color: active ? palette.navActivePill : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: active ? palette.navActiveInk : palette.inkMuted),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? palette.navActiveInk : palette.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
