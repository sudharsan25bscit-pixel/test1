import '../models/idea.dart';
import 'announcement_store.dart';
import 'auth_service.dart';
import 'idea_store.dart';

class ReportService {
  static String generateSuggestionsCsv(IdeaStore store) {
    final buffer = StringBuffer();
    buffer.writeln(
      'ID,Title,Category,Status,Author,Votes,Comments,Bookmarked,CreatedAt,Description',
    );
    for (final idea in store.allIdeas) {
      buffer.writeln([
        _csvEscape(idea.id),
        _csvEscape(idea.title),
        _csvEscape(idea.category.label),
        _csvEscape(idea.status.label),
        _csvEscape(idea.author),
        '${idea.likes}',
        '${idea.comments.length}',
        idea.isBookmarked ? 'Yes' : 'No',
        _csvEscape(idea.createdAt.toIso8601String()),
        _csvEscape(idea.description),
      ].join(','));
    }
    return buffer.toString();
  }

  static String generateCommunityReport({
    required IdeaStore ideaStore,
    required AuthService authService,
    required AnnouncementStore announcementStore,
  }) {
    final users = authService.allUsers;
    final admins = users.where((u) => u.role == UserRole.admin).length;
    final activeUsers = users.where((u) => u.isActive).length;
    final suspendedUsers = users.length - activeUsers;
    final totalComments = ideaStore.allIdeas.fold<int>(
      0,
      (sum, idea) => sum + idea.comments.length,
    );

    final buffer = StringBuffer();
    buffer.writeln('# IdeaNest Community & Suggestions Report');
    buffer.writeln('Generated: ${DateTime.now().toIso8601String()}');
    buffer.writeln();
    buffer.writeln('## Suggestions Statistics');
    buffer.writeln('- Total Suggestions: ${ideaStore.totalSuggestions}');
    buffer.writeln('- Pending Ideas: ${ideaStore.pendingCount}');
    buffer.writeln('- Under Review: ${ideaStore.underReviewCount}');
    buffer.writeln('- Approved Suggestions: ${ideaStore.approvedCount}');
    buffer.writeln('- Rejected Suggestions: ${ideaStore.rejectedCount}');
    buffer.writeln('- Total Community Votes: ${ideaStore.totalVotes}');
    buffer.writeln('- Total Comments & Feedback: $totalComments');
    buffer.writeln();
    buffer.writeln('## Category Breakdown');
    for (final cat
        in IdeaCategory.values.where((c) => c != IdeaCategory.all)) {
      final catIdeas =
          ideaStore.allIdeas.where((i) => i.category == cat).toList();
      final catVotes = catIdeas.fold<int>(0, (s, i) => s + i.likes);
      buffer.writeln(
        '- ${cat.label}: ${catIdeas.length} suggestions ($catVotes votes)',
      );
    }
    buffer.writeln();
    buffer.writeln('## Top Voted Suggestions');
    final top = ideaStore.sortIdeas(ideaStore.allIdeas, byMostVoted: true).take(5);
    for (final idea in top) {
      buffer.writeln(
        '- ${idea.title} [${idea.status.label}] — ${idea.likes} votes (${idea.category.label})',
      );
    }
    buffer.writeln();
    buffer.writeln('## Community & Administration');
    buffer.writeln('- Total Registered Users: ${users.length}');
    buffer.writeln('- Administrators: $admins');
    buffer.writeln('- Active Members: $activeUsers');
    buffer.writeln('- Suspended Accounts: $suspendedUsers');
    buffer.writeln('- Published Announcements: ${announcementStore.announcements.length}');

    return buffer.toString();
  }

  static String _csvEscape(String value) {
    final sanitized = value.replaceAll('"', '""').replaceAll('\n', ' ');
    return '"$sanitized"';
  }
}
