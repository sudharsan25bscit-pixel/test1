import 'package:material_ui/material_ui.dart';

import '../models/idea.dart';
import 'app_database.dart';
import 'input_validator.dart';
import 'live_feed_service.dart';
import 'notification_store.dart';

class IdeaStore extends ChangeNotifier {
  static const String _collectionKey = 'ideanest_db_suggestions_v1';

  IdeaStore({this.notificationStore, this.liveFeed});

  final NotificationStore? notificationStore;
  final LiveFeedService? liveFeed;
  String activeUserName = 'Community Member';
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    final stored = await AppDatabase.loadCollection(_collectionKey);
    if (stored != null && stored.isNotEmpty) {
      _ideas
        ..clear()
        ..addAll(stored.map(Idea.fromJson));
      notifyListeners();
    } else {
      await _persist();
    }
  }

  Future<void> _persist() => AppDatabase.saveCollection(
        _collectionKey,
        _ideas.map((i) => i.toJson()).toList(),
      );
  final List<Idea> _ideas = [
    Idea(
      id: '1',
      title: 'Solar-Powered Micro Study Pods',
      description:
          'Modular, quiet outdoor study pods for campuses with solar charging, ambient lighting, and smart occupancy indicators.',
      category: IdeaCategory.environment,
      tags: ['Solar', 'Campus', 'Hardware'],
      author: 'Aarav M.',
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      status: IdeaStatus.approved,
      likes: 42,
      isBookmarked: true,
      comments: [
        IdeaComment(
          id: 'c1',
          author: 'Maya K.',
          message: 'Love the solar charging idea—would be great near the library!',
          createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        ),
      ],
    ),
    Idea(
      id: '2',
      title: 'FocusFlow — Adaptive Pomodoro Companion',
      description:
          'A distraction-free workspace timer that adapts break lengths based on task complexity and gently summarizes completed sprints.',
      category: IdeaCategory.productivity,
      tags: ['Workflow', 'Focus', 'AI'],
      author: 'Maya K.',
      createdAt: DateTime.now().subtract(const Duration(hours: 8)),
      status: IdeaStatus.pending,
      likes: 37,
    ),
    Idea(
      id: '3',
      title: 'Gesture-Driven 3D UI Wireframer',
      description:
          'Sketch rough app layouts on a tablet and instantly convert them into interactive responsive Flutter component trees.',
      category: IdeaCategory.design,
      tags: ['UI/UX', 'Prototyping', 'Flutter'],
      author: 'Liam R.',
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      status: IdeaStatus.approved,
      likes: 54,
      isBookmarked: true,
    ),
    Idea(
      id: '4',
      title: 'Offline Mesh Notes for Field Teams',
      description:
          'Peer-to-peer encrypted note sharing over Bluetooth/Wi-Fi Direct for hikers, researchers, and disaster-response teams.',
      category: IdeaCategory.technology,
      tags: ['Offline', 'Mesh', 'Privacy'],
      author: 'Nisha P.',
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
      status: IdeaStatus.underReview,
      likes: 29,
    ),
    Idea(
      id: '5',
      title: 'Interactive Visual Algorithm Sandbox',
      description:
          'Step through sorting, graph traversal, and dynamic programming visually with live code edits and speed controls.',
      category: IdeaCategory.education,
      tags: ['CS', 'Visual', 'Learning'],
      author: 'Ethan T.',
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
      status: IdeaStatus.approved,
      likes: 61,
    ),
    Idea(
      id: '6',
      title: 'Zero-Waste Neighborhood Pantry Map',
      description:
          'Connect local bakeries, cafes, and neighbors to share surplus fresh food in real time before closing hours.',
      category: IdeaCategory.communityDevelopment,
      tags: ['Community', 'Food', 'Impact'],
      author: 'Sofia L.',
      createdAt: DateTime.now().subtract(const Duration(days: 4)),
      status: IdeaStatus.rejected,
      likes: 12,
    ),
  ];

  IdeaCategory _selectedCategory = IdeaCategory.all;
  String _searchQuery = '';

  List<Idea> get allIdeas => List.unmodifiable(_ideas);

  IdeaCategory get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;

  int get totalSuggestions => _ideas.length;
  int get pendingCount =>
      _ideas.where((i) => i.status == IdeaStatus.pending).length;
  int get underReviewCount =>
      _ideas.where((i) => i.status == IdeaStatus.underReview).length;
  int get approvedCount =>
      _ideas.where((i) => i.status == IdeaStatus.approved).length;
  int get rejectedCount =>
      _ideas.where((i) => i.status == IdeaStatus.rejected).length;

  List<Idea> ideasByStatus(IdeaStatus? status) {
    if (status == null) return allIdeas;
    return _ideas.where((i) => i.status == status).toList();
  }

  List<Idea> searchSuggestions({
    String query = '',
    IdeaCategory category = IdeaCategory.all,
    IdeaStatus? status,
    IdeaDateFilter dateFilter = IdeaDateFilter.allTime,
    DateTimeRange? customDateRange,
  }) {
    final q = query.trim().toLowerCase();
    return _ideas.where((idea) {
      final matchesQuery = q.isEmpty ||
          idea.title.toLowerCase().contains(q) ||
          idea.description.toLowerCase().contains(q) ||
          idea.tags.any((t) => t.toLowerCase().contains(q));
      final matchesCategory =
          category == IdeaCategory.all || idea.category == category;
      final matchesStatus = status == null || idea.status == status;
      final matchesDate = customDateRange != null
          ? !idea.createdAt.isBefore(customDateRange.start) &&
              !idea.createdAt.isAfter(
                customDateRange.end.add(const Duration(days: 1)),
              )
          : dateFilter.matches(idea.createdAt);
      return matchesQuery && matchesCategory && matchesStatus && matchesDate;
    }).toList();
  }

  List<Idea> get filteredIdeas {
    final q = _searchQuery.trim().toLowerCase();
    return _ideas.where((idea) {
      final matchesCategory =
          _selectedCategory == IdeaCategory.all || idea.category == _selectedCategory;
      final matchesQuery = q.isEmpty ||
          idea.title.toLowerCase().contains(q) ||
          idea.description.toLowerCase().contains(q) ||
          idea.tags.any((t) => t.toLowerCase().contains(q));
      return matchesCategory && matchesQuery;
    }).toList();
  }

  List<Idea> get savedIdeas =>
      _ideas.where((idea) => idea.isBookmarked).toList();

  int get totalLikes => _ideas.fold(0, (sum, item) => sum + item.likes);
  int get totalVotes => totalLikes;

  List<Idea> sortIdeas(List<Idea> list, {bool byMostVoted = false}) {
    final copy = List<Idea>.from(list);
    if (byMostVoted) {
      copy.sort((a, b) => b.likes.compareTo(a.likes));
    }
    return copy;
  }

  void setCategory(IdeaCategory category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void updateStatus(String id, IdeaStatus status, {String? note}) {
    final index = _ideas.indexWhere((i) => i.id == id);
    if (index == -1) return;
    if (_ideas[index].status == status) return;
    _ideas[index].status = status;
    _ideas[index].statusHistory.add(
          StatusEvent(
            status: status,
            timestamp: DateTime.now(),
            note: note ?? 'Moved to ${status.label}',
          ),
        );
    final idea = _ideas[index];
    final notifType = switch (status) {
      IdeaStatus.approved => NotificationType.approval,
      IdeaStatus.rejected => NotificationType.rejection,
      IdeaStatus.pending || IdeaStatus.underReview => NotificationType.update,
    };
    notificationStore?.addNotification(
      title: 'Suggestion ${status.label}',
      message: '"${idea.title}" is now ${status.label}.',
      type: notifType,
      ideaId: idea.id,
    );
    final liveKind = switch (status) {
      IdeaStatus.approved => LiveUpdateKind.decisionApproved,
      IdeaStatus.rejected => LiveUpdateKind.decisionRejected,
      IdeaStatus.pending || IdeaStatus.underReview => LiveUpdateKind.progress,
    };
    liveFeed?.publish(
      title: status == IdeaStatus.approved || status == IdeaStatus.rejected
          ? 'Admin Decision'
          : 'Progress Update',
      message: '"${idea.title}" is now ${status.label}.',
      kind: liveKind,
      ideaId: idea.id,
    );
    _persist();
    notifyListeners();
  }

  void updateIdea({
    required String id,
    required String title,
    required String description,
    required IdeaCategory category,
    required List<String> tags,
  }) {
    final index = _ideas.indexWhere((i) => i.id == id);
    if (index == -1) return;
    final idea = _ideas[index];
    idea.title = InputValidator.sanitize(title);
    idea.description = InputValidator.sanitize(description);
    idea.category = category;
    idea.tags = tags.isEmpty ? [category.label] : tags;
    notificationStore?.addNotification(
      title: 'Suggestion Updated',
      message: 'Changes to "${idea.title}" were saved.',
      type: NotificationType.update,
      ideaId: idea.id,
    );
    _persist();
    notifyListeners();
  }

  void deleteIdea(String id) {
    final initialLen = _ideas.length;
    _ideas.removeWhere((i) => i.id == id);
    if (_ideas.length != initialLen) {
      _persist();
      notifyListeners();
    }
  }

  void toggleLike(String id, {String userId = 'current_user'}) {
    final index = _ideas.indexWhere((i) => i.id == id);
    if (index == -1) return;
    final idea = _ideas[index];
    idea.isLiked = !idea.isLiked;
    if (idea.isLiked) {
      idea.upvotedBy.add(userId);
      idea.likes += 1;
    } else {
      idea.upvotedBy.remove(userId);
      idea.likes = (idea.likes - 1).clamp(0, 1 << 30);
    }
    _persist();
    notifyListeners();
  }

  void addComment({
    required String ideaId,
    required String message,
    String? author,
  }) {
    final trimmed = InputValidator.sanitize(message);
    if (trimmed.isEmpty) return;
    final index = _ideas.indexWhere((i) => i.id == ideaId);
    if (index == -1) return;
    final idea = _ideas[index];
    final commenter = author ?? activeUserName;
    idea.comments.add(
      IdeaComment(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        author: commenter,
        message: trimmed,
        createdAt: DateTime.now(),
      ),
    );
    notificationStore?.addNotification(
      title: 'New Comment',
      message: '$commenter commented on "${idea.title}".',
      type: NotificationType.update,
      ideaId: idea.id,
    );
    liveFeed?.publish(
      title: 'Discussion Update',
      message: '$commenter commented on "${idea.title}".',
      kind: LiveUpdateKind.discussion,
      ideaId: idea.id,
    );
    _persist();
    notifyListeners();
  }

  void toggleBookmark(String id) {
    final index = _ideas.indexWhere((i) => i.id == id);
    if (index == -1) return;
    _ideas[index].isBookmarked = !_ideas[index].isBookmarked;
    _persist();
    notifyListeners();
  }

  void addIdea({
    required String title,
    required String description,
    required IdeaCategory category,
    required List<String> tags,
    String author = 'You',
  }) {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final trimmedTitle = InputValidator.sanitize(title);
    _ideas.insert(
      0,
      Idea(
        id: id,
        title: trimmedTitle,
        description: InputValidator.sanitize(description),
        category: category,
        tags: tags.isEmpty ? [category.label] : tags,
        author: author,
        createdAt: DateTime.now(),
        status: IdeaStatus.pending,
        likes: 1,
        isLiked: true,
        isBookmarked: false,
      ),
    );
    notificationStore?.addNotification(
      title: 'Suggestion Submitted',
      message: '"$trimmedTitle" was submitted to IdeaNest.',
      type: NotificationType.submission,
      ideaId: id,
    );
    liveFeed?.publish(
      title: 'New Suggestion',
      message: '$author submitted "$trimmedTitle".',
      kind: LiveUpdateKind.submission,
      ideaId: id,
    );
    _persist();
    notifyListeners();
  }
}
