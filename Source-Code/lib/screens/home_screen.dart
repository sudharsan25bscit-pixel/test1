import 'package:material_ui/material_ui.dart';

import '../models/idea.dart';
import '../services/idea_store.dart';
import '../services/live_feed_service.dart';
import '../services/notification_store.dart';
import '../widgets/idea_card.dart';
import '../widgets/idea_dialogs.dart';
import '../widgets/notifications_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.notificationStore,
    required this.liveFeed,
    required this.isDarkMode,
    required this.onToggleTheme,
    required this.onNavigateExplore,
    this.userName = 'Creator',
  });

  final IdeaStore store;
  final NotificationStore notificationStore;
  final LiveFeedService liveFeed;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;
  final VoidCallback onNavigateExplore;
  final String userName;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _sortByMostVoted = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final ideas = widget.store.sortIdeas(
          widget.store.filteredIdeas,
          byMostVoted: _sortByMostVoted,
        );
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isWide = width >= 900;
            final crossAxisCount = width >= 1120
                ? 3
                : width >= 660
                    ? 2
                    : 1;

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isWide ? 32 : 20,
                      20,
                      isWide ? 32 : 20,
                      16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTopBar(context, theme, colors),
                        const SizedBox(height: 20),
                        _buildHeroBanner(context, theme, colors, isWide),
                        const SizedBox(height: 18),
                        _buildLiveFeedCard(context, theme, colors),
                        const SizedBox(height: 20),
                        _buildSearchAndCategories(context, theme, colors),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                widget.store.selectedCategory == IdeaCategory.all
                                    ? 'Trending Ideas'
                                    : '${widget.store.selectedCategory.label} Ideas',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            FilterChip(
                              selected: _sortByMostVoted,
                              avatar: const Icon(Icons.trending_up_rounded, size: 16),
                              label: const Text('Most Voted'),
                              onSelected: (v) =>
                                  setState(() => _sortByMostVoted = v),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (ideas.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.lightbulb_outline_rounded,
                              size: 56,
                              color: colors.primary.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No matching ideas yet',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Try another filter or plant the first idea in this category.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      isWide ? 32 : 20,
                      4,
                      isWide ? 32 : 20,
                      32,
                    ),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        mainAxisExtent: 315,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final idea = ideas[index];
                          return IdeaCard(
                            idea: idea,
                            onTap: () => showIdeaDetailDialog(context, idea, widget.store),
                            onLike: () => widget.store.toggleLike(idea.id),
                            onBookmark: () => widget.store.toggleBookmark(idea.id),
                            onEdit: () => showEditIdeaDialog(context, idea, widget.store),
                            onDelete: () => confirmDeleteIdea(context, idea, widget.store),
                          );
                        },
                        childCount: ideas.length,
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ThemeData theme, ColorScheme colors) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [colors.primary, colors.secondary],
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.tips_and_updates_rounded, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'IdeaNest',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              Text(
                'Welcome, ${widget.userName}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        ListenableBuilder(
          listenable: widget.notificationStore,
          builder: (context, _) {
            final unread = widget.notificationStore.unreadCount;
            return IconButton.filledTonal(
              tooltip: 'Notifications',
              onPressed: () => showNotificationsDialog(
                context,
                widget.notificationStore,
                widget.store,
              ),
              icon: Badge(
                isLabelVisible: unread > 0,
                label: Text('$unread'),
                child: const Icon(Icons.notifications_outlined),
              ),
            );
          },
        ),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          tooltip: widget.isDarkMode ? 'Switch to Light Mode' : 'Switch to Dark Mode',
          onPressed: widget.onToggleTheme,
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, anim) =>
                RotationTransition(turns: anim, child: child),
            child: Icon(
              widget.isDarkMode
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
              key: ValueKey(widget.isDarkMode),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroBanner(
    BuildContext context,
    ThemeData theme,
    ColorScheme colors,
    bool isWide,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isWide ? 28 : 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.primary,
            colors.primary.withValues(alpha: 0.85),
            colors.secondary,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'CREATIVE WORKSPACE',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Capture, organize & grow\nyour brightest ideas',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Browse community sparks, bookmark favorites, and launch your next big concept.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: () => showCreateIdeaDialog(
                  context,
                  widget.store,
                  authorName: widget.userName,
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: colors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text(
                  'New Idea',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              OutlinedButton.icon(
                onPressed: widget.onNavigateExplore,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.55)),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
                icon: const Icon(Icons.explore_outlined),
                label: const Text('Explore All'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 10,
            children: [
              _HeroStat(label: 'Ideas', value: '${widget.store.allIdeas.length}'),
              _HeroStat(label: 'Saved', value: '${widget.store.savedIdeas.length}'),
              _HeroStat(label: 'Votes', value: '${widget.store.totalVotes}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLiveFeedCard(
    BuildContext context,
    ThemeData theme,
    ColorScheme colors,
  ) {
    return ListenableBuilder(
      listenable: widget.liveFeed,
      builder: (context, _) {
        final events = widget.liveFeed.recentEvents.take(3).toList();
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.circle,
                            size: 8,
                            color: Color(0xFF10B981),
                          ),
                          SizedBox(width: 5),
                          Text(
                            'LIVE',
                            style: TextStyle(
                              color: Color(0xFF10B981),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Real-Time Community Updates',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                for (final event in events)
                  InkWell(
                    onTap: event.ideaId == null
                        ? null
                        : () {
                            final match = widget.store.allIdeas
                                .where((i) => i.id == event.ideaId)
                                .toList();
                            if (match.isNotEmpty) {
                              showIdeaDetailDialog(
                                context,
                                match.first,
                                widget.store,
                              );
                            }
                          },
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 6,
                        horizontal: 4,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            event.kind.icon,
                            size: 16,
                            color: event.kind.color,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${event.title}: ${event.message}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchAndCategories(
    BuildContext context,
    ThemeData theme,
    ColorScheme colors,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          onChanged: widget.store.setSearchQuery,
          decoration: InputDecoration(
            hintText: 'Search ideas, tags, or topics...',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: widget.store.searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () => widget.store.setSearchQuery(''),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: IdeaCategory.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = IdeaCategory.values[index];
              final selected = widget.store.selectedCategory == category;
              return FilterChip(
                selected: selected,
                showCheckmark: false,
                avatar: Icon(
                  category.icon,
                  size: 16,
                  color: selected ? colors.onPrimaryContainer : category.color,
                ),
                label: Text(category.label),
                onSelected: (_) => widget.store.setCategory(category),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
