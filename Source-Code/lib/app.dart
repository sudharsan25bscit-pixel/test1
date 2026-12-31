import 'package:material_ui/material_ui.dart';

import 'screens/admin_panel_screen.dart';
import 'screens/announcements_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/home_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/saved_screen.dart';
import 'screens/suggestion_box_screen.dart';
import 'services/announcement_store.dart';
import 'services/auth_service.dart';
import 'services/idea_store.dart';
import 'services/live_feed_service.dart';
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
  final LiveFeedService _liveFeed = LiveFeedService();
  late final IdeaStore _store = IdeaStore(
    notificationStore: _notificationStore,
    liveFeed: _liveFeed,
  );
  late final AnnouncementStore _announcementStore = AnnouncementStore(
    notificationStore: _notificationStore,
    liveFeed: _liveFeed,
  );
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
    _liveFeed.dispose();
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
          final isAdmin = _authService.isAdmin;
          _store.activeUserName = userName;

          final destinations = <Widget>[
            HomeScreen(
              store: _store,
              notificationStore: _notificationStore,
              liveFeed: _liveFeed,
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
            NotificationsScreen(
              notificationStore: _notificationStore,
              ideaStore: _store,
            ),
            if (isAdmin)
              AdminPanelScreen(
                store: _store,
                authService: _authService,
                announcementStore: _announcementStore,
              ),
            ProfileScreen(
              store: _store,
              authService: _authService,
              themeMode: _themeMode,
              onThemeModeChanged: (mode) => setState(() => _themeMode = mode),
            ),
          ];

          final safeSelectedIndex =
              _selectedIndex >= destinations.length ? 0 : _selectedIndex;

          // Mobile bottom bar maps 5 primary tabs to full destination indices
          final profileIndex = destinations.length - 1;
          final mobileIndices = [0, 1, 2, 5, profileIndex];
          final mobileSelected = mobileIndices.indexOf(safeSelectedIndex);

          return LayoutBuilder(
            builder: (context, constraints) {
              final useRail = constraints.maxWidth >= 640;
              final extendedRail = constraints.maxWidth >= 1024;
              final colors = Theme.of(context).colorScheme;

              return Scaffold(
                appBar: useRail
                    ? null
                    : AppBar(
                        title: const Text('IdeaNest'),
                        actions: [
                          ListenableBuilder(
                            listenable: _notificationStore,
                            builder: (context, _) {
                              final unread = _notificationStore.unreadCount;
                              return IconButton(
                                tooltip: 'Notifications',
                                onPressed: () =>
                                    setState(() => _selectedIndex = 6),
                                icon: Badge(
                                  isLabelVisible: unread > 0,
                                  label: Text('$unread'),
                                  child:
                                      const Icon(Icons.notifications_outlined),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 4),
                        ],
                      ),
                drawer: useRail
                    ? null
                    : NavigationDrawer(
                        selectedIndex: safeSelectedIndex,
                        onDestinationSelected: (index) {
                          setState(() => _selectedIndex = index);
                          Navigator.of(context).pop();
                        },
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 20, 16, 12),
                            child: Row(
                              children: [
                                Icon(Icons.tips_and_updates_rounded,
                                    color: colors.primary),
                                const SizedBox(width: 10),
                                Text(
                                  'IdeaNest',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                          const NavigationDrawerDestination(
                            icon: Icon(Icons.home_outlined),
                            selectedIcon: Icon(Icons.home_rounded),
                            label: Text('Home'),
                          ),
                          const NavigationDrawerDestination(
                            icon: Icon(Icons.move_to_inbox_outlined),
                            selectedIcon: Icon(Icons.move_to_inbox_rounded),
                            label: Text('Suggestion Box'),
                          ),
                          const NavigationDrawerDestination(
                            icon: Icon(Icons.dashboard_outlined),
                            selectedIcon: Icon(Icons.dashboard_rounded),
                            label: Text('Dashboard'),
                          ),
                          const NavigationDrawerDestination(
                            icon: Icon(Icons.explore_outlined),
                            selectedIcon: Icon(Icons.explore_rounded),
                            label: Text('Explore'),
                          ),
                          const NavigationDrawerDestination(
                            icon: Icon(Icons.bookmark_border_rounded),
                            selectedIcon: Icon(Icons.bookmark_rounded),
                            label: Text('Saved'),
                          ),
                          const NavigationDrawerDestination(
                            icon: Icon(Icons.campaign_outlined),
                            selectedIcon: Icon(Icons.campaign_rounded),
                            label: Text('Announcements'),
                          ),
                          NavigationDrawerDestination(
                            icon: ListenableBuilder(
                              listenable: _notificationStore,
                              builder: (context, _) {
                                final unread = _notificationStore.unreadCount;
                                return Badge(
                                  isLabelVisible: unread > 0,
                                  label: Text('$unread'),
                                  child:
                                      const Icon(Icons.notifications_outlined),
                                );
                              },
                            ),
                            selectedIcon: ListenableBuilder(
                              listenable: _notificationStore,
                              builder: (context, _) {
                                final unread = _notificationStore.unreadCount;
                                return Badge(
                                  isLabelVisible: unread > 0,
                                  label: Text('$unread'),
                                  child:
                                      const Icon(Icons.notifications_rounded),
                                );
                              },
                            ),
                            label: const Text('Notifications'),
                          ),
                          if (isAdmin)
                            const NavigationDrawerDestination(
                              icon: Icon(Icons.admin_panel_settings_outlined),
                              selectedIcon:
                                  Icon(Icons.admin_panel_settings_rounded),
                              label: Text('Admin'),
                            ),
                          const NavigationDrawerDestination(
                            icon: Icon(Icons.person_outline_rounded),
                            selectedIcon: Icon(Icons.person_rounded),
                            label: Text('Profile'),
                          ),
                        ],
                      ),
                body: SafeArea(
                  child: Row(
                    children: [
                      if (useRail) ...[
                        SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: constraints.maxHeight,
                            ),
                            child: IntrinsicHeight(
                              child: NavigationRail(
                                extended: extendedRail,
                                selectedIndex: safeSelectedIndex,
                                onDestinationSelected: (index) =>
                                    setState(() => _selectedIndex = index),
                                leading: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  child: Column(
                                    children: [
                                      if (extendedRail)
                                        FilledButton.icon(
                                          onPressed: () =>
                                              showCreateIdeaDialog(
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
                                          onPressed: () =>
                                              showCreateIdeaDialog(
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
                                destinations: [
                                  const NavigationRailDestination(
                                    icon: Icon(Icons.home_outlined),
                                    selectedIcon: Icon(Icons.home_rounded),
                                    label: Text('Home'),
                                  ),
                                  const NavigationRailDestination(
                                    icon: Icon(Icons.move_to_inbox_outlined),
                                    selectedIcon:
                                        Icon(Icons.move_to_inbox_rounded),
                                    label: Text('Suggest'),
                                  ),
                                  const NavigationRailDestination(
                                    icon: Icon(Icons.dashboard_outlined),
                                    selectedIcon: Icon(Icons.dashboard_rounded),
                                    label: Text('Dashboard'),
                                  ),
                                  const NavigationRailDestination(
                                    icon: Icon(Icons.explore_outlined),
                                    selectedIcon: Icon(Icons.explore_rounded),
                                    label: Text('Explore'),
                                  ),
                                  const NavigationRailDestination(
                                    icon: Icon(Icons.bookmark_border_rounded),
                                    selectedIcon: Icon(Icons.bookmark_rounded),
                                    label: Text('Saved'),
                                  ),
                                  const NavigationRailDestination(
                                    icon: Icon(Icons.campaign_outlined),
                                    selectedIcon: Icon(Icons.campaign_rounded),
                                    label: Text('Updates'),
                                  ),
                                  NavigationRailDestination(
                                    icon: ListenableBuilder(
                                      listenable: _notificationStore,
                                      builder: (context, _) {
                                        final unread =
                                            _notificationStore.unreadCount;
                                        return Badge(
                                          isLabelVisible: unread > 0,
                                          label: Text('$unread'),
                                          child: const Icon(
                                              Icons.notifications_outlined),
                                        );
                                      },
                                    ),
                                    selectedIcon: ListenableBuilder(
                                      listenable: _notificationStore,
                                      builder: (context, _) {
                                        final unread =
                                            _notificationStore.unreadCount;
                                        return Badge(
                                          isLabelVisible: unread > 0,
                                          label: Text('$unread'),
                                          child: const Icon(
                                              Icons.notifications_rounded),
                                        );
                                      },
                                    ),
                                    label: const Text('Alerts'),
                                  ),
                                  if (isAdmin)
                                    const NavigationRailDestination(
                                      icon: Icon(
                                          Icons.admin_panel_settings_outlined),
                                      selectedIcon: Icon(
                                          Icons.admin_panel_settings_rounded),
                                      label: Text('Admin'),
                                    ),
                                  const NavigationRailDestination(
                                    icon: Icon(Icons.person_outline_rounded),
                                    selectedIcon: Icon(Icons.person_rounded),
                                    label: Text('Profile'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        VerticalDivider(
                          width: 1,
                          color: colors.outlineVariant.withValues(alpha: 0.4),
                        ),
                      ],
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          child: KeyedSubtree(
                            key: ValueKey(safeSelectedIndex),
                            child: destinations[safeSelectedIndex],
                          ),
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
                        selectedIndex: mobileSelected == -1 ? 0 : mobileSelected,
                        onDestinationSelected: (idx) => setState(
                          () => _selectedIndex = mobileIndices[idx],
                        ),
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
                            icon: Icon(Icons.campaign_outlined),
                            selectedIcon: Icon(Icons.campaign_rounded),
                            label: 'Updates',
                          ),
                          NavigationDestination(
                            icon: Icon(Icons.person_outline_rounded),
                            selectedIcon: Icon(Icons.person_rounded),
                            label: 'Profile',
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
