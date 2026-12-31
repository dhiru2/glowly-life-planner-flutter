import 'package:flutter/material.dart';
import 'services/glowly_cloud_service.dart';
import 'theme/glowly_theme.dart';
import 'widgets/common_widgets.dart';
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
          backgroundColor: isErr ? const Color(0xFF991B1B) : widget.cloud.palette.btnDark,
          behavior: SnackBarBehavior.floating,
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

  void _navigateSpaceIndex(int idx) {
    final sp = kLifeSpaces[idx];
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
          cloud: cloud,
          selectedDayOffset: _selectedDay,
          onSelectDay: (d) => setState(() => _selectedDay = d),
          onNavigate: _navigate,
        );
      case 'plan':
        return PlanScreen(cloud: cloud);
      case 'habits':
        return HabitsScreen(cloud: cloud);
      case 'routines':
        return RoutinesScreen(cloud: cloud);
      case 'notes':
        return NotesScreen(cloud: cloud);
      case 'journal':
        return JournalScreen(cloud: cloud);
      case 'year':
        return VisionBoardScreen(cloud: cloud);
      case 'goals':
        return GoalsScreen(cloud: cloud);
      case 'projects':
        return ProjectsScreen(cloud: cloud);
      case 'bucket':
        return BucketScreen(cloud: cloud);
      case 'challenges':
        return ChallengesScreen(cloud: cloud);
      case 'workouts':
        return WorkoutsScreen(cloud: cloud);
      case 'meals':
        return MealsScreen(cloud: cloud);
      case 'glow':
        return GlowScreen(cloud: cloud);
      case 'money':
        return MoneyScreen(cloud: cloud);
      case 'travel':
        return TravelScreen(cloud: cloud);
      case 'library':
        return LibraryScreen(cloud: cloud);
      case 'learning':
        return LearningScreen(cloud: cloud);
      case 'household':
        return HouseholdScreen(cloud: cloud);
      case 'groceries':
        return GroceriesScreen(cloud: cloud);
      case 'people':
        return PeopleScreen(cloud: cloud);
      default:
        return HomeScreen(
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
    final activeSpaceIdx = kLifeSpaces.indexWhere((s) => s.id == activeSpace.id);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: palette.canvas,
      endDrawer: _buildAllSpacesDrawer(context, cloud, palette),
      appBar: AppBar(
        backgroundColor: palette.canvas,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 16,
        title: GestureDetector(
          onTap: () => _navigate('home'),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: palette.accent, borderRadius: BorderRadius.circular(10)),
                alignment: Alignment.center,
                child: Text('g', style: palette.serif(size: 19, italic: true, color: Colors.white)),
              ),
              const SizedBox(width: 8),
              Text('glowly', style: palette.serif(size: 26, italic: true)),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'All 21 Spaces',
            icon: Icon(Icons.search_rounded, color: palette.inkMuted, size: 22),
            onPressed: () => showQuickJumpSheet(
              context: context,
              cloud: cloud,
              activeSection: _activeSection,
              onSelect: _navigate,
            ),
          ),
          _buildSyncPill(cloud, palette),
          const SizedBox(width: 6),
          IconButton(
            tooltip: 'Menu & Themes',
            icon: Icon(Icons.more_horiz_rounded, color: palette.ink),
            onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
          ),
          const SizedBox(width: 6),
        ],
        bottom: activeSpace.items.length > 1
            ? PreferredSize(
                preferredSize: const Size.fromHeight(48),
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(border: Border(top: BorderSide(color: palette.border), bottom: BorderSide(color: palette.border))),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    scrollDirection: Axis.horizontal,
                    itemCount: activeSpace.items.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (_, i) {
                      final it = activeSpace.items[i];
                      final active = _activeSection == it.id;
                      return GestureDetector(
                        onTap: () => _navigate(it.id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: active ? palette.card : Colors.transparent,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: active ? palette.border : Colors.transparent),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(it.icon, size: 14, color: active ? palette.ink : palette.inkMuted),
                              const SizedBox(width: 6),
                              Text(
                                it.name,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                  color: active ? palette.ink : palette.inkMuted,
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
            : PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Divider(height: 1, color: palette.border),
              ),
      ),
      body: Column(
        children: [
          if (cloud.user == null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      cloud.isHi
                          ? 'Preview mode — Web aur App dono pe live sync ke liye Google se sign in karo.'
                          : 'Preview mode — sign in with Google to sync live with Web & Cloud.',
                      style: TextStyle(fontSize: 11.5, color: palette.inkMuted),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.btnDark,
                      foregroundColor: palette.btnDarkText,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: cloud.signInWithGoogle,
                    child: const Text('Sign in', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => cloud.forceRefresh(),
              child: _buildActiveBody(),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: palette.btnDark,
        foregroundColor: palette.btnDarkText,
        elevation: 3,
        shape: const CircleBorder(),
        onPressed: () => showQuickAddSheet(context: context, cloud: cloud, selectedDay: _selectedDay),
        child: const Icon(Icons.add_rounded, size: 26),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: activeSpaceIdx < 0 ? 0 : activeSpaceIdx,
        onDestinationSelected: _navigateSpaceIndex,
        height: 66,
        destinations: kLifeSpaces.map((sp) {
          return NavigationDestination(
            icon: Icon(sp.icon),
            label: cloud.isHi ? sp.hiLabel : sp.label,
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSyncPill(GlowlyCloudService cloud, GlowlyPalette palette) {
    if (cloud.user == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: palette.accent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            minimumSize: const Size(0, 32),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
          ),
          onPressed: cloud.signInWithGoogle,
          child: const Text('Sign in', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
        ),
      );
    }

    final isSaving = cloud.syncStatus == SyncStatus.saving;
    final isErr = cloud.syncStatus == SyncStatus.error;
    final bg = isSaving ? palette.warnSoft : isErr ? const Color(0xFFFEE2E2) : palette.successSoft;
    final fg = isSaving ? palette.warn : isErr ? const Color(0xFF991B1B) : palette.success;
    final text = isSaving ? 'Saving…' : isErr ? 'Retry ↻' : 'Synced ✓';

    return GestureDetector(
      onTap: isErr ? cloud.forceRefresh : () => _scaffoldKey.currentState?.openEndDrawer(),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 11),
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: palette.border),
        ),
        alignment: Alignment.center,
        child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg)),
      ),
    );
  }

  Widget _buildAllSpacesDrawer(BuildContext context, GlowlyCloudService cloud, GlowlyPalette palette) {
    return Drawer(
      backgroundColor: palette.card,
      width: 310,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 12, 10),
              child: Row(
                children: [
                  Expanded(child: Text('All 21 Spaces', style: palette.serif(size: 28, italic: true))),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
                ],
              ),
            ),
            if (cloud.user != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: palette.cardSoft, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: palette.accent,
                        child: Text(
                          (cloud.user!.displayName ?? cloud.user!.email ?? 'U').substring(0, 1).toUpperCase(),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(cloud.user!.displayName ?? 'My Account', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                            Text(cloud.syncStatus == SyncStatus.error ? 'Sync error' : 'Synced live', style: TextStyle(fontSize: 11, color: palette.success)),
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
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text((cloud.isHi ? sp.hiLabel : sp.label).toUpperCase(),
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: palette.inkMuted)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: sp.items.map((it) {
                            final active = _activeSection == it.id;
                            return InkWell(
                              borderRadius: BorderRadius.circular(13),
                              onTap: () {
                                Navigator.pop(context);
                                _navigate(it.id);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                                decoration: BoxDecoration(
                                  color: active ? palette.btnDark : palette.cardSoft,
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(color: palette.border),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(it.icon, size: 14, color: active ? palette.btnDarkText : palette.ink),
                                    const SizedBox(width: 6),
                                    Text(it.name, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: active ? palette.btnDarkText : palette.ink)),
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
                  for (final th in const [('blush', Color(0xFFD9467A)), ('ivory', Color(0xFFB36A3A)), ('midnight', Color(0xFF1A151D))])
                    GestureDetector(
                      onTap: () => cloud.setThemeInstant(th.$1),
                      child: Container(
                        width: 26,
                        height: 26,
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
