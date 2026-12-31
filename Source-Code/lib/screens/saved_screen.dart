import 'package:material_ui/material_ui.dart';

import '../services/idea_store.dart';
import '../widgets/idea_card.dart';
import '../widgets/idea_dialogs.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key, required this.store});

  final IdeaStore store;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final saved = store.savedIdeas;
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
                      22,
                      isWide ? 32 : 20,
                      16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Saved Nest',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${saved.length} bookmarked ${saved.length == 1 ? 'idea' : 'ideas'} ready to revisit',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (saved.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.bookmark_border_rounded,
                              size: 64,
                              color: colors.primary.withValues(alpha: 0.45),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Your Saved Nest is empty',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Tap the bookmark icon on any idea card to save it here.',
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
                      6,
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
                          final idea = saved[index];
                          return IdeaCard(
                            idea: idea,
                            onTap: () => showIdeaDetailDialog(context, idea, store),
                            onLike: () => store.toggleLike(idea.id),
                            onBookmark: () => store.toggleBookmark(idea.id),
                            onEdit: () => showEditIdeaDialog(context, idea, store),
                            onDelete: () => confirmDeleteIdea(context, idea, store),
                          );
                        },
                        childCount: saved.length,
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
}
