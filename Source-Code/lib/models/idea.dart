import 'package:material_ui/material_ui.dart';

enum IdeaCategory {
  all('All', Icons.auto_awesome_rounded, Color(0xFF4F46E5)),
  education('Education', Icons.school_rounded, Color(0xFF8B5CF6)),
  environment('Environment', Icons.eco_rounded, Color(0xFF10B981)),
  technology('Technology', Icons.memory_rounded, Color(0xFF0EA5E9)),
  communityDevelopment(
      'Community Development', Icons.groups_rounded, Color(0xFFF97316)),
  design('Design', Icons.palette_rounded, Color(0xFFEC4899)),
  productivity('Productivity', Icons.bolt_rounded, Color(0xFFF59E0B));

  const IdeaCategory(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

enum IdeaStatus {
  pending('Pending', Icons.hourglass_top_rounded, Color(0xFFF59E0B)),
  underReview('Under Review', Icons.rate_review_rounded, Color(0xFF0EA5E9)),
  approved('Approved', Icons.check_circle_rounded, Color(0xFF10B981)),
  rejected('Rejected', Icons.cancel_rounded, Color(0xFFE11D48));

  const IdeaStatus(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

enum IdeaDateFilter {
  allTime('All Time'),
  today('Today'),
  last7Days('Last 7 Days'),
  last30Days('Last 30 Days');

  const IdeaDateFilter(this.label);

  final String label;

  bool matches(DateTime date, [DateTime? reference]) {
    final now = reference ?? DateTime.now();
    switch (this) {
      case IdeaDateFilter.allTime:
        return true;
      case IdeaDateFilter.today:
        return date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
      case IdeaDateFilter.last7Days:
        return !date.isBefore(now.subtract(const Duration(days: 7)));
      case IdeaDateFilter.last30Days:
        return !date.isBefore(now.subtract(const Duration(days: 30)));
    }
  }
}

class StatusEvent {
  StatusEvent({
    required this.status,
    required this.timestamp,
    this.note,
  });

  final IdeaStatus status;
  final DateTime timestamp;
  final String? note;

  Map<String, dynamic> toJson() => {
        'status': status.name,
        'timestamp': timestamp.toIso8601String(),
        'note': note,
      };

  factory StatusEvent.fromJson(Map<String, dynamic> json) {
    return StatusEvent(
      status: IdeaStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => IdeaStatus.pending,
      ),
      timestamp: DateTime.parse(json['timestamp'] as String),
      note: json['note'] as String?,
    );
  }
}

class IdeaComment {
  IdeaComment({
    required this.id,
    required this.author,
    required this.message,
    required this.createdAt,
  });

  final String id;
  final String author;
  final String message;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'author': author,
        'message': message,
        'createdAt': createdAt.toIso8601String(),
      };

  factory IdeaComment.fromJson(Map<String, dynamic> json) {
    return IdeaComment(
      id: json['id'] as String,
      author: json['author'] as String,
      message: json['message'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

class Idea {
  Idea({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.tags,
    required this.author,
    required this.createdAt,
    this.status = IdeaStatus.pending,
    this.likes = 0,
    this.isLiked = false,
    this.isBookmarked = false,
    Set<String>? upvotedBy,
    List<StatusEvent>? statusHistory,
    List<IdeaComment>? comments,
  })  : upvotedBy = upvotedBy ?? {},
        comments = comments ?? [],
        statusHistory = statusHistory ??
            [
              StatusEvent(
                status: status,
                timestamp: createdAt,
                note: 'Submitted to IdeaNest',
              ),
            ];

  final String id;
  String title;
  String description;
  IdeaCategory category;
  List<String> tags;
  final String author;
  final DateTime createdAt;
  IdeaStatus status;
  int likes;
  bool isLiked;
  bool isBookmarked;
  final Set<String> upvotedBy;
  final List<StatusEvent> statusHistory;
  final List<IdeaComment> comments;

  bool hasUpvoted(String userId) => upvotedBy.contains(userId) || isLiked;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category.name,
        'tags': tags,
        'author': author,
        'createdAt': createdAt.toIso8601String(),
        'status': status.name,
        'likes': likes,
        'isLiked': isLiked,
        'isBookmarked': isBookmarked,
        'upvotedBy': upvotedBy.toList(),
        'statusHistory': statusHistory.map((e) => e.toJson()).toList(),
        'comments': comments.map((c) => c.toJson()).toList(),
      };

  factory Idea.fromJson(Map<String, dynamic> json) {
    return Idea(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      category: IdeaCategory.values.firstWhere(
        (c) => c.name == json['category'],
        orElse: () => IdeaCategory.technology,
      ),
      tags: (json['tags'] as List<dynamic>).cast<String>(),
      author: json['author'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      status: IdeaStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => IdeaStatus.pending,
      ),
      likes: (json['likes'] as int?) ?? 0,
      isLiked: (json['isLiked'] as bool?) ?? false,
      isBookmarked: (json['isBookmarked'] as bool?) ?? false,
      upvotedBy:
          ((json['upvotedBy'] as List<dynamic>?) ?? []).cast<String>().toSet(),
      statusHistory: ((json['statusHistory'] as List<dynamic>?) ?? [])
          .map((e) => StatusEvent.fromJson(e as Map<String, dynamic>))
          .toList(),
      comments: ((json['comments'] as List<dynamic>?) ?? [])
          .map((c) => IdeaComment.fromJson(c as Map<String, dynamic>))
          .toList(),
    );
  }
}
