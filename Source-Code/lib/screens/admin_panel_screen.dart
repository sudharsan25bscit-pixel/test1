import 'package:material_ui/material_ui.dart';

import '../models/idea.dart';
import '../services/auth_service.dart';
import '../services/idea_store.dart';
import '../widgets/idea_dialogs.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({
    super.key,
    required this.store,
    required this.authService,
  });

  final IdeaStore store;
  final AuthService authService;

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
      listenable: Listenable.merge([widget.store, widget.authService]),
      builder: (context, _) {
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
                          ],
                          selected: {_selectedSection},
                          onSelectionChanged: (sel) =>
                              setState(() => _selectedSection = sel.first),
                        ),
                        const SizedBox(height: 18),
                        if (_selectedSection == 0)
                          _buildReviewControls(theme, colors)
                        else
                          _buildUserSummary(theme, colors),
                      ],
                    ),
                  ),
                ),
                if (_selectedSection == 0)
                  _buildSuggestionReviewSliver(isWide, adminName)
                else
                  _buildUsersSliver(isWide),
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
                          onPressed: () =>
                              widget.authService.deleteUser(user.id),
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
