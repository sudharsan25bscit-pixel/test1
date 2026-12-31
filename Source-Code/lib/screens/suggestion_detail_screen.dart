import 'package:material_ui/material_ui.dart';

import '../models/idea.dart';
import '../services/idea_store.dart';
import '../widgets/idea_dialogs.dart';

class SuggestionDetailScreen extends StatefulWidget {
  const SuggestionDetailScreen({
    super.key,
    required this.ideaId,
    required this.store,
  });

  final String ideaId;
  final IdeaStore store;

  @override
  State<SuggestionDetailScreen> createState() => _SuggestionDetailScreenState();
}

class _SuggestionDetailScreenState extends State<SuggestionDetailScreen> {
  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  void _postComment(Idea idea) {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    widget.store.addComment(ideaId: idea.id, message: text);
    _commentController.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final matches =
            widget.store.allIdeas.where((i) => i.id == widget.ideaId).toList();
        if (matches.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Suggestion Details')),
            body: const Center(
              child: Text('This suggestion is no longer available.'),
            ),
          );
        }

        final idea = matches.first;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Suggestion Details'),
            actions: [
              IconButton(
                tooltip: idea.isBookmarked ? 'Remove bookmark' : 'Save idea',
                onPressed: () => widget.store.toggleBookmark(idea.id),
                icon: Icon(
                  idea.isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                ),
              ),
              IconButton(
                tooltip: 'Edit suggestion',
                onPressed: () =>
                    showEditIdeaDialog(context, idea, widget.store),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete suggestion',
                onPressed: () async {
                  final deleted =
                      await confirmDeleteIdea(context, idea, widget.store);
                  if (deleted && context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
                icon: Icon(Icons.delete_outline_rounded, color: colors.error),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 900;
              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isWide ? 32 : 18,
                  vertical: 20,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: isWide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 6,
                                child: Column(
                                  children: [
                                    _buildOverviewCard(theme, colors, idea),
                                    const SizedBox(height: 18),
                                    _buildCommentsCard(theme, colors, idea),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 22),
                              Expanded(
                                flex: 4,
                                child: _buildTrackingCard(theme, colors, idea),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              _buildOverviewCard(theme, colors, idea),
                              const SizedBox(height: 16),
                              _buildTrackingCard(theme, colors, idea),
                              const SizedBox(height: 16),
                              _buildCommentsCard(theme, colors, idea),
                            ],
                          ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildOverviewCard(ThemeData theme, ColorScheme colors, Idea idea) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: idea.category.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(idea.category.icon,
                          size: 16, color: idea.category.color),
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
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: idea.status.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(idea.status.icon,
                          size: 16, color: idea.status.color),
                      const SizedBox(width: 6),
                      Text(
                        idea.status.label,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: idea.status.color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              idea.title,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: colors.primaryContainer,
                  child: Text(
                    idea.author.isNotEmpty
                        ? idea.author[0].toUpperCase()
                        : '?',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Submitted by ${idea.author} • ${_formatDate(idea.createdAt)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              idea.description,
              style: theme.textTheme.bodyLarge?.copyWith(
                height: 1.55,
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: idea.tags.map((t) => Chip(label: Text('#$t'))).toList(),
            ),
            const SizedBox(height: 20),
            Divider(
              height: 1,
              color: colors.outlineVariant.withValues(alpha: 0.45),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => widget.store.toggleLike(idea.id),
                  icon: Icon(
                    idea.isLiked
                        ? Icons.thumb_up_rounded
                        : Icons.thumb_up_outlined,
                  ),
                  label: Text(
                    idea.isLiked
                        ? 'Upvoted (${idea.likes} votes)'
                        : 'Upvote (${idea.likes} votes)',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => widget.store.toggleBookmark(idea.id),
                  icon: Icon(
                    idea.isBookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                  ),
                  label: Text(idea.isBookmarked ? 'Saved' : 'Save Idea'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackingCard(ThemeData theme, ColorScheme colors, Idea idea) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tracking Status',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: IdeaStatus.values.map((s) {
                return ChoiceChip(
                  selected: idea.status == s,
                  label: Text(s.label),
                  avatar: Icon(s.icon, size: 15, color: s.color),
                  onSelected: (_) => widget.store.updateStatus(idea.id, s),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            Text(
              'Status Timeline',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            ...idea.statusHistory.reversed.map((event) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(event.status.icon,
                        size: 16, color: event.status.color),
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
          ],
        ),
      ),
    );
  }

  Widget _buildCommentsCard(ThemeData theme, ColorScheme colors, Idea idea) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Comments & Feedback (${idea.comments.length})',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            if (idea.comments.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  'No comments yet. Be the first to share feedback!',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              )
            else
              ...idea.comments.map((comment) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color:
                        colors.surfaceContainerHighest.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: colors.primaryContainer,
                        child: Text(
                          comment.author.isNotEmpty
                              ? comment.author[0].toUpperCase()
                              : '?',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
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
                    controller: _commentController,
                    onSubmitted: (_) => _postComment(idea),
                    decoration: const InputDecoration(
                      hintText: 'Add a comment or feedback...',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Post comment',
                  onPressed: () => _postComment(idea),
                  icon: const Icon(Icons.send_rounded, size: 18),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
