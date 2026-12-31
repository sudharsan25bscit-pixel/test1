import 'package:flutter/foundation.dart';

import '../models/idea.dart';

class IdeaStore extends ChangeNotifier {
  final List<Idea> _ideas = [
    Idea(
      id: '1',
      title: 'Solar-Powered Micro Study Pods',
      description:
          'Modular, quiet outdoor study pods for campuses with solar charging, ambient lighting, and smart occupancy indicators.',
      category: IdeaCategory.sustainability,
      tags: ['Solar', 'Campus', 'Hardware'],
      author: 'Aarav M.',
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      likes: 42,
      isBookmarked: true,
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
      likes: 54,
      isBookmarked: true,
    ),
    Idea(
      id: '4',
      title: 'Offline Mesh Notes for Field Teams',
      description:
          'Peer-to-peer encrypted note sharing over Bluetooth/Wi-Fi Direct for hikers, researchers, and disaster-response teams.',
      category: IdeaCategory.tech,
      tags: ['Offline', 'Mesh', 'Privacy'],
      author: 'Nisha P.',
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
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
      likes: 61,
    ),
    Idea(
      id: '6',
      title: 'Zero-Waste Neighborhood Pantry Map',
      description:
          'Connect local bakeries, cafes, and neighbors to share surplus fresh food in real time before closing hours.',
      category: IdeaCategory.sustainability,
      tags: ['Community', 'Food', 'Impact'],
      author: 'Sofia L.',
      createdAt: DateTime.now().subtract(const Duration(days: 4)),
      likes: 48,
    ),
  ];

  IdeaCategory _selectedCategory = IdeaCategory.all;
  String _searchQuery = '';

  List<Idea> get allIdeas => List.unmodifiable(_ideas);

  IdeaCategory get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;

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

  void toggleLike(String id) {
    final index = _ideas.indexWhere((i) => i.id == id);
    if (index == -1) return;
    final idea = _ideas[index];
    idea.isLiked = !idea.isLiked;
    idea.likes += idea.isLiked ? 1 : -1;
    notifyListeners();
  }

  void toggleBookmark(String id) {
    final index = _ideas.indexWhere((i) => i.id == id);
    if (index == -1) return;
    _ideas[index].isBookmarked = !_ideas[index].isBookmarked;
    notifyListeners();
  }

  void addIdea({
    required String title,
    required String description,
    required IdeaCategory category,
    required List<String> tags,
    String author = 'You',
  }) {
    _ideas.insert(
      0,
      Idea(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title.trim(),
        description: description.trim(),
        category: category,
        tags: tags.isEmpty ? [category.label] : tags,
        author: author,
        createdAt: DateTime.now(),
        likes: 1,
        isLiked: true,
        isBookmarked: false,
      ),
    );
    notifyListeners();
  }
}
