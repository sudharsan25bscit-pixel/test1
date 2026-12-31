import 'package:material_ui/material_ui.dart';

import 'screens/admin_panel_screen.dart';
import 'screens/announcements_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/saved_screen.dart';
import 'screens/suggestion_box_screen.dart';
import 'services/announcement_store.dart';
import 'services/auth_service.dart';
import 'services/idea_store.dart';
import 'services/notification_store.dart';
import 'theme/app_theme.dart';
import 'widgets/idea_dialogs.dart';

class IdeaNestApp extends StatefulWidget {
  const IdeaNestApp({super.key, this.authService});

  final AuthService? authService;

  @override
  State<IdeaNestApp> createState() => _IdeaNestAppState();
}

class _IdeaNestAppState extends State<IdeaNestApp> {
  final NotificationStore _notificationStore = NotificationStore();
  late final IdeaStore _store =
      IdeaStore(notificationStore: _notificationStore);
  late final AnnouncementStore _announcementStore =
      AnnouncementStore(notificationStore: _notificationStore);
  late final AuthService _authService;
  late final bool _ownsAuthService;
  ThemeMode _themeMode = ThemeMode.light;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _ownsAuthService = widget.authService == null;
    _authService = widget.authService ?? AuthService();
    _authService.initialize();
    _notificationStore.initialize();
    _store.initialize();
    _announcementStore.initialize();
  }

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  void dispose() {
    _store.dispose();
    _announcementStore.dispose();
    _notificationStore.dispose();
    if (_ownsAuthService) {
      _authService.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IdeaNest',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      home: ListenableBuilder(
        listenable: _authService,
        builder: (context, _) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          if (!_authService.isInitialized) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (!_authService.isAuthenticated) {
            return AuthScreen(
              authService: _authService,
              isDarkMode: isDark,
              onToggleTheme: _toggleTheme,
            );
          }

          final userName = _authService.currentUser?.name ?? 'Creator';
          _store.activeUserName = userName;
          final destinations = <Widget>[
            HomeScreen(
              store: _store,
              notificationStore: _notificationStore,
              isDarkMode: isDark,
              onToggleTheme: _toggleTheme,
              onNavigateExplore: () => setState(() => _selectedIndex = 3),
              userName: userName,
            ),
            SuggestionBoxScreen(
              store: _store,
              authorName: userName,
              onViewDashboard: () => setState(() => _selectedIndex = 2),
            ),
            DashboardScreen(
              store: _store,
              authorName: userName,
            ),
            ExploreScreen(store: _store),
            SavedScreen(store: _store),
            AnnouncementsScreen(
              store: _announcementStore,
              authService: _authService,
            ),
            AdminPanelScreen(
              store: _store,
              authService: _authService,
            ),
            ProfileScreen(
              store: _store,
              authService: _authService,
              themeMode: _themeMode,
              onThemeModeChanged: (mode) => setState(() => _themeMode = mode),
            ),
          ];

          return LayoutBuilder(
            builder: (context, constraints) {
              final useRail = constraints.maxWidth >= 640;
              final extendedRail = constraints.maxWidth >= 1024;
              final colors = Theme.of(context).colorScheme;

              return Scaffold(
                body: SafeArea(
                  child: Row(
                    children: [
                      if (useRail) ...[
                        NavigationRail(
                          extended: extendedRail,
                          selectedIndex: _selectedIndex,
                          onDestinationSelected: (index) =>
                              setState(() => _selectedIndex = index),
                          leading: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Column(
                              children: [
                                if (extendedRail)
                                  FilledButton.icon(
                                    onPressed: () => showCreateIdeaDialog(
                                      context,
                                      _store,
                                      authorName: userName,
                                    ),
                                    icon: const Icon(Icons.add_rounded),
                                    label: const Text('New Idea'),
                                  )
                                else
                                  FloatingActionButton.small(
                                    elevation: 0,
                                    onPressed: () => showCreateIdeaDialog(
                                      context,
                                      _store,
                                      authorName: userName,
                                    ),
                                    tooltip: 'New Idea',
                                    child: const Icon(Icons.add_rounded),
                                  ),
                              ],
                            ),
                          ),
                          destinations: const [
                            NavigationRailDestination(
                              icon: Icon(Icons.home_outlined),
                              selectedIcon: Icon(Icons.home_rounded),
                              label: Text('Home'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.move_to_inbox_outlined),
                              selectedIcon: Icon(Icons.move_to_inbox_rounded),
                              label: Text('Suggest'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.dashboard_outlined),
                              selectedIcon: Icon(Icons.dashboard_rounded),
                              label: Text('Dashboard'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.explore_outlined),
                              selectedIcon: Icon(Icons.explore_rounded),
                              label: Text('Explore'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.bookmark_border_rounded),
                              selectedIcon: Icon(Icons.bookmark_rounded),
                              label: Text('Saved'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.campaign_outlined),
                              selectedIcon: Icon(Icons.campaign_rounded),
                              label: Text('Updates'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.admin_panel_settings_outlined),
                              selectedIcon: Icon(Icons.admin_panel_settings_rounded),
                              label: Text('Admin'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.person_outline_rounded),
                              selectedIcon: Icon(Icons.person_rounded),
                              label: Text('Workspace'),
                            ),
                          ],
                        ),
                        VerticalDivider(
                          width: 1,
                          color: colors.outlineVariant.withValues(alpha: 0.4),
                        ),
                      ],
                      Expanded(
                        child: IndexedStack(
                          index: _selectedIndex,
                          children: destinations,
                        ),
                      ),
                    ],
                  ),
                ),
                floatingActionButton: useRail
                    ? null
                    : FloatingActionButton.extended(
                        onPressed: () => showCreateIdeaDialog(
                          context,
                          _store,
                          authorName: userName,
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('New Idea'),
                      ),
                bottomNavigationBar: useRail
                    ? null
                    : NavigationBar(
                        selectedIndex: _selectedIndex,
                        labelBehavior:
                            NavigationDestinationLabelBehavior.onlyShowSelected,
                        onDestinationSelected: (index) =>
                            setState(() => _selectedIndex = index),
                        destinations: const [
                          NavigationDestination(
                            icon: Icon(Icons.home_outlined),
                            selectedIcon: Icon(Icons.home_rounded),
                            label: 'Home',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.move_to_inbox_outlined),
                            selectedIcon: Icon(Icons.move_to_inbox_rounded),
                            label: 'Suggest',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.dashboard_outlined),
                            selectedIcon: Icon(Icons.dashboard_rounded),
                            label: 'Dashboard',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.explore_outlined),
                            selectedIcon: Icon(Icons.explore_rounded),
                            label: 'Explore',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.bookmark_border_rounded),
                            selectedIcon: Icon(Icons.bookmark_rounded),
                            label: 'Saved',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.campaign_outlined),
                            selectedIcon: Icon(Icons.campaign_rounded),
                            label: 'Updates',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.admin_panel_settings_outlined),
                            selectedIcon: Icon(Icons.admin_panel_settings_rounded),
                            label: 'Admin',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.person_outline_rounded),
                            selectedIcon: Icon(Icons.person_rounded),
                            label: 'Workspace',
                          ),
                        ],
                      ),
              );
            },
          );
        },
      ),
    );
  }
}
