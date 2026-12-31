import 'package:material_ui/material_ui.dart';

import '../models/idea.dart';
import '../services/idea_store.dart';

Future<void> showCreateIdeaDialog(
  BuildContext context,
  IdeaStore store, {
  String authorName = 'You',
}) async {
  final titleController = TextEditingController();
  final descController = TextEditingController();
  final tagsController = TextEditingController();
  IdeaCategory selectedCategory = IdeaCategory.tech;
  final formKey = GlobalKey<FormState>();

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          final colors = Theme.of(context).colorScheme;
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.lightbulb_rounded, color: colors.primary),
                ),
                const SizedBox(width: 12),
                const Text('Plant a New Idea'),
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
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Please enter a title' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: descController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          hintText: 'What problem does it solve and how does it work?',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Please enter a short description'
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
                            onSelected: (_) => setState(() => selectedCategory = category),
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
                  store.addIdea(
                    title: titleController.text,
                    description: descController.text,
                    category: selectedCategory,
                    tags: tags,
                    author: authorName,
                  );
                  Navigator.of(dialogContext).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Idea added to IdeaNest!')),
                  );
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Publish Idea'),
              ),
            ],
          );
        },
      );
    },
  );
}

void showIdeaDetailDialog(BuildContext context, Idea idea, IdeaStore store) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final theme = Theme.of(context);
          final colors = theme.colorScheme;
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: idea.category.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(idea.category.icon, size: 15, color: idea.category.color),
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
                const SizedBox(height: 12),
                Text(
                  idea.title,
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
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
                      children: idea.tags
                          .map((t) => Chip(label: Text('#$t')))
                          .toList(),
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
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                ),
                label: Text('${idea.likes} Likes'),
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
