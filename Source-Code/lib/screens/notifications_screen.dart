import 'package:material_ui/material_ui.dart';

import '../services/idea_store.dart';
import '../services/notification_store.dart';
import '../widgets/feedback_helper.dart';
import '../widgets/idea_dialogs.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.notificationStore,
    required this.ideaStore,
  });

  final NotificationStore notificationStore;
  final IdeaStore ideaStore;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  NotificationType? _filter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: widget.notificationStore,
      builder: (context, _) {
        final items = widget.notificationStore.notifications.where((n) {
          return _filter == null || n.type == _filter;
        }).toList();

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
                                Icons.notifications_active_rounded,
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
                                    'Notifications',
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    '${widget.notificationStore.unreadCount} unread updates',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (widget.notificationStore.unreadCount > 0)
                              TextButton.icon(
                                onPressed:
                                    widget.notificationStore.markAllAsRead,
                                icon: const Icon(Icons.done_all_rounded),
                                label: const Text('Mark all read'),
                              ),
                            if (widget.notificationStore.notifications.isNotEmpty)
                              TextButton.icon(
                                onPressed: () async {
                                  final confirmed =
                                      await FeedbackHelper.showConfirmDialog(
                                    context,
                                    title: 'Clear Notifications?',
                                    message:
                                        'Remove all notifications from your inbox?',
                                    confirmLabel: 'Clear All',
                                    isDestructive: true,
                                  );
                                  if (confirmed) {
                                    widget.notificationStore.clearAll();
                                    if (context.mounted) {
                                      FeedbackHelper.showSuccess(
                                        context,
                                        'Notifications cleared.',
                                      );
                                    }
                                  }
                                },
                                icon: const Icon(Icons.clear_all_rounded),
                                label: const Text('Clear'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              label: Text(
                                'All (${widget.notificationStore.notifications.length})',
                              ),
                              selected: _filter == null,
                              onSelected: (_) => setState(() => _filter = null),
                            ),
                            ...NotificationType.values.map((t) {
                              return ChoiceChip(
                                label: Text(t.label),
                                avatar: Icon(t.icon, size: 16, color: t.color),
                                selected: _filter == t,
                                onSelected: (_) => setState(() => _filter = t),
                              );
                            }),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (items.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.notifications_none_rounded,
                              size: 60,
                              color: colors.primary.withValues(alpha: 0.45),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'You are all caught up',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Updates about submissions, approvals, rejections, and comments appear here.',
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
                    sliver: SliverList.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final n = items[index];
                        return Card(
                          color: n.isRead
                              ? null
                              : colors.primaryContainer.withValues(alpha: 0.22),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  n.type.color.withValues(alpha: 0.14),
                              child: Icon(
                                n.type.icon,
                                color: n.type.color,
                                size: 20,
                              ),
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    n.title,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: n.isRead
                                          ? FontWeight.w600
                                          : FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (!n.isRead)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: colors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                            subtitle: Text(n.message),
                            onTap: () {
                              widget.notificationStore.markAsRead(n.id);
                              if (n.ideaId != null) {
                                final match = widget.ideaStore.allIdeas
                                    .where((i) => i.id == n.ideaId)
                                    .toList();
                                if (match.isNotEmpty) {
                                  showIdeaDetailDialog(
                                    context,
                                    match.first,
                                    widget.ideaStore,
                                  );
                                }
                              }
                            },
                          ),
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
