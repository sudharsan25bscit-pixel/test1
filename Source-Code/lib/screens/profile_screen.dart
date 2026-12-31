import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../services/idea_store.dart';
import '../widgets/feedback_helper.dart';
import '../widgets/responsive_layout.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.store,
    required this.authService,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final IdeaStore store;
  final AuthService authService;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  static const List<Color> _avatarColors = [
    Color(0xFF4F46E5),
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF8B5CF6),
  ];

  static const List<IconData?> _avatarIcons = [
    null, // Initials
    Icons.lightbulb_rounded,
    Icons.rocket_launch_rounded,
    Icons.palette_rounded,
    Icons.eco_rounded,
    Icons.code_rounded,
  ];

  Future<void> _showEditProfileDialog(
    BuildContext context,
    UserAccount user,
  ) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: user.name);
    final headlineCtrl = TextEditingController(text: user.headline);
    final locationCtrl = TextEditingController(text: user.location);
    final bioCtrl = TextEditingController(text: user.bio);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text('Edit Personal Details'),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Full Name',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: AuthService.validateName,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: headlineCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Role / Headline',
                        hintText: 'e.g. Product Designer & Innovator',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: locationCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Location',
                        hintText: 'e.g. Main Campus / City',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: bioCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Bio',
                        hintText: 'Tell the community about your interests...',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: () async {
                if (!(formKey.currentState?.validate() ?? false)) return;
                await authService.updateProfile(
                  name: nameCtrl.text,
                  headline: headlineCtrl.text,
                  location: locationCtrl.text,
                  bio: bioCtrl.text,
                );
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Profile updated!')),
                  );
                }
              },
              icon: const Icon(Icons.save_rounded),
              label: const Text('Save Profile'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showAvatarPickerDialog(
    BuildContext context,
    UserAccount user,
  ) async {
    int colorIdx = user.avatarColorIndex % _avatarColors.length;
    int iconIdx = user.avatarIconIndex % _avatarIcons.length;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final selectedColor = _avatarColors[colorIdx];
            final selectedIcon = _avatarIcons[iconIdx];

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: const Text('Customize Profile Picture'),
              content: SizedBox(
                width: 380,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: selectedColor,
                      child: selectedIcon != null
                          ? Icon(selectedIcon, size: 36, color: Colors.white)
                          : Text(
                              user.name.isNotEmpty
                                  ? user.name[0].toUpperCase()
                                  : 'I',
                              style: const TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                    ),
                    const SizedBox(height: 18),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Accent Color',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      children: List.generate(_avatarColors.length, (i) {
                        final color = _avatarColors[i];
                        return GestureDetector(
                          onTap: () => setDialogState(() => colorIdx = i),
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: color,
                            child: colorIdx == i
                                ? const Icon(Icons.check_rounded,
                                    color: Colors.white, size: 18)
                                : null,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Avatar Style',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: List.generate(_avatarIcons.length, (i) {
                        final icon = _avatarIcons[i];
                        return ChoiceChip(
                          selected: iconIdx == i,
                          label: icon == null
                              ? const Text('Initials')
                              : Icon(icon, size: 18),
                          onSelected: (_) => setDialogState(() => iconIdx = i),
                        );
                      }),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    await authService.updateProfile(
                      name: user.name,
                      avatarColorIndex: colorIdx,
                      avatarIconIndex: iconIdx,
                    );
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  },
                  child: const Text('Apply'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showChangePasswordDialog(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: const Text('Change Password'),
              content: SizedBox(
                width: 400,
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (errorMsg != null) ...[
                        Text(
                          errorMsg!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      TextFormField(
                        controller: currentCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Current Password',
                        ),
                        validator: (v) => (v == null || v.isEmpty)
                            ? 'Enter current password'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: newCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'New Password',
                        ),
                        validator: AuthService.validatePasswordForRegistration,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    if (!(formKey.currentState?.validate() ?? false)) return;
                    final res = await authService.changePassword(
                      currentPassword: currentCtrl.text,
                      newPassword: newCtrl.text,
                    );
                    if (!res.success) {
                      setDialogState(() => errorMsg = res.errorMessage);
                      return;
                    }
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Password updated securely!'),
                        ),
                      );
                    }
                  },
                  child: const Text('Update Password'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: Listenable.merge([store, authService]),
      builder: (context, _) {
        final user = authService.currentUser;
        final avatarColor = _avatarColors[
            (user?.avatarColorIndex ?? 0) % _avatarColors.length];
        final avatarIcon =
            _avatarIcons[(user?.avatarIconIndex ?? 0) % _avatarIcons.length];

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final pad = ResponsiveLayout.horizontalPadding(width);
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(pad, 22, pad, 32),
              child: ResponsiveCenter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Profile & Settings',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (user != null)
                      FilledButton.tonalIcon(
                        onPressed: () => _showEditProfileDialog(context, user),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit Profile'),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(
                              children: [
                                CircleAvatar(
                                  radius: 34,
                                  backgroundColor: avatarColor,
                                  child: avatarIcon != null
                                      ? Icon(avatarIcon,
                                          size: 32, color: Colors.white)
                                      : Text(
                                          (user?.name.isNotEmpty ?? false)
                                              ? user!.name[0].toUpperCase()
                                              : 'I',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 26,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                ),
                                if (user != null)
                                  Positioned(
                                    right: -2,
                                    bottom: -2,
                                    child: IconButton.filled(
                                      tooltip: 'Change profile picture',
                                      style: IconButton.styleFrom(
                                        minimumSize: const Size(28, 28),
                                        padding: EdgeInsets.zero,
                                      ),
                                      onPressed: () => _showAvatarPickerDialog(
                                          context, user),
                                      icon: const Icon(
                                        Icons.camera_alt_rounded,
                                        size: 14,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          user?.name ?? 'IdeaNest Creator',
                                          style: theme.textTheme.titleLarge
                                              ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (user != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colors.primaryContainer,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            user.role.label,
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                              color: colors.primary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (user != null &&
                                      user.headline.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      user.headline,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                        color: colors.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                  if (user?.email != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      user!.email,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                  if (user != null &&
                                      user.location.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(Icons.location_on_outlined,
                                            size: 14,
                                            color: colors.onSurfaceVariant),
                                        const SizedBox(width: 4),
                                        Text(
                                          user.location,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (user != null && user.bio.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Text(
                            user.bio,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                              height: 1.45,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Divider(
                          height: 1,
                          color: colors.outlineVariant.withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${store.allIdeas.length} ideas • ${store.savedIdeas.length} saved • ${store.totalVotes} community votes',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Account Settings',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Appearance',
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              icon: Icon(Icons.brightness_auto_rounded),
                              label: Text('System'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              icon: Icon(Icons.light_mode_rounded),
                              label: Text('Light'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              icon: Icon(Icons.dark_mode_rounded),
                              label: Text('Dark'),
                            ),
                          ],
                          selected: {themeMode},
                          onSelectionChanged: (selection) {
                            onThemeModeChanged(selection.first);
                          },
                        ),
                        if (user != null) ...[
                          const SizedBox(height: 12),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Email Notifications'),
                            subtitle: const Text(
                              'Receive updates on approvals and comments',
                            ),
                            value: user.emailNotifications,
                            onChanged: (val) => authService
                                .updateAccountSettings(emailNotifications: val),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Public Profile'),
                            subtitle: const Text(
                              'Show your name and bio on submitted ideas',
                            ),
                            value: user.publicProfile,
                            onChanged: (val) => authService
                                .updateAccountSettings(publicProfile: val),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.shield_outlined, color: colors.primary),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Security & Session',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Salted SHA-256 & integrity-verified local DB',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _showChangePasswordDialog(context),
                              icon: const Icon(Icons.key_rounded),
                              label: const Text('Change Password'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () async {
                                final confirmed =
                                    await FeedbackHelper.showConfirmDialog(
                                  context,
                                  title: 'Sign Out?',
                                  message:
                                      'Are you sure you want to sign out of IdeaNest?',
                                  confirmLabel: 'Sign Out',
                                  isDestructive: true,
                                );
                                if (confirmed) {
                                  await authService.logout();
                                }
                              },
                              icon: const Icon(Icons.logout_rounded),
                              label: const Text('Sign Out'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
