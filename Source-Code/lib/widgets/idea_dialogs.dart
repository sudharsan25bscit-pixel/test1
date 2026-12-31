import 'package:material_ui/material_ui.dart';

import '../models/idea.dart';
import '../services/idea_store.dart';

Future<void> showCreateIdeaDialog(
  BuildContext context,
  IdeaStore store, {
  String authorName = 'You',
}) {
  return _showIdeaFormDialog(
    context: context,
    store: store,
    authorName: authorName,
  );
}

Future<void> showEditIdeaDialog(
  BuildContext context,
  Idea idea,
  IdeaStore store,
) {
  return _showIdeaFormDialog(
    context: context,
    store: store,
    existingIdea: idea,
  );
}

Future<void> _showIdeaFormDialog({
  required BuildContext context,
  required IdeaStore store,
  Idea? existingIdea,
  String authorName = 'You',
}) async {
  final isEditing = existingIdea != null;
  final titleController = TextEditingController(text: existingIdea?.title ?? '');
  final descController =
      TextEditingController(text: existingIdea?.description ?? '');
  final tagsController =
      TextEditingController(text: existingIdea?.tags.join(', ') ?? '');
  IdeaCategory selectedCategory =
      existingIdea?.category ?? IdeaCategory.technology;
  final formKey = GlobalKey<FormState>();

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          final colors = Theme.of(context).colorScheme;
          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isEditing ? Icons.edit_rounded : Icons.lightbulb_rounded,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Text(isEditing ? 'Edit Suggestion' : 'Plant a New Idea'),
              ],
            ),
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
                          labelText: 'Idea Title',
                          hintText: 'e.g. Smart Campus Bike Share',
                        ),
                        validator: (v) => (v == null || v.trim().length < 3)
                            ? 'Please enter at least 3 characters'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: descController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          hintText:
                              'What problem does it solve and how does it work?',
                        ),
                        validator: (v) => (v == null || v.trim().length < 10)
                            ? 'Please enter at least 10 characters'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Category',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: IdeaCategory.values
                            .where((c) => c != IdeaCategory.all)
                            .map((category) {
                          final selected = selectedCategory == category;
                          return ChoiceChip(
                            label: Text(category.label),
                            avatar: Icon(category.icon, size: 16),
                            selected: selected,
                            onSelected: (_) =>
                                setState(() => selectedCategory = category),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: tagsController,
                        decoration: const InputDecoration(
                          labelText: 'Tags (comma separated)',
                          hintText: 'Mobile, AI, Green',
                        ),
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
                  final tags = tagsController.text
                      .split(',')
                      .map((e) => e.trim())
                      .where((e) => e.isNotEmpty)
                      .toList();
                  if (isEditing) {
                    store.updateIdea(
                      id: existingIdea.id,
                      title: titleController.text,
                      description: descController.text,
                      category: selectedCategory,
                      tags: tags,
                    );
                  } else {
                    store.addIdea(
                      title: titleController.text,
                      description: descController.text,
                      category: selectedCategory,
                      tags: tags,
                      author: authorName,
                    );
                  }
                  Navigator.of(dialogContext).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isEditing
                            ? 'Suggestion updated!'
                            : 'Idea added to IdeaNest!',
                      ),
                    ),
                  );
                },
                icon: Icon(isEditing ? Icons.save_rounded : Icons.add_rounded),
                label: Text(isEditing ? 'Save Changes' : 'Publish Idea'),
              ),
            ],
          );
        },
      );
    },
  );
}

Future<bool> confirmDeleteIdea(
  BuildContext context,
  Idea idea,
  IdeaStore store,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final colors = Theme.of(dialogContext).colorScheme;
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.delete_outline_rounded, color: colors.error),
            const SizedBox(width: 10),
            const Text('Delete Suggestion?'),
          ],
        ),
        content: Text(
          'Are you sure you want to delete "${idea.title}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );

  if (confirmed == true) {
    store.deleteIdea(idea.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted "${idea.title}"')),
      );
    }
    return true;
  }
  return false;
}

void showIdeaDetailDialog(BuildContext context, Idea idea, IdeaStore store) {
  final commentController = TextEditingController();

  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final theme = Theme.of(context);
          final colors = theme.colorScheme;
          return AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: idea.category.color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(idea.category.icon,
                              size: 15, color: idea.category.color),
                          const SizedBox(width: 6),
                          Text(
                            idea.category.label,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: idea.category.color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Edit suggestion',
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        showEditIdeaDialog(context, idea, store);
                      },
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Delete suggestion',
                      onPressed: () async {
                        final deleted =
                            await confirmDeleteIdea(dialogContext, idea, store);
                        if (deleted && dialogContext.mounted) {
                          Navigator.of(dialogContext).pop();
                        }
                      },
                      icon: Icon(Icons.delete_outline_rounded,
                          color: colors.error),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  idea.title,
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            content: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      idea.description,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children:
                          idea.tags.map((t) => Chip(label: Text('#$t'))).toList(),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(idea.status.icon,
                            size: 18, color: idea.status.color),
                        const SizedBox(width: 6),
                        Text(
                          '${idea.status.label} • Created by ${idea.author}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Tracking Status',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: IdeaStatus.values.map((s) {
                        final selected = idea.status == s;
                        return ChoiceChip(
                          selected: selected,
                          label: Text(s.label),
                          avatar: Icon(s.icon, size: 15, color: s.color),
                          onSelected: (_) => store.updateStatus(idea.id, s),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Status Timeline',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...idea.statusHistory.reversed.map((event) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Icon(event.status.icon,
                                size: 15, color: event.status.color),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${event.status.label} — ${event.note ?? 'Updated'}',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                    Divider(
                      height: 1,
                      color: colors.outlineVariant.withValues(alpha: 0.45),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Comments & Feedback (${idea.comments.length})',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (idea.comments.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          'No comments yet. Share your feedback below!',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      ...idea.comments.map((comment) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerHighest
                                .withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                comment.author,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                comment.message,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        );
                      }),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: commentController,
                            decoration: const InputDecoration(
                              hintText: 'Add a comment or feedback...',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          tooltip: 'Post comment',
                          onPressed: () {
                            if (commentController.text.trim().isEmpty) return;
                            store.addComment(
                              ideaId: idea.id,
                              message: commentController.text,
                            );
                            commentController.clear();
                          },
                          icon: const Icon(Icons.send_rounded, size: 18),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton.icon(
                onPressed: () => store.toggleBookmark(idea.id),
                icon: Icon(
                  idea.isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                ),
                label: Text(idea.isBookmarked ? 'Saved' : 'Save'),
              ),
              FilledButton.tonalIcon(
                onPressed: () => store.toggleLike(idea.id),
                icon: Icon(
                  idea.isLiked
                      ? Icons.thumb_up_rounded
                      : Icons.thumb_up_outlined,
                ),
                label: Text(
                  idea.isLiked
                      ? 'Upvoted (${idea.likes})'
                      : 'Upvote (${idea.likes})',
                ),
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
}
