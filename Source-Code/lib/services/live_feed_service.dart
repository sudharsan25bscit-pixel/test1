import 'dart:async';

import 'package:material_ui/material_ui.dart';

enum LiveUpdateKind {
  submission('Submitted', Icons.move_to_inbox_rounded, Color(0xFF4F46E5)),
  progress('In Progress', Icons.sync_rounded, Color(0xFF0EA5E9)),
  decisionApproved('Approved', Icons.check_circle_rounded, Color(0xFF10B981)),
  decisionRejected('Rejected', Icons.cancel_rounded, Color(0xFFE11D48)),
  announcement('Announcement', Icons.campaign_rounded, Color(0xFFF59E0B)),
  discussion('Discussion', Icons.chat_bubble_rounded, Color(0xFF8B5CF6));

  const LiveUpdateKind(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

class LiveUpdateEvent {
  LiveUpdateEvent({
    required this.id,
    required this.title,
    required this.message,
    required this.kind,
    required this.timestamp,
    this.ideaId,
  });

  final String id;
  final String title;
  final String message;
  final LiveUpdateKind kind;
  final DateTime timestamp;
  final String? ideaId;
}

class LiveFeedService extends ChangeNotifier {
  final StreamController<LiveUpdateEvent> _controller =
      StreamController<LiveUpdateEvent>.broadcast();

  final List<LiveUpdateEvent> _events = [
    LiveUpdateEvent(
      id: 'live-init-1',
      title: 'Admin Decision',
      message: '"Solar-Powered Micro Study Pods" was approved by review panel.',
      kind: LiveUpdateKind.decisionApproved,
      timestamp: DateTime.now().subtract(const Duration(minutes: 12)),
      ideaId: '1',
    ),
    LiveUpdateEvent(
      id: 'live-init-2',
      title: 'Progress Update',
      message: '"Offline Mesh Notes for Field Teams" is now Under Review.',
      kind: LiveUpdateKind.progress,
      timestamp: DateTime.now().subtract(const Duration(minutes: 28)),
      ideaId: '4',
    ),
  ];

  Stream<LiveUpdateEvent> get stream => _controller.stream;
  List<LiveUpdateEvent> get recentEvents => List.unmodifiable(_events);
  LiveUpdateEvent? get latestEvent => _events.isEmpty ? null : _events.first;

  void publish({
    required String title,
    required String message,
    required LiveUpdateKind kind,
    String? ideaId,
  }) {
    final event = LiveUpdateEvent(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      message: message,
      kind: kind,
      timestamp: DateTime.now(),
      ideaId: ideaId,
    );
    _events.insert(0, event);
    if (_events.length > 25) {
      _events.removeLast();
    }
    if (!_controller.isClosed) {
      _controller.add(event);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }
}
