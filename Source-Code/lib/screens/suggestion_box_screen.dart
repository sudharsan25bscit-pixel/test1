import 'package:material_ui/material_ui.dart';

import '../models/idea.dart';
import '../services/idea_store.dart';
import '../services/input_validator.dart';
import '../widgets/feedback_helper.dart';
import '../widgets/idea_dialogs.dart';

class SuggestionBoxScreen extends StatefulWidget {
  const SuggestionBoxScreen({
    super.key,
    required this.store,
    this.authorName = 'Community Member',
    this.onViewDashboard,
  });

  final IdeaStore store;
  final String authorName;
  final VoidCallback? onViewDashboard;

  @override
  State<SuggestionBoxScreen> createState() => _SuggestionBoxScreenState();
}

class _SuggestionBoxScreenState extends State<SuggestionBoxScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _tagsController = TextEditingController();

  IdeaCategory _selectedCategory = IdeaCategory.technology;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _submitSuggestion() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      FeedbackHelper.showError(
        context,
        'Please fix the highlighted fields before submitting.',
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final tags = InputValidator.sanitizeTags(_tagsController.text);

      widget.store.addIdea(
        title: _titleController.text,
        description: _descriptionController.text,
        category: _selectedCategory,
        tags: tags,
        author: widget.authorName,
      );

      _titleController.clear();
      _descriptionController.clear();
      _tagsController.clear();
      setState(() => _selectedCategory = IdeaCategory.technology);

      FeedbackHelper.showSuccess(
        context,
        'Suggestion dropped into IdeaNest!',
        action: widget.onViewDashboard != null
            ? SnackBarAction(
                label: 'Dashboard',
                textColor: Colors.white,
                onPressed: widget.onViewDashboard!,
              )
            : null,
      );
    } catch (e) {
      FeedbackHelper.showError(context, 'Failed to submit suggestion.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final recentIdeas = widget.store.allIdeas.take(5).toList();

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isWide = width >= 960;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                isWide ? 32 : 20,
                22,
                isWide ? 32 : 20,
                32,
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
                          Icons.move_to_inbox_rounded,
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
                              'Digital Suggestion Box',
                              style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Submit community ideas with a title, description, and category',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 6,
                          child: _buildFormCard(theme, colors),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 5,
                          child: _buildRecentSubmissions(
                            context,
                            theme,
                            colors,
                            recentIdeas,
                          ),
                        ),
                      ],
                    )
                  else ...[
                    _buildFormCard(theme, colors),
                    const SizedBox(height: 22),
                    _buildRecentSubmissions(
                      context,
                      theme,
                      colors,
                      recentIdeas,
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFormCard(ThemeData theme, ColorScheme colors) {
    final categories =
        IdeaCategory.values.where((c) => c != IdeaCategory.all).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Share Your Idea',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Posting as ${widget.authorName}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Suggestion Title',
                  hintText: 'e.g. Community Solar Charging Bench',
                  prefixIcon: Icon(Icons.title_rounded),
                ),
                validator: InputValidator.validateTitle,
              ),
              const SizedBox(height: 16),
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
                children: categories.map((cat) {
                  final selected = _selectedCategory == cat;
                  return ChoiceChip(
                    selected: selected,
                    label: Text(cat.label),
                    avatar: Icon(
                      cat.icon,
                      size: 16,
                      color: selected ? colors.onPrimaryContainer : cat.color,
                    ),
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText:
                      'Describe your idea, who it helps, and how it could work...',
                  alignLabelWithHint: true,
                ),
                validator: InputValidator.validateDescription,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _tagsController,
                decoration: const InputDecoration(
                  labelText: 'Tags (optional, comma-separated)',
                  hintText: 'Campus, Green, Mobile',
                  prefixIcon: Icon(Icons.tag_rounded),
                ),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: _isSubmitting ? null : _submitSuggestion,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(
                  _isSubmitting ? 'Submitting...' : 'Submit Suggestion',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentSubmissions(
    BuildContext context,
    ThemeData theme,
    ColorScheme colors,
    List<Idea> recentIdeas,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Box Entries',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${widget.store.totalSuggestions} total',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final idea in recentIdeas) ...[
              InkWell(
                onTap: () => showIdeaDetailDialog(context, idea, widget.store),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: idea.category.color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          idea.category.icon,
                          size: 18,
                          color: idea.category.color,
                        ),
                      ),
                      const SizedBox(width: 12),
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
                            const SizedBox(height: 3),
                            Text(
                              idea.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${idea.category.label} • ${idea.author}',
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        idea.status.color.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    idea.status.label,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: idea.status.color,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit suggestion',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => showEditIdeaDialog(
                                    context,
                                    idea,
                                    widget.store,
                                  ),
                                  icon: const Icon(Icons.edit_outlined, size: 17),
                                ),
                                IconButton(
                                  tooltip: 'Delete suggestion',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => confirmDeleteIdea(
                                    context,
                                    idea,
                                    widget.store,
                                  ),
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 17,
                                    color: colors.error,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (idea != recentIdeas.last)
                Divider(
                  height: 1,
                  color: colors.outlineVariant.withValues(alpha: 0.4),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
