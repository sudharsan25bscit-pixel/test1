import 'package:material_ui/material_ui.dart';

enum NotificationType {
  submission('Submission', Icons.move_to_inbox_rounded, Color(0xFF4F46E5)),
  approval('Approval', Icons.check_circle_rounded, Color(0xFF10B981)),
  rejection('Rejection', Icons.cancel_rounded, Color(0xFFE11D48)),
  update('Update', Icons.update_rounded, Color(0xFF0EA5E9));

  const NotificationType(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

class AppNotification {
  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.createdAt,
    this.ideaId,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final DateTime createdAt;
  final String? ideaId;
  bool isRead;
}

class NotificationStore extends ChangeNotifier {
  final List<AppNotification> _notifications = [];

  List<AppNotification> get notifications => List.unmodifiable(_notifications);

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  void addNotification({
    required String title,
    required String message,
    required NotificationType type,
    String? ideaId,
  }) {
    _notifications.insert(
      0,
      AppNotification(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        message: message,
        type: type,
        createdAt: DateTime.now(),
        ideaId: ideaId,
      ),
    );
    notifyListeners();
  }

  void markAsRead(String id) {
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index == -1 || _notifications[index].isRead) return;
    _notifications[index].isRead = true;
    notifyListeners();
  }

  void markAllAsRead() {
    var changed = false;
    for (final n in _notifications) {
      if (!n.isRead) {
        n.isRead = true;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  void clearAll() {
    if (_notifications.isEmpty) return;
    _notifications.clear();
    notifyListeners();
  }
}
