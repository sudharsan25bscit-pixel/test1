import 'package:material_ui/material_ui.dart';

import '../models/idea.dart';
import '../services/idea_store.dart';
import '../widgets/idea_dialogs.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.store,
    this.authorName = 'Creator',
  });

  final IdeaStore store;
  final String authorName;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  IdeaStatus? _statusFilter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final total = widget.store.totalSuggestions;
        final pending = widget.store.pendingCount;
        final underReview = widget.store.underReviewCount;
        final approved = widget.store.approvedCount;
        final rejected = widget.store.rejectedCount;
        final items = widget.store.ideasByStatus(_statusFilter);

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isWide = width >= 900;
            final kpiColumns = width >= 1180
                ? 5
                : width >= 820
                    ? 3
                    : width >= 440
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
                                    'Dashboard',
                                    style: theme.textTheme.headlineMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Overview of suggestions and review status',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton.icon(
                              onPressed: () => showCreateIdeaDialog(
                                context,
                                widget.store,
                                authorName: widget.authorName,
                              ),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Submit Idea'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        GridView.count(
                          crossAxisCount: kpiColumns,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 14,
                          crossAxisSpacing: 14,
                          childAspectRatio: kpiColumns >= 4
                              ? 1.5
                              : kpiColumns >= 2
                                  ? 1.75
                                  : 2.8,
                          children: [
                            _MetricCard(
                              title: 'Total Suggestions',
                              count: total,
                              icon: Icons.lightbulb_outline_rounded,
                              accentColor: colors.primary,
                              selected: _statusFilter == null,
                              onTap: () => setState(() => _statusFilter = null),
                            ),
                            _MetricCard(
                              title: 'Pending Ideas',
                              count: pending,
                              icon: IdeaStatus.pending.icon,
                              accentColor: IdeaStatus.pending.color,
                              selected: _statusFilter == IdeaStatus.pending,
                              onTap: () => setState(
                                () => _statusFilter = IdeaStatus.pending,
                              ),
                            ),
                            _MetricCard(
                              title: 'Under Review',
                              count: underReview,
                              icon: IdeaStatus.underReview.icon,
                              accentColor: IdeaStatus.underReview.color,
                              selected: _statusFilter == IdeaStatus.underReview,
                              onTap: () => setState(
                                () => _statusFilter = IdeaStatus.underReview,
                              ),
                            ),
                            _MetricCard(
                              title: 'Approved Suggestions',
                              count: approved,
                              icon: IdeaStatus.approved.icon,
                              accentColor: IdeaStatus.approved.color,
                              selected: _statusFilter == IdeaStatus.approved,
                              onTap: () => setState(
                                () => _statusFilter = IdeaStatus.approved,
                              ),
                            ),
                            _MetricCard(
                              title: 'Rejected Suggestions',
                              count: rejected,
                              icon: IdeaStatus.rejected.icon,
                              accentColor: IdeaStatus.rejected.color,
                              selected: _statusFilter == IdeaStatus.rejected,
                              onTap: () => setState(
                                () => _statusFilter = IdeaStatus.rejected,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _StatusBreakdownCard(
                          total: total,
                          pending: pending,
                          underReview: underReview,
                          approved: approved,
                          rejected: rejected,
                        ),
                        const SizedBox(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _statusFilter == null
                                  ? 'All Suggestions'
                                  : '${_statusFilter!.label} Suggestions',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (_statusFilter != null)
                              TextButton(
                                onPressed: () =>
                                    setState(() => _statusFilter = null),
                                child: const Text('Show All'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (items.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 40,
                      ),
                      child: Center(
                        child: Text(
                          'No suggestions in this status.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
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
                    sliver: SliverList.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final idea = items[index];
                        return _SuggestionStatusTile(
                          idea: idea,
                          onTap: () => showIdeaDetailDialog(
                            context,
                            idea,
                            widget.store,
                          ),
                          onEdit: () => showEditIdeaDialog(
                            context,
                            idea,
                            widget.store,
                          ),
                          onDelete: () => confirmDeleteIdea(
                            context,
                            idea,
                            widget.store,
                          ),
                          onStatusChanged: (status) =>
                              widget.store.updateStatus(idea.id, status),
                        );
                      },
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

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.accentColor,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final int count;
  final IconData icon;
  final Color accentColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: selected
              ? accentColor
              : colors.outlineVariant.withValues(alpha: 0.45),
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: accentColor, size: 20),
                  ),
                  Text(
                    '$count',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                ],
              ),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBreakdownCard extends StatelessWidget {
  const _StatusBreakdownCard({
    required this.total,
    required this.pending,
    required this.underReview,
    required this.approved,
    required this.rejected,
  });

  final int total;
  final int pending;
  final int underReview;
  final int approved;
  final int rejected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final safeTotal = total == 0 ? 1 : total;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Review Pipeline Breakdown',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '$total total',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 10,
                child: Row(
                  children: [
                    if (approved > 0)
                      Expanded(
                        flex: approved,
                        child: Container(color: IdeaStatus.approved.color),
                      ),
                    if (underReview > 0)
                      Expanded(
                        flex: underReview,
                        child: Container(color: IdeaStatus.underReview.color),
                      ),
                    if (pending > 0)
                      Expanded(
                        flex: pending,
                        child: Container(color: IdeaStatus.pending.color),
                      ),
                    if (rejected > 0)
                      Expanded(
                        flex: rejected,
                        child: Container(color: IdeaStatus.rejected.color),
                      ),
                    if (total == 0)
                      Expanded(
                        child: Container(color: colors.surfaceContainerHighest),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _LegendItem(
                  label:
                      'Approved (${((approved / safeTotal) * 100).round()}%)',
                  color: IdeaStatus.approved.color,
                ),
                _LegendItem(
                  label:
                      'Under Review (${((underReview / safeTotal) * 100).round()}%)',
                  color: IdeaStatus.underReview.color,
                ),
                _LegendItem(
                  label: 'Pending (${((pending / safeTotal) * 100).round()}%)',
                  color: IdeaStatus.pending.color,
                ),
                _LegendItem(
                  label:
                      'Rejected (${((rejected / safeTotal) * 100).round()}%)',
                  color: IdeaStatus.rejected.color,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _SuggestionStatusTile extends StatelessWidget {
  const _SuggestionStatusTile({
    required this.idea,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onStatusChanged,
  });

  final Idea idea;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<IdeaStatus> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final status = idea.status;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: status.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(status.icon, color: status.color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      idea.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${idea.category.label} • by ${idea.author}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<IdeaStatus>(
                tooltip: 'Change status',
                initialValue: idea.status,
                onSelected: onStatusChanged,
                itemBuilder: (context) => IdeaStatus.values.map((s) {
                  return PopupMenuItem(
                    value: s,
                    child: Row(
                      children: [
                        Icon(s.icon, color: s.color, size: 18),
                        const SizedBox(width: 8),
                        Text(s.label),
                      ],
                    ),
                  );
                }).toList(),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: status.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        status.label,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: status.color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.arrow_drop_down_rounded,
                        size: 18,
                        color: status.color,
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit suggestion',
                visualDensity: VisualDensity.compact,
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 19),
              ),
              IconButton(
                tooltip: 'Delete suggestion',
                visualDensity: VisualDensity.compact,
                onPressed: onDelete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 19,
                  color: colors.error,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
