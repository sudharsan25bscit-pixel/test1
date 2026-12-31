import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/idea.dart';
import 'package:rainwater_calculator/screens/admin_panel_screen.dart';
import 'package:rainwater_calculator/services/announcement_store.dart';
import 'package:rainwater_calculator/services/app_database.dart';
import 'package:rainwater_calculator/services/auth_service.dart';
import 'package:rainwater_calculator/services/idea_store.dart';
import 'package:rainwater_calculator/services/input_validator.dart';
import 'package:rainwater_calculator/services/live_feed_service.dart';
import 'package:rainwater_calculator/services/notification_store.dart';
import 'package:rainwater_calculator/services/report_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AuthService validation & authentication', () {
    test('validates email addresses strictly', () {
      expect(AuthService.validateEmail(''), isNotNull);
      expect(AuthService.validateEmail('invalid-email'), isNotNull);
      expect(AuthService.validateEmail('user@domain'), isNotNull);
      expect(AuthService.validateEmail('user@example.com'), isNull);
    });

    test('enforces strong password requirements', () {
      expect(AuthService.validatePasswordForRegistration('short'), isNotNull);
      expect(AuthService.validatePasswordForRegistration('alllowercase1!'), isNotNull);
      expect(AuthService.validatePasswordForRegistration('ALLUPPERCASE1!'), isNotNull);
      expect(AuthService.validatePasswordForRegistration('NoDigitsHere!'), isNotNull);
      expect(AuthService.validatePasswordForRegistration('NoSpecial123'), isNotNull);
      expect(AuthService.validatePasswordForRegistration('StrongPass1!'), isNull);
    });

    test('registers, verifies salted hash on login, and logs out', () async {
      final auth = AuthService();
      await auth.initialize();

      final reg = await auth.register(
        name: 'Alex Morgan',
        email: 'alex@ideanest.app',
        password: 'StrongPass1!',
      );
      expect(reg.success, isTrue);
      expect(auth.isAuthenticated, isTrue);
      expect(auth.currentUser?.email, 'alex@ideanest.app');

      // Duplicate registration should fail
      final dup = await auth.register(
        name: 'Alex Two',
        email: 'alex@ideanest.app',
        password: 'StrongPass1!',
      );
      expect(dup.success, isFalse);

      await auth.logout();
      expect(auth.isAuthenticated, isFalse);

      // Wrong password should fail
      final badLogin = await auth.login(
        email: 'alex@ideanest.app',
        password: 'WrongPassword1!',
      );
      expect(badLogin.success, isFalse);

      // Correct password should succeed
      final goodLogin = await auth.login(
        email: 'alex@ideanest.app',
        password: 'StrongPass1!',
      );
      expect(goodLogin.success, isTrue);
      expect(auth.isAuthenticated, isTrue);
    });
  });

  group('IdeaNest UI & Auth Flow', () {
    testWidgets('shows AuthScreen first and navigates to IdeaNest after registration',
        (tester) async {
      await tester.pumpWidget(const IdeaNestApp());
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Sign In'), findsWidgets);

      // Switch to Register mode
      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();

      expect(find.text('Create your account'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'Sudharsan S',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email Address'),
        'sudharsan@ideanest.app',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'IdeaNest#2026',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'),
        'IdeaNest#2026',
      );

      final createAccountBtn = find.widgetWithText(FilledButton, 'Create Account');
      await tester.ensureVisible(createAccountBtn);
      await tester.pumpAndSettle();
      await tester.tap(createAccountBtn);
      await tester.pumpAndSettle();

      expect(find.text('IdeaNest'), findsOneWidget);
      expect(find.text('Welcome, Sudharsan S'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Explore'), findsOneWidget);
      expect(find.text('Saved'), findsWidgets);
      expect(find.text('Profile'), findsOneWidget);
    });

    testWidgets('category filter updates visible ideas when authenticated',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Test Creator',
        email: 'creator@ideanest.app',
        password: 'StrongPass1!',
      );

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      final techChip = find.text('Technology').first;
      await tester.ensureVisible(techChip);
      await tester.pumpAndSettle();
      await tester.tap(techChip);
      await tester.pumpAndSettle();

      expect(find.text('Technology Ideas'), findsOneWidget);
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.text('Offline Mesh Notes for Field Teams'), findsOneWidget);
    });

    testWidgets('Dashboard displays total, pending, approved, and rejected counts',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Dashboard Tester',
        email: 'dash@ideanest.app',
        password: 'StrongPass1!',
      );

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.dashboard_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Total Suggestions'), findsOneWidget);
      expect(find.text('Pending Ideas'), findsOneWidget);
      expect(find.text('Under Review'), findsOneWidget);
      expect(find.text('Approved Suggestions'), findsOneWidget);
      expect(find.text('Rejected Suggestions'), findsOneWidget);
      expect(find.text('6'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('1'), findsNWidgets(3));
    });

    testWidgets('Digital Suggestion Box submits idea with title, description, and category',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Community User',
        email: 'community@ideanest.app',
        password: 'StrongPass1!',
      );

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.move_to_inbox_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Digital Suggestion Box'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Suggestion Title'),
        'Campus Bike Repair Station',
      );
      await tester.tap(find.widgetWithText(ChoiceChip, 'Environment'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(ChoiceChip, 'Education'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Technology'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Community Development'),
          findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'),
        'Install self-service bike pump and wrench stations near every building.',
      );

      final submitBtn = find.widgetWithText(FilledButton, 'Submit Suggestion');
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Campus Bike Repair Station'), findsWidgets);

      await tester.tap(find.byIcon(Icons.dashboard_outlined));
      await tester.pumpAndSettle();
      expect(find.text('7'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('Tracking system updates status through Under Review and Approved',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Reviewer User',
        email: 'reviewer@ideanest.app',
        password: 'StrongPass1!',
      );

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.dashboard_outlined));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -600));
      await tester.pumpAndSettle();

      // Open FocusFlow (Pending) in detail dialog
      await tester.tap(find.text('FocusFlow — Adaptive Pomodoro Companion').first);
      await tester.pumpAndSettle();

      expect(find.text('Tracking Status'), findsOneWidget);
      expect(find.text('Status Timeline'), findsOneWidget);

      final underReviewChip = find.widgetWithText(ChoiceChip, 'Under Review');
      await tester.ensureVisible(underReviewChip);
      await tester.pumpAndSettle();
      await tester.tap(underReviewChip);
      await tester.pumpAndSettle();

      expect(find.text('Under Review — Moved to Under Review'), findsOneWidget);

      final approvedChip = find.widgetWithText(ChoiceChip, 'Approved');
      await tester.ensureVisible(approvedChip);
      await tester.pumpAndSettle();
      await tester.tap(approvedChip);
      await tester.pumpAndSettle();

      expect(find.text('Approved — Moved to Approved'), findsOneWidget);
    });

    testWidgets('View, edit, and delete a submitted suggestion from Dashboard',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Manager User',
        email: 'manager@ideanest.app',
        password: 'StrongPass1!',
      );

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.dashboard_outlined));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -600));
      await tester.pumpAndSettle();

      // View details of first suggestion on Suggestion Details page
      await tester.tap(find.text('Solar-Powered Micro Study Pods').first);
      await tester.pumpAndSettle();
      expect(find.text('Suggestion Details'), findsOneWidget);
      expect(find.text('Upvote (42 votes)'), findsOneWidget);
      expect(find.text('Comments & Feedback (1)'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Edit first suggestion
      await tester.tap(find.byIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();
      expect(find.text('Edit Suggestion'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Idea Title'),
        'Solar Study Pods v2',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save Changes'));
      await tester.pumpAndSettle();

      expect(find.text('Solar Study Pods v2'), findsOneWidget);

      // Delete the edited suggestion
      await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('Delete Suggestion?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Solar Study Pods v2'), findsNothing);
      expect(find.text('5'), findsOneWidget);
    });

    testWidgets('Admin Panel reviews/approves suggestions and manages users',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Member One',
        email: 'member1@ideanest.app',
        password: 'StrongPass1!',
      );
      final memberId = auth.currentUser!.id;
      await auth.logout();

      await auth.register(
        name: 'Admin Lead',
        email: 'admin@ideanest.app',
        password: 'StrongPass1!',
        role: UserRole.admin,
      );

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.admin_panel_settings_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Admin Panel'), findsOneWidget);
      expect(find.text('Review Suggestions'), findsOneWidget);
      expect(find.text('Manage Users'), findsOneWidget);

      // Filter to Pending and approve FocusFlow
      await tester.tap(find.widgetWithText(ChoiceChip, 'Pending (1)'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Approve').first);
      await tester.pumpAndSettle();
      expect(find.text('No suggestions match your filter.'), findsOneWidget);

      // Switch to Manage Users and suspend Member One
      await tester.tap(find.text('Manage Users'));
      await tester.pumpAndSettle();

      expect(find.text('Member One'), findsOneWidget);
      expect(find.text('Admin Lead'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Suspend').first);
      await tester.pumpAndSettle();
      expect(find.text('Suspended'), findsWidgets);

      // Suspended user should be blocked from logging in
      await auth.logout();
      final blocked = await auth.login(
        email: 'member1@ideanest.app',
        password: 'StrongPass1!',
      );
      expect(blocked.success, isFalse);
      expect(memberId, isNotEmpty);
    });

    testWidgets('Explore screen filters suggestions by title, category, status, and date',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Filter Tester',
        email: 'filter@ideanest.app',
        password: 'StrongPass1!',
      );

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.byIcon(Icons.explore_outlined),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Explore & Filter'), findsOneWidget);
      expect(find.text('6 suggestions found'), findsOneWidget);

      // Filter by status: Under Review (1 suggestion)
      await tester.tap(find.widgetWithText(ChoiceChip, 'Under Review'));
      await tester.pumpAndSettle();
      expect(find.text('1 suggestion found'), findsOneWidget);

      // Filter by date: Today (none of the Under Review ones are from today -> 0)
      await tester.tap(find.widgetWithText(ChoiceChip, 'Today'));
      await tester.pumpAndSettle();
      expect(find.text('0 suggestions found'), findsOneWidget);

      // Reset filters via top Reset button
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('6 suggestions found'), findsOneWidget);

      // Search by title
      await tester.enterText(
        find.widgetWithText(TextField, 'Search by title, keyword, or #tag...'),
        'Solar',
      );
      await tester.pumpAndSettle();
      expect(find.text('1 suggestion found'), findsOneWidget);
    });

    testWidgets('Community voting system upvotes suggestions and sorts by most voted',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Voter User',
        email: 'voter@ideanest.app',
        password: 'StrongPass1!',
      );

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      // Scroll down to see the first card (Solar-Powered Micro Study Pods has 42 votes)
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -520));
      await tester.pumpAndSettle();

      expect(find.text('42'), findsOneWidget);

      // Tap upvote on the first card -> increments from 42 to 43
      await tester.tap(find.byIcon(Icons.thumb_up_outlined).first);
      await tester.pumpAndSettle();
      expect(find.text('43'), findsOneWidget);

      // Tap again -> removes upvote (43 -> 42)
      await tester.tap(find.byIcon(Icons.thumb_up_rounded).first);
      await tester.pumpAndSettle();
      expect(find.text('42'), findsOneWidget);

      // Scroll back up and enable Most Voted sort (61 votes first: Interactive Visual Algorithm Sandbox)
      final mostVotedChip = find.widgetWithText(FilterChip, 'Most Voted');
      await tester.ensureVisible(mostVotedChip);
      await tester.pumpAndSettle();
      await tester.tap(mostVotedChip);
      await tester.pumpAndSettle();

      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -350));
      await tester.pumpAndSettle();
      expect(find.text('61'), findsOneWidget);
    });

    test('NotificationStore records submission, approval, rejection, and update events', () {
      final notifStore = NotificationStore();
      final ideaStore = IdeaStore(notificationStore: notifStore);

      ideaStore.addIdea(
        title: 'Solar Bike Rack',
        description: 'A solar-powered smart bike rack for campus.',
        category: IdeaCategory.environment,
        tags: ['Solar'],
      );
      expect(notifStore.unreadCount, 1);
      expect(notifStore.notifications.first.type, NotificationType.submission);

      final id = ideaStore.allIdeas.first.id;
      ideaStore.updateIdea(
        id: id,
        title: 'Solar Bike Rack v2',
        description: 'Updated description for solar-powered smart bike rack.',
        category: IdeaCategory.environment,
        tags: ['Solar'],
      );
      expect(notifStore.unreadCount, 2);
      expect(notifStore.notifications.first.type, NotificationType.update);

      ideaStore.updateStatus(id, IdeaStatus.approved);
      expect(notifStore.unreadCount, 3);
      expect(notifStore.notifications.first.type, NotificationType.approval);

      ideaStore.updateStatus(id, IdeaStatus.rejected);
      expect(notifStore.unreadCount, 4);
      expect(notifStore.notifications.first.type, NotificationType.rejection);

      notifStore.markAllAsRead();
      expect(notifStore.unreadCount, 0);
    });

    testWidgets('Notifications bell displays unread badge and opens notification center',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Notif User',
        email: 'notif@ideanest.app',
        password: 'StrongPass1!',
      );

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      // Submit a new suggestion to trigger a Submission notification
      await tester.tap(find.byIcon(Icons.move_to_inbox_outlined));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Suggestion Title'),
        'Smart Compost Bin',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Description'),
        'Automated compost bin with fill-level alerts for campus.',
      );
      final submitBtn = find.widgetWithText(FilledButton, 'Submit Suggestion');
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Navigate back to Home and open Notifications
      await tester.tap(find.byIcon(Icons.home_outlined));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.notifications_outlined).last);
      await tester.pumpAndSettle();

      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Suggestion Submitted'), findsOneWidget);
      expect(find.text('Mark all read'), findsOneWidget);

      await tester.tap(find.text('Mark all read'));
      await tester.pumpAndSettle();
      expect(find.text('Mark all read'), findsNothing);
    });

    testWidgets('Announcements page displays community updates and lets admin publish',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Community Admin',
        email: 'commadmin@ideanest.app',
        password: 'StrongPass1!',
        role: UserRole.admin,
      );

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.campaign_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Announcements'), findsOneWidget);
      expect(find.text('Spring Community Innovation Showcase'), findsOneWidget);
      expect(find.text('New Announcement'), findsOneWidget);

      await tester.tap(find.text('New Announcement'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Announcement Title'),
        'Hackathon Kickoff Meetup',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(ChoiceChip, 'Event'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Message'),
        'Join us in the main auditorium for team formation and brainstorming.',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Event Date & Time (optional)'),
        'Saturday • 10:00 AM',
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Publish'));
      await tester.pumpAndSettle();

      expect(find.text('Hackathon Kickoff Meetup'), findsOneWidget);
      expect(find.text('Saturday • 10:00 AM'), findsOneWidget);
    });

    testWidgets('Comments & feedback section lets community members discuss suggestions',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Commenter User',
        email: 'commenter@ideanest.app',
        password: 'StrongPass1!',
      );

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -350));
      await tester.pumpAndSettle();

      // Open Solar-Powered Micro Study Pods detail dialog
      await tester.tap(find.text('Solar-Powered Micro Study Pods').first);
      await tester.pumpAndSettle();

      expect(find.text('Comments & Feedback (1)'), findsOneWidget);
      expect(
        find.text('Love the solar charging idea—would be great near the library!'),
        findsOneWidget,
      );

      final commentField =
          find.widgetWithText(TextField, 'Add a comment or feedback...');
      await tester.ensureVisible(commentField);
      await tester.pumpAndSettle();

      await tester.enterText(
        commentField,
        'We can also add USB-C fast charging ports!',
      );
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Comments & Feedback (2)'), findsOneWidget);
      expect(
        find.text('We can also add USB-C fast charging ports!'),
        findsOneWidget,
      );
    });

    testWidgets('User Profile page edits personal details, avatar, and account settings',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Profile User',
        email: 'profile@ideanest.app',
        password: 'StrongPass1!',
      );

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Profile & Settings'), findsOneWidget);
      expect(find.text('Profile User'), findsOneWidget);

      // Edit personal details
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'Profile Updated',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Bio'),
        'Building community-driven apps.',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save Profile'));
      await tester.pumpAndSettle();

      expect(find.text('Profile Updated'), findsOneWidget);
      expect(find.text('Building community-driven apps.'), findsOneWidget);

      // Customize profile picture
      await tester.tap(find.byIcon(Icons.camera_alt_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Customize Profile Picture'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Apply'));
      await tester.pumpAndSettle();

      // Toggle account setting
      expect(auth.currentUser?.emailNotifications, isTrue);
      await tester.tap(find.text('Email Notifications'));
      await tester.pumpAndSettle();
      expect(auth.currentUser?.emailNotifications, isFalse);
    });

    test('AppDatabase persists users, suggestions, votes, comments, announcements, and notifications',
        () async {
      // 1. Write data across all stores
      final auth1 = AuthService();
      await auth1.initialize();
      await auth1.register(
        name: 'DB Tester',
        email: 'db@ideanest.app',
        password: 'StrongPass1!',
      );

      final notif1 = NotificationStore();
      await notif1.initialize();
      final ideas1 = IdeaStore(notificationStore: notif1);
      await ideas1.initialize();
      final ann1 = AnnouncementStore(notificationStore: notif1);
      await ann1.initialize();

      ideas1.addIdea(
        title: 'Persisted Solar Canopy',
        description: 'Shaded solar canopy with EV charging for community lots.',
        category: IdeaCategory.environment,
        tags: ['Solar', 'EV'],
        author: 'DB Tester',
      );
      final newIdeaId = ideas1.allIdeas.first.id;
      ideas1.toggleLike('2'); // 37 -> 38 votes
      ideas1.addComment(
        ideaId: newIdeaId,
        author: 'DB Tester',
        message: 'Persisted comment check!',
      );
      ann1.addAnnouncement(
        title: 'Persisted Town Hall',
        message: 'Testing announcement persistence in database.',
        type: AnnouncementType.event,
        author: 'DB Tester',
      );

      // Give async SharedPreferences writes a moment to flush
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // 2. Reload from fresh store instances
      final auth2 = AuthService();
      await auth2.initialize();
      expect(auth2.currentUser?.email, 'db@ideanest.app');

      final notif2 = NotificationStore();
      await notif2.initialize();
      final ideas2 = IdeaStore(notificationStore: notif2);
      await ideas2.initialize();
      final ann2 = AnnouncementStore(notificationStore: notif2);
      await ann2.initialize();

      final restoredIdea =
          ideas2.allIdeas.firstWhere((i) => i.id == newIdeaId);
      expect(restoredIdea.title, 'Persisted Solar Canopy');
      expect(restoredIdea.likes, 1);
      expect(
        ideas2.allIdeas.firstWhere((i) => i.id == '2').likes,
        38,
      );
      expect(restoredIdea.comments.length, 1);
      expect(restoredIdea.comments.first.message, 'Persisted comment check!');
      expect(
        ann2.announcements.any((a) => a.title == 'Persisted Town Hall'),
        isTrue,
      );
      expect(notif2.notifications.isNotEmpty, isTrue);

      // 3. Verify integrity check rejects tampered envelopes
      expect(
        AppDatabase.verifyEnvelope('{"payload":"[]","checksum":"tampered"}'),
        isFalse,
      );
    });

    test('ReportService generates CSV and Community Summary reports', () async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Report Admin',
        email: 'report@ideanest.app',
        password: 'StrongPass1!',
      );
      final ideas = IdeaStore();
      final announcements = AnnouncementStore();

      final csv = ReportService.generateSuggestionsCsv(ideas);
      expect(csv, contains('ID,Title,Category,Status,Author,Votes,Comments'));
      expect(csv, contains('Solar-Powered Micro Study Pods'));

      final summary = ReportService.generateCommunityReport(
        ideaStore: ideas,
        authService: auth,
        announcementStore: announcements,
      );
      expect(summary, contains('# IdeaNest Community & Suggestions Report'));
      expect(summary, contains('Total Suggestions: 6'));
      expect(summary, contains('Category Breakdown'));
      expect(summary, contains('Total Registered Users: 1'));
    });

    testWidgets('Admin Panel Reports tab displays statistics and downloads reports',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Admin Reporter',
        email: 'reporter@ideanest.app',
        password: 'StrongPass1!',
        role: UserRole.admin,
      );

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.admin_panel_settings_outlined));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reports'));
      await tester.pumpAndSettle();

      expect(find.text('Download Statistics & Reports'), findsOneWidget);
      expect(find.text('Category Statistics'), findsOneWidget);

      await tester.tap(find.text('Download Suggestions CSV'));
      await tester.pumpAndSettle();
      expect(
        find.text('Suggestions CSV Ready (ideanest_suggestions_report.csv)'),
        findsOneWidget,
      );
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Download Community Report'));
      await tester.pumpAndSettle();
      expect(
        find.text('Community Report Ready (ideanest_community_report.md)'),
        findsOneWidget,
      );
    });

    testWidgets('Responsive navigation switches between NavigationRail and mobile Drawer/NavigationBar',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Nav Tester',
        email: 'nav@ideanest.app',
        password: 'StrongPass1!',
      );

      // 1. Desktop / wide viewport uses NavigationRail with all sections
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      // Navigate to Notifications section in NavigationRail
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationRail),
          matching: find.byIcon(Icons.notifications_outlined),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('You are all caught up'), findsOneWidget);

      // 2. Mobile viewport (< 640px) uses NavigationBar + NavigationDrawer
      tester.view.physicalSize = const Size(420, 800);
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
    });

    test('InputValidator sanitizes HTML/script tags and validates lengths', () {
      expect(
        InputValidator.sanitize('<script>alert(1)</script>Clean Title'),
        'alert(1)Clean Title',
      );
      expect(InputValidator.validateTitle('ab'), isNotNull);
      expect(InputValidator.validateTitle('Valid Idea Title'), isNull);
      expect(InputValidator.validateDescription('Too short'), isNotNull);
      expect(
        InputValidator.validateDescription('A detailed description of the idea.'),
        isNull,
      );
      expect(InputValidator.validateComment('x'), isNotNull);
      expect(InputValidator.validateComment('Great suggestion!'), isNull);
    });

    testWidgets('RBAC hides Admin route from members and blocks direct access',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Primary Admin',
        email: 'admin1@ideanest.app',
        password: 'StrongPass1!',
      );
      await auth.logout();

      // Second user defaults to Member role
      await auth.register(
        name: 'Regular Member',
        email: 'member@ideanest.app',
        password: 'StrongPass1!',
      );
      expect(auth.isAdmin, isFalse);

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      // Admin destination should not be shown to Member
      expect(find.text('Admin'), findsNothing);

      // Direct render of AdminPanelScreen should show Access Denied
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdminPanelScreen(
              store: IdeaStore(),
              authService: auth,
              announcementStore: AnnouncementStore(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Access Denied'), findsOneWidget);
      expect(
        find.text('Administrator role required to access this protected route.'),
        findsOneWidget,
      );
    });

    test('LiveFeedService broadcasts real-time progress and admin decision updates',
        () async {
      final liveFeed = LiveFeedService();
      final store = IdeaStore(liveFeed: liveFeed);
      final received = <LiveUpdateEvent>[];
      final sub = liveFeed.stream.listen(received.add);

      store.addIdea(
        title: 'Live Campus Map',
        description: 'Real-time accessible route map for campus buildings.',
        category: IdeaCategory.communityDevelopment,
        tags: ['Map'],
        author: 'Live Tester',
      );
      final id = store.allIdeas.first.id;
      store.updateStatus(id, IdeaStatus.underReview);
      store.updateStatus(id, IdeaStatus.approved);

      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(received.length, 3);
      expect(received[0].kind, LiveUpdateKind.submission);
      expect(received[1].kind, LiveUpdateKind.progress);
      expect(received[2].kind, LiveUpdateKind.decisionApproved);

      await sub.cancel();
      liveFeed.dispose();
    });

    testWidgets('HomeScreen displays Real-Time Community Updates feed',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Feed Viewer',
        email: 'feed@ideanest.app',
        password: 'StrongPass1!',
      );

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      expect(find.text('LIVE'), findsOneWidget);
      expect(find.text('Real-Time Community Updates'), findsOneWidget);
    });

    testWidgets('Layouts adapt cleanly across mobile, tablet, and desktop viewports',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Responsive Tester',
        email: 'resp@ideanest.app',
        password: 'StrongPass1!',
      );
      addTearDown(tester.view.resetPhysicalSize);

      // Mobile (390x844)
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);

      // Tablet (800x1024)
      tester.view.physicalSize = const Size(800, 1024);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
          isFalse);

      // Desktop (1440x900)
      tester.view.physicalSize = const Size(1440, 900);
      await tester.pumpAndSettle();
      expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
          isTrue);
    });

    testWidgets('Form validation, error handling, and Sign Out confirmation dialog work',
        (tester) async {
      final auth = AuthService();
      await auth.initialize();
      await auth.register(
        name: 'Validation User',
        email: 'validate@ideanest.app',
        password: 'StrongPass1!',
      );

      await tester.pumpWidget(IdeaNestApp(authService: auth));
      await tester.pumpAndSettle();

      // Test Suggestion Box validation error on empty submit
      await tester.tap(find.byIcon(Icons.move_to_inbox_outlined));
      await tester.pumpAndSettle();

      final submitBtn = find.widgetWithText(FilledButton, 'Submit Suggestion');
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text('Title is required'), findsOneWidget);
      expect(find.text('Description is required'), findsOneWidget);

      // Test Sign Out confirmation dialog on Profile page
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pumpAndSettle();

      final signOutBtn = find.widgetWithText(OutlinedButton, 'Sign Out');
      await tester.ensureVisible(signOutBtn);
      await tester.pumpAndSettle();
      await tester.tap(signOutBtn);
      await tester.pumpAndSettle();

      expect(find.text('Sign Out?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign Out'));
      await tester.pumpAndSettle();

      expect(auth.isAuthenticated, isFalse);
      expect(find.text('Welcome back'), findsOneWidget);
    });
  });
}
