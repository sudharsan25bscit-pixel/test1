import 'package:material_ui/material_ui.dart';

import '../services/idea_store.dart';
import '../services/notification_store.dart';
import 'idea_dialogs.dart';

Future<void> showNotificationsDialog(
  BuildContext context,
  NotificationStore notificationStore,
  IdeaStore ideaStore,
) {
  NotificationType? filter;

  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          return ListenableBuilder(
            listenable: notificationStore,
            builder: (context, _) {
              final theme = Theme.of(context);
              final colors = theme.colorScheme;
              final items = notificationStore.notifications.where((n) {
                return filter == null || n.type == filter;
              }).toList();

              return AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                title: Row(
                  children: [
                    Icon(Icons.notifications_active_rounded,
                        color: colors.primary),
                    const SizedBox(width: 10),
                    const Expanded(child: Text('Notifications')),
                    if (notificationStore.unreadCount > 0)
                      TextButton(
                        onPressed: notificationStore.markAllAsRead,
                        child: const Text('Mark all read'),
                      ),
                  ],
                ),
                content: SizedBox(
                  width: 480,
                  height: 400,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: Text(
                                'All (${notificationStore.notifications.length})',
                              ),
                              selected: filter == null,
                              onSelected: (_) => setState(() => filter = null),
                            ),
                            const SizedBox(width: 8),
                            ...NotificationType.values.map((t) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(t.label),
                                  avatar: Icon(t.icon, size: 15, color: t.color),
                                  selected: filter == t,
                                  onSelected: (_) => setState(() => filter = t),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: items.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.notifications_none_rounded,
                                      size: 48,
                                      color: colors.onSurfaceVariant
                                          .withValues(alpha: 0.5),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'No notifications yet',
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.separated(
                                itemCount: items.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final n = items[index];
                                  return Card(
                                    color: n.isRead
                                        ? null
                                        : colors.primaryContainer
                                            .withValues(alpha: 0.25),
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
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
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
                                        notificationStore.markAsRead(n.id);
                                        if (n.ideaId != null) {
                                          final match = ideaStore.allIdeas
                                              .where((i) => i.id == n.ideaId)
                                              .toList();
                                          if (match.isNotEmpty) {
                                            Navigator.of(dialogContext).pop();
                                            showIdeaDetailDialog(
                                              context,
                                              match.first,
                                              ideaStore,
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
                  ),
                ),
                actions: [
                  if (notificationStore.notifications.isNotEmpty)
                    TextButton(
                      onPressed: notificationStore.clearAll,
                      child: const Text('Clear All'),
                    ),
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    child: const Text('Close'),
                  ),
                ],
              );
            },
          );
        },
      );
    },
  );
}
