import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/idea.dart';
import '../services/announcement_store.dart';
import '../services/auth_service.dart';
import '../services/idea_store.dart';
import '../services/report_service.dart';
import '../widgets/feedback_helper.dart';
import '../widgets/idea_dialogs.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({
    super.key,
    required this.store,
    required this.authService,
    required this.announcementStore,
  });

  final IdeaStore store;
  final AuthService authService;
  final AnnouncementStore announcementStore;

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  int _selectedSection = 0; // 0 = Review Suggestions, 1 = Manage Users
  IdeaStatus? _statusFilter;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.store,
        widget.authService,
        widget.announcementStore,
      ]),
      builder: (context, _) {
        if (!widget.authService.isAdmin) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.lock_person_rounded,
                    size: 64,
                    color: colors.error,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Access Denied',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Administrator role required to access this protected route.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final adminName = widget.authService.currentUser?.name ?? 'Admin';
        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;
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
                            Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: colors.primaryContainer,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.admin_panel_settings_rounded,
                                color: colors.primary,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Admin Panel',
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    'Review suggestions, update statuses & manage users',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        SegmentedButton<int>(
                          segments: const [
                            ButtonSegment(
                              value: 0,
                              icon: Icon(Icons.fact_check_outlined),
                              label: Text('Review Suggestions'),
                            ),
                            ButtonSegment(
                              value: 1,
                              icon: Icon(Icons.manage_accounts_outlined),
                              label: Text('Manage Users'),
                            ),
                            ButtonSegment(
                              value: 2,
                              icon: Icon(Icons.assessment_outlined),
                              label: Text('Reports'),
                            ),
                          ],
                          selected: {_selectedSection},
                          onSelectionChanged: (sel) =>
                              setState(() => _selectedSection = sel.first),
                        ),
                        const SizedBox(height: 18),
                        if (_selectedSection == 0)
                          _buildReviewControls(theme, colors)
                        else if (_selectedSection == 1)
                          _buildUserSummary(theme, colors)
                        else
                          _buildReportsHeader(theme, colors),
                      ],
                    ),
                  ),
                ),
                if (_selectedSection == 0)
                  _buildSuggestionReviewSliver(isWide, adminName)
                else if (_selectedSection == 1)
                  _buildUsersSliver(isWide)
                else
                  _buildReportsSliver(isWide),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildReviewControls(ThemeData theme, ColorScheme colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: const InputDecoration(
            hintText: 'Search suggestions to review...',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text('All (${widget.store.totalSuggestions})'),
              selected: _statusFilter == null,
              onSelected: (_) => setState(() => _statusFilter = null),
            ),
            ...IdeaStatus.values.map((status) {
              final count = widget.store.ideasByStatus(status).length;
              return ChoiceChip(
                label: Text('${status.label} ($count)'),
                avatar: Icon(status.icon, size: 16, color: status.color),
                selected: _statusFilter == status,
                onSelected: (_) => setState(() => _statusFilter = status),
              );
            }),
          ],
        ),
      ],
    );
  }

  Widget _buildSuggestionReviewSliver(bool isWide, String adminName) {
    final q = _searchQuery.trim().toLowerCase();
    final items = widget.store.ideasByStatus(_statusFilter).where((idea) {
      return q.isEmpty ||
          idea.title.toLowerCase().contains(q) ||
          idea.description.toLowerCase().contains(q) ||
          idea.author.toLowerCase().contains(q);
    }).toList();

    if (items.isEmpty) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(36),
          child: Center(child: Text('No suggestions match your filter.')),
        ),
      );
    }

    return SliverPadding(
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
          return _AdminSuggestionCard(
            idea: idea,
            onView: () => showIdeaDetailDialog(context, idea, widget.store),
            onApprove: () {
              widget.store.updateStatus(
                idea.id,
                IdeaStatus.approved,
                note: 'Approved by $adminName',
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Approved "${idea.title}"')),
              );
            },
            onUnderReview: () {
              widget.store.updateStatus(
                idea.id,
                IdeaStatus.underReview,
                note: 'Marked Under Review by $adminName',
              );
            },
            onReject: () {
              widget.store.updateStatus(
                idea.id,
                IdeaStatus.rejected,
                note: 'Rejected by $adminName',
              );
            },
            onEdit: () => showEditIdeaDialog(context, idea, widget.store),
            onDelete: () => confirmDeleteIdea(context, idea, widget.store),
          );
        },
      ),
    );
  }

  Widget _buildUserSummary(ThemeData theme, ColorScheme colors) {
    final users = widget.authService.allUsers;
    final admins = users.where((u) => u.role == UserRole.admin).length;
    final active = users.where((u) => u.isActive).length;
    final suspended = users.length - active;

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _UserStatPill(
          label: 'Total Users',
          value: '${users.length}',
          color: colors.primary,
        ),
        _UserStatPill(
          label: 'Admins',
          value: '$admins',
          color: const Color(0xFF8B5CF6),
        ),
        _UserStatPill(
          label: 'Active',
          value: '$active',
          color: const Color(0xFF10B981),
        ),
        _UserStatPill(
          label: 'Suspended',
          value: '$suspended',
          color: const Color(0xFFE11D48),
        ),
      ],
    );
  }

  Widget _buildUsersSliver(bool isWide) {
    final users = widget.authService.allUsers;
    final currentUserId = widget.authService.currentUser?.id;

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        isWide ? 32 : 20,
        4,
        isWide ? 32 : 20,
        32,
      ),
      sliver: SliverList.separated(
        itemCount: users.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final user = users[index];
          final isCurrentUser = user.id == currentUserId;
          final theme = Theme.of(context);
          final colors = theme.colorScheme;

          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 14,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        backgroundColor: colors.primaryContainer,
                        child: Text(
                          user.name.isNotEmpty
                              ? user.name[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            color: colors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                user.name,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (isCurrentUser) ...[
                                const SizedBox(width: 6),
                                Text(
                                  '(You)',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Text(
                            user.email,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: (user.role == UserRole.admin
                                  ? const Color(0xFF8B5CF6)
                                  : colors.secondary)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          user.role.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: user.role == UserRole.admin
                                ? const Color(0xFF8B5CF6)
                                : colors.secondary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: (user.isActive
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFFE11D48))
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          user.isActive ? 'Active' : 'Suspended',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: user.isActive
                                ? const Color(0xFF10B981)
                                : const Color(0xFFE11D48),
                          ),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () {
                          final nextRole = user.role == UserRole.admin
                              ? UserRole.member
                              : UserRole.admin;
                          widget.authService.updateUserRole(user.id, nextRole);
                        },
                        child: Text(
                          user.role == UserRole.admin
                              ? 'Make Member'
                              : 'Make Admin',
                        ),
                      ),
                      if (!isCurrentUser) ...[
                        OutlinedButton(
                          onPressed: () =>
                              widget.authService.toggleUserActive(user.id),
                          child: Text(user.isActive ? 'Suspend' : 'Activate'),
                        ),
                        IconButton(
                          tooltip: 'Remove user',
                          onPressed: () async {
                            final confirmed =
                                await FeedbackHelper.showConfirmDialog(
                              context,
                              title: 'Remove User?',
                              message:
                                  'Remove ${user.name} (${user.email}) from IdeaNest?',
                              confirmLabel: 'Remove',
                              isDestructive: true,
                            );
                            if (confirmed) {
                              await widget.authService.deleteUser(user.id);
                              if (context.mounted) {
                                FeedbackHelper.showSuccess(
                                  context,
                                  'Removed ${user.name}.',
                                );
                              }
                            }
                          },
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: colors.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildReportsHeader(ThemeData theme, ColorScheme colors) {
    final total = widget.store.totalSuggestions;
    final approvalRate = total == 0
        ? 0
        : ((widget.store.approvedCount / total) * 100).round();
    final totalComments = widget.store.allIdeas.fold<int>(
      0,
      (sum, idea) => sum + idea.comments.length,
    );

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _UserStatPill(
          label: 'Suggestions',
          value: '$total',
          color: colors.primary,
        ),
        _UserStatPill(
          label: 'Approval Rate',
          value: '$approvalRate%',
          color: const Color(0xFF10B981),
        ),
        _UserStatPill(
          label: 'Votes',
          value: '${widget.store.totalVotes}',
          color: const Color(0xFF0EA5E9),
        ),
        _UserStatPill(
          label: 'Comments',
          value: '$totalComments',
          color: const Color(0xFFF59E0B),
        ),
        _UserStatPill(
          label: 'Announcements',
          value: '${widget.announcementStore.announcements.length}',
          color: const Color(0xFF8B5CF6),
        ),
      ],
    );
  }

  Future<void> _exportReport({
    required String fileName,
    required String content,
    required String label,
  }) async {
    Clipboard.setData(ClipboardData(text: content));
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Row(
            children: [
              Icon(Icons.download_done_rounded,
                  color: Theme.of(dialogContext).colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(child: Text('$label Ready ($fileName)')),
            ],
          ),
          content: SizedBox(
            width: 520,
            height: 320,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Report copied to clipboard and ready for export:',
                  style: Theme.of(dialogContext).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(dialogContext)
                          .colorScheme
                          .surfaceContainerHighest
                          .withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        content,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: content));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Copied $fileName to clipboard!')),
                );
              },
              icon: const Icon(Icons.copy_rounded),
              label: const Text('Copy Again'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Done'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildReportsSliver(bool isWide) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SliverPadding(
      padding: EdgeInsets.fromLTRB(
        isWide ? 32 : 20,
        4,
        isWide ? 32 : 20,
        32,
      ),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Download Statistics & Reports',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Generate and export structured CSV suggestion data or a full community summary report.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: () {
                          final csv =
                              ReportService.generateSuggestionsCsv(widget.store);
                          _exportReport(
                            fileName: 'ideanest_suggestions_report.csv',
                            content: csv,
                            label: 'Suggestions CSV',
                          );
                        },
                        icon: const Icon(Icons.table_chart_outlined),
                        label: const Text('Download Suggestions CSV'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () {
                          final report = ReportService.generateCommunityReport(
                            ideaStore: widget.store,
                            authService: widget.authService,
                            announcementStore: widget.announcementStore,
                          );
                          _exportReport(
                            fileName: 'ideanest_community_report.md',
                            content: report,
                            label: 'Community Report',
                          );
                        },
                        icon: const Icon(Icons.summarize_outlined),
                        label: const Text('Download Community Report'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Category Statistics',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...IdeaCategory.values
                      .where((c) => c != IdeaCategory.all)
                      .map((cat) {
                    final catIdeas = widget.store.allIdeas
                        .where((i) => i.category == cat)
                        .toList();
                    final catVotes =
                        catIdeas.fold<int>(0, (sum, i) => sum + i.likes);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Icon(cat.icon, size: 18, color: cat.color),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              cat.label,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${catIdeas.length} ideas • $catVotes votes',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _AdminSuggestionCard extends StatelessWidget {
  const _AdminSuggestionCard({
    required this.idea,
    required this.onView,
    required this.onApprove,
    required this.onUnderReview,
    required this.onReject,
    required this.onEdit,
    required this.onDelete,
  });

  final Idea idea;
  final VoidCallback onView;
  final VoidCallback onApprove;
  final VoidCallback onUnderReview;
  final VoidCallback onReject;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: idea.category.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    idea.category.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: idea.category.color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: idea.status.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(idea.status.icon,
                          size: 13, color: idea.status.color),
                      const SizedBox(width: 4),
                      Text(
                        idea.status.label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: idea.status.color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'View details',
                  visualDensity: VisualDensity.compact,
                  onPressed: onView,
                  icon: const Icon(Icons.visibility_outlined, size: 19),
                ),
                IconButton(
                  tooltip: 'Edit',
                  visualDensity: VisualDensity.compact,
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 19),
                ),
                IconButton(
                  tooltip: 'Delete',
                  visualDensity: VisualDensity.compact,
                  onPressed: onDelete,
                  icon: Icon(Icons.delete_outline_rounded,
                      size: 19, color: colors.error),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              idea.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              idea.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: idea.status == IdeaStatus.approved
                      ? null
                      : onApprove,
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
                  label: const Text('Approve'),
                ),
                OutlinedButton.icon(
                  onPressed: idea.status == IdeaStatus.underReview
                      ? null
                      : onUnderReview,
                  icon: const Icon(Icons.rate_review_outlined, size: 17),
                  label: const Text('Under Review'),
                ),
                OutlinedButton.icon(
                  onPressed:
                      idea.status == IdeaStatus.rejected ? null : onReject,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.error,
                  ),
                  icon: const Icon(Icons.cancel_outlined, size: 17),
                  label: const Text('Reject'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _UserStatPill extends StatelessWidget {
  const _UserStatPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
