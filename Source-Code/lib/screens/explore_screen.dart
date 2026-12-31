import 'package:material_ui/material_ui.dart';

import '../models/idea.dart';
import '../services/idea_store.dart';
import '../widgets/idea_card.dart';
import '../widgets/idea_dialogs.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key, required this.store});

  final IdeaStore store;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  String _localQuery = '';
  IdeaCategory _category = IdeaCategory.all;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final q = _localQuery.trim().toLowerCase();
        final filtered = widget.store.allIdeas.where((idea) {
          final matchesCat =
              _category == IdeaCategory.all || idea.category == _category;
          final matchesQuery = q.isEmpty ||
              idea.title.toLowerCase().contains(q) ||
              idea.description.toLowerCase().contains(q) ||
              idea.tags.any((t) => t.toLowerCase().contains(q));
          return matchesCat && matchesQuery;
        }).toList();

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
                          'Explore Ideas',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Discover concepts across tech, design, eco & education',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          onChanged: (val) => setState(() => _localQuery = val),
                          decoration: const InputDecoration(
                            hintText: 'Filter by keyword or #tag...',
                            prefixIcon: Icon(Icons.search_rounded),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: IdeaCategory.values.map((cat) {
                            return ChoiceChip(
                              selected: _category == cat,
                              label: Text(cat.label),
                              avatar: Icon(cat.icon, size: 16),
                              onSelected: (_) => setState(() => _category = cat),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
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
                        final idea = filtered[index];
                        return IdeaCard(
                          idea: idea,
                          onTap: () => showIdeaDetailDialog(context, idea, widget.store),
                          onLike: () => widget.store.toggleLike(idea.id),
                          onBookmark: () => widget.store.toggleBookmark(idea.id),
                          onEdit: () => showEditIdeaDialog(context, idea, widget.store),
                          onDelete: () => confirmDeleteIdea(context, idea, widget.store),
                        );
                      },
                      childCount: filtered.length,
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
