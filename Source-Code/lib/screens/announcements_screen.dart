import 'package:material_ui/material_ui.dart';

import '../services/announcement_store.dart';
import '../services/auth_service.dart';
import '../widgets/feedback_helper.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({
    super.key,
    required this.store,
    required this.authService,
  });

  final AnnouncementStore store;
  final AuthService authService;

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  AnnouncementType? _filter;

  Future<void> _showCreateAnnouncementDialog(String adminName) async {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    final messageController = TextEditingController();
    final eventDateController = TextEditingController();
    AnnouncementType selectedType = AnnouncementType.update;
    bool isPinned = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: const Text('Publish Announcement'),
              content: SizedBox(
                width: 460,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextFormField(
                          controller: titleController,
                          decoration: const InputDecoration(
                            labelText: 'Announcement Title',
                            hintText: 'e.g. Monthly Town Hall & Pitch Night',
                          ),
                          validator: (v) => (v == null || v.trim().length < 3)
                              ? 'Enter at least 3 characters'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Type',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: AnnouncementType.values.map((t) {
                            return ChoiceChip(
                              selected: selectedType == t,
                              label: Text(t.label),
                              avatar: Icon(t.icon, size: 16, color: t.color),
                              onSelected: (_) =>
                                  setDialogState(() => selectedType = t),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: messageController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Message',
                            hintText:
                                'Share important community updates, guidelines, or event details...',
                          ),
                          validator: (v) => (v == null || v.trim().length < 10)
                              ? 'Enter at least 10 characters'
                              : null,
                        ),
                        if (selectedType == AnnouncementType.event) ...[
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: eventDateController,
                            decoration: const InputDecoration(
                              labelText: 'Event Date & Time (optional)',
                              hintText: 'e.g. Jan 15 • 5:30 PM',
                              prefixIcon: Icon(Icons.calendar_today_rounded),
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Pin to top'),
                          value: isPinned,
                          onChanged: (v) => setDialogState(() => isPinned = v),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    widget.store.addAnnouncement(
                      title: titleController.text,
                      message: messageController.text,
                      type: selectedType,
                      author: adminName,
                      eventDate: eventDateController.text,
                      isPinned: isPinned,
                    );
                    Navigator.of(dialogContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Announcement published!'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.campaign_rounded),
                  label: const Text('Publish'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: Listenable.merge([widget.store, widget.authService]),
      builder: (context, _) {
        final user = widget.authService.currentUser;
        final isAdmin = user?.role == UserRole.admin;
        final items = widget.store.announcements.where((a) {
          return _filter == null || a.type == _filter;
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
                                Icons.campaign_rounded,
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
                                    'Announcements',
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  Text(
                                    'Important community updates and upcoming events',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isAdmin)
                              FilledButton.icon(
                                onPressed: () => _showCreateAnnouncementDialog(
                                  user?.name ?? 'Admin',
                                ),
                                icon: const Icon(Icons.add_rounded),
                                label: const Text('New Announcement'),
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
                                  'All (${widget.store.announcements.length})'),
                              selected: _filter == null,
                              onSelected: (_) => setState(() => _filter = null),
                            ),
                            ...AnnouncementType.values.map((t) {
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
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(
                        child: Text('No announcements in this category yet.'),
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
                        final item = items[index];
                        return _AnnouncementCard(
                          announcement: item,
                          isAdmin: isAdmin,
                          onTogglePin: () => widget.store.togglePin(item.id),
                          onDelete: () async {
                            final confirmed =
                                await FeedbackHelper.showConfirmDialog(
                              context,
                              title: 'Delete Announcement?',
                              message:
                                  'Delete "${item.title}"? This cannot be undone.',
                              confirmLabel: 'Delete',
                              isDestructive: true,
                            );
                            if (confirmed) {
                              widget.store.deleteAnnouncement(item.id);
                              if (context.mounted) {
                                FeedbackHelper.showSuccess(
                                  context,
                                  'Announcement deleted.',
                                );
                              }
                            }
                          },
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

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({
    required this.announcement,
    required this.isAdmin,
    required this.onTogglePin,
    required this.onDelete,
  });

  final Announcement announcement;
  final bool isAdmin;
  final VoidCallback onTogglePin;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final type = announcement.type;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: announcement.isPinned
              ? colors.primary.withValues(alpha: 0.65)
              : colors.outlineVariant.withValues(alpha: 0.45),
          width: announcement.isPinned ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: type.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(type.icon, size: 14, color: type.color),
                      const SizedBox(width: 5),
                      Text(
                        type.label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: type.color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (announcement.isPinned) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.push_pin_rounded,
                            size: 13, color: colors.primary),
                        const SizedBox(width: 4),
                        Text(
                          'Pinned',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const Spacer(),
                if (isAdmin) ...[
                  IconButton(
                    tooltip: announcement.isPinned ? 'Unpin' : 'Pin to top',
                    visualDensity: VisualDensity.compact,
                    onPressed: onTogglePin,
                    icon: Icon(
                      announcement.isPinned
                          ? Icons.push_pin_rounded
                          : Icons.push_pin_outlined,
                      size: 19,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete announcement',
                    visualDensity: VisualDensity.compact,
                    onPressed: onDelete,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 19,
                      color: colors.error,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Text(
              announcement.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              announcement.message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            if (announcement.eventDate != null) ...[
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.calendar_today_rounded,
                        size: 14, color: colors.primary),
                    const SizedBox(width: 6),
                    Text(
                      announcement.eventDate!,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              'Posted by ${announcement.author}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
