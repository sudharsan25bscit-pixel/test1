import 'package:material_ui/material_ui.dart';

import '../models/idea.dart';
import '../screens/suggestion_detail_screen.dart';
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
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SuggestionDetailScreen(
        ideaId: idea.id,
        store: store,
      ),
    ),
  );
}
