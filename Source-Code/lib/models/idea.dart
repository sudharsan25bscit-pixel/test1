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
  approved('Approved', Icons.check_circle_rounded, Color(0xFF10B981)),
  rejected('Rejected', Icons.cancel_rounded, Color(0xFFE11D48));

  const IdeaStatus(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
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
  });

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
}
