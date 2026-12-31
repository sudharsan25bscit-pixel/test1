import 'package:material_ui/material_ui.dart';

import 'app_database.dart';
import 'live_feed_service.dart';
import 'notification_store.dart';

enum AnnouncementType {
  update('Community Update', Icons.campaign_rounded, Color(0xFF4F46E5)),
  event('Event', Icons.event_rounded, Color(0xFF0EA5E9)),
  important('Important', Icons.priority_high_rounded, Color(0xFFF59E0B));

  const AnnouncementType(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

class Announcement {
  Announcement({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.author,
    required this.createdAt,
    this.eventDate,
    this.isPinned = false,
  });

  final String id;
  final String title;
  final String message;
  final AnnouncementType type;
  final String author;
  final DateTime createdAt;
  final String? eventDate;
  bool isPinned;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'message': message,
        'type': type.name,
        'author': author,
        'createdAt': createdAt.toIso8601String(),
        'eventDate': eventDate,
        'isPinned': isPinned,
      };

  factory Announcement.fromJson(Map<String, dynamic> json) {
    return Announcement(
      id: json['id'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      type: AnnouncementType.values.firstWhere(
        (t) => t.name == json['type'],
        orElse: () => AnnouncementType.update,
      ),
      author: json['author'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      eventDate: json['eventDate'] as String?,
      isPinned: (json['isPinned'] as bool?) ?? false,
    );
  }
}

class AnnouncementStore extends ChangeNotifier {
  static const String _collectionKey = 'ideanest_db_announcements_v1';

  AnnouncementStore({this.notificationStore, this.liveFeed});

  final NotificationStore? notificationStore;
  final LiveFeedService? liveFeed;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    final stored = await AppDatabase.loadCollection(_collectionKey);
    if (stored != null && stored.isNotEmpty) {
      _announcements
        ..clear()
        ..addAll(stored.map(Announcement.fromJson));
      notifyListeners();
    } else {
      await _persist();
    }
  }

  Future<void> _persist() => AppDatabase.saveCollection(
        _collectionKey,
        _announcements.map((a) => a.toJson()).toList(),
      );

  final List<Announcement> _announcements = [
    Announcement(
      id: 'a1',
      title: 'Spring Community Innovation Showcase',
      message:
          'Top-voted suggestions from Education, Environment, and Technology will be presented live to the review committee.',
      type: AnnouncementType.event,
      author: 'IdeaNest Admin',
      createdAt: DateTime.now().subtract(const Duration(hours: 5)),
      eventDate: 'Next Friday • 4:00 PM',
      isPinned: true,
    ),
    Announcement(
      id: 'a2',
      title: 'Updated Review Cycle & Tracking Statuses',
      message:
          'All new suggestions now move through Pending, Under Review, Approved, or Rejected with full timeline visibility.',
      type: AnnouncementType.important,
      author: 'IdeaNest Admin',
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
    Announcement(
      id: 'a3',
      title: 'Community Voting Guidelines',
      message:
          'Remember to upvote practical, high-impact ideas to help prioritize upcoming campus and neighborhood projects.',
      type: AnnouncementType.update,
      author: 'IdeaNest Admin',
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
    ),
  ];

  List<Announcement> get announcements {
    final sorted = List<Announcement>.from(_announcements);
    sorted.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    return List.unmodifiable(sorted);
  }

  void addAnnouncement({
    required String title,
    required String message,
    required AnnouncementType type,
    required String author,
    String? eventDate,
    bool isPinned = false,
  }) {
    final trimmedTitle = title.trim();
    _announcements.insert(
      0,
      Announcement(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: trimmedTitle,
        message: message.trim(),
        type: type,
        author: author,
        createdAt: DateTime.now(),
        eventDate:
            (eventDate != null && eventDate.trim().isNotEmpty) ? eventDate.trim() : null,
        isPinned: isPinned,
      ),
    );
    notificationStore?.addNotification(
      title: 'New ${type.label}',
      message: trimmedTitle,
      type: NotificationType.update,
    );
    liveFeed?.publish(
      title: 'Admin Announcement',
      message: trimmedTitle,
      kind: LiveUpdateKind.announcement,
    );
    _persist();
    notifyListeners();
  }

  void togglePin(String id) {
    final index = _announcements.indexWhere((a) => a.id == id);
    if (index == -1) return;
    _announcements[index].isPinned = !_announcements[index].isPinned;
    _persist();
    notifyListeners();
  }

  void deleteAnnouncement(String id) {
    final before = _announcements.length;
    _announcements.removeWhere((a) => a.id == id);
    if (_announcements.length != before) {
      _persist();
      notifyListeners();
    }
  }
}
