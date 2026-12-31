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
  final TextEditingController _searchController = TextEditingController();
  String _localQuery = '';
  IdeaCategory _category = IdeaCategory.all;
  IdeaStatus? _status;
  IdeaDateFilter _dateFilter = IdeaDateFilter.allTime;
  DateTimeRange? _customDateRange;
  bool _sortByMostVoted = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _localQuery.trim().isNotEmpty ||
      _category != IdeaCategory.all ||
      _status != null ||
      _dateFilter != IdeaDateFilter.allTime ||
      _customDateRange != null;

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _localQuery = '';
      _category = IdeaCategory.all;
      _status = null;
      _dateFilter = IdeaDateFilter.allTime;
      _customDateRange = null;
    });
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange: _customDateRange ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 7)),
            end: now,
          ),
    );
    if (picked != null) {
      setState(() {
        _customDateRange = picked;
        _dateFilter = IdeaDateFilter.allTime;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final filtered = widget.store.sortIdeas(
          widget.store.searchSuggestions(
            query: _localQuery,
            category: _category,
            status: _status,
            dateFilter: _dateFilter,
            customDateRange: _customDateRange,
          ),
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
                      22,
                      isWide ? 32 : 20,
                      16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Explore & Filter',
                                    style:
                                        theme.textTheme.headlineMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Find suggestions by title, category, status, and date',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_hasActiveFilters)
                              TextButton.icon(
                                onPressed: _resetFilters,
                                icon: const Icon(Icons.filter_alt_off_outlined),
                                label: const Text('Reset'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: _searchController,
                          onChanged: (val) => setState(() => _localQuery = val),
                          decoration: InputDecoration(
                            hintText: 'Search by title, keyword, or #tag...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _localQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _localQuery = '');
                                    },
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Category',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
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
                        const SizedBox(height: 14),
                        Text(
                          'Status',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              selected: _status == null,
                              label: const Text('All Statuses'),
                              onSelected: (_) => setState(() => _status = null),
                            ),
                            ...IdeaStatus.values.map((s) {
                              return ChoiceChip(
                                selected: _status == s,
                                label: Text(s.label),
                                avatar: Icon(s.icon, size: 16, color: s.color),
                                onSelected: (_) => setState(() => _status = s),
                              );
                            }),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Date Submitted',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ...IdeaDateFilter.values.map((df) {
                              return ChoiceChip(
                                selected:
                                    _customDateRange == null && _dateFilter == df,
                                label: Text(df.label),
                                onSelected: (_) => setState(() {
                                  _dateFilter = df;
                                  _customDateRange = null;
                                }),
                              );
                            }),
                            ActionChip(
                              avatar: const Icon(Icons.date_range_rounded, size: 16),
                              label: Text(
                                _customDateRange == null
                                    ? 'Custom Range'
                                    : '${_customDateRange!.start.month}/${_customDateRange!.start.day} - ${_customDateRange!.end.month}/${_customDateRange!.end.day}',
                              ),
                              onPressed: _pickCustomDateRange,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${filtered.length} ${filtered.length == 1 ? 'suggestion' : 'suggestions'} found',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            FilterChip(
                              selected: _sortByMostVoted,
                              avatar: const Icon(Icons.trending_up_rounded,
                                  size: 16),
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
                if (filtered.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 48,
                      ),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 56,
                              color: colors.primary.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No matching suggestions',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            FilledButton.tonal(
                              onPressed: _resetFilters,
                              child: const Text('Reset Filters'),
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
                          final idea = filtered[index];
                          return IdeaCard(
                            idea: idea,
                            onTap: () =>
                                showIdeaDetailDialog(context, idea, widget.store),
                            onLike: () => widget.store.toggleLike(idea.id),
                            onBookmark: () =>
                                widget.store.toggleBookmark(idea.id),
                            onEdit: () =>
                                showEditIdeaDialog(context, idea, widget.store),
                            onDelete: () =>
                                confirmDeleteIdea(context, idea, widget.store),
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
