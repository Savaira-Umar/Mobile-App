import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_users.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/profile_image_viewer.dart';
import '../../core/widgets/sync_badge.dart';
import '../../providers/app_providers.dart';

class ProfileSettingsScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onOpenNotificationSettings;
  final VoidCallback onLogout;

  const ProfileSettingsScreen({
    super.key,
    required this.onBack,
    required this.onOpenNotificationSettings,
    required this.onLogout,
  });

  @override
  ConsumerState<ProfileSettingsScreen> createState() =>
      _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends ConsumerState<ProfileSettingsScreen> {
  final _nameController = TextEditingController();
  bool _isEditingName = false;
  bool _initializedName = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar(String userId) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 65,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        if (bytes.length > 150 * 1024) {
          if (!mounted) return;
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              const SnackBar(
                duration: Duration(seconds: 2),
                content: Text('Photo is larger than 150 KB. Please choose a smaller image.'),
                backgroundColor: AppColors.dueRed,
              ),
            );
          return;
        }
        final b64 = base64Encode(bytes);
        await ref.read(plannerActionsProvider).saveAvatarBase64(userId, b64);
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              duration: Duration(seconds: 1),
              content: Text('Profile photo synced!'),
              backgroundColor: AppColors.doneGreen,
            ),
          );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 1),
            content: Text('Could not access photo gallery.'),
            backgroundColor: AppColors.dueRed,
          ),
        );
    }
  }

  Future<void> _showUpdateUser2GateDialog(String userId) async {
    final nameCtrl = TextEditingController();
    final pinCtrl = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppTheme.cardBorderRadius),
        title: const Text('Update User 2 Lock', style: AppTypography.heading3),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(hintText: 'User 2 Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: pinCtrl,
              obscureText: true,
              decoration: const InputDecoration(hintText: 'New PIN (min 4 chars)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty ||
                  pinCtrl.text.trim().length < 4) {
                return;
              }
              await ref.read(plannerActionsProvider).setupUser2Gate(
                    userId,
                    nameCtrl.text.trim(),
                    pinCtrl.text.trim(),
                  );
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    nameCtrl.dispose();
    pinCtrl.dispose();
    if (result == true && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 1),
            content: Text('User 2 lock updated securely!'),
            backgroundColor: AppColors.doneGreen,
          ),
        );
    }
  }

  void _showUpdateDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppTheme.cardBorderRadius),
        title: const Row(
          children: [
            Icon(Icons.system_update_rounded, color: AppColors.primaryBlue),
            SizedBox(width: 8),
            Text('App Version', style: AppTypography.heading3),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('You are running:', style: AppTypography.bodyMuted),
            SizedBox(height: 6),
            Text('Ourday v1.1.0 (Build 2)', style: AppTypography.heading3),
            SizedBox(height: 12),
            Text('Package ID: com.savaira.app', style: AppTypography.caption),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _showBackupDialog(String userId) async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppTheme.cardBorderRadius),
        title: const Text('Backup Data', style: AppTypography.heading3),
        content: const Text(
          'Export your tasks, goals, and settings as a local JSON backup file.',
          style: AppTypography.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final path = await ref
                  .read(plannerActionsProvider)
                  .exportBackupJson(userId);
              if (!mounted || !ctx.mounted) return;
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(
                  SnackBar(
                    duration: const Duration(seconds: 2),
                    content: Text('Backup saved to $path'),
                    backgroundColor: AppColors.primaryBlue,
                  ),
                );
            },
            child: const Text('Export JSON'),
          ),
        ],
      ),
    );
  }

  ImageProvider? _avatarImage(String? b64, String? path) {
    if (b64 != null && b64.isNotEmpty) {
      try {
        return MemoryImage(base64Decode(b64));
      } catch (_) {}
    }
    if (path != null && path.isNotEmpty && File(path).existsSync()) {
      return FileImage(File(path));
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final userId = auth.activeUserId ?? AppUsers.savairaUid;
    final profileAsync = ref.watch(profileProvider(userId));
    final syncStatus =
        ref.watch(syncStatusProvider).valueOrNull ?? SyncStatus.synced;
    final profile = profileAsync.valueOrNull;

    final displayName =
        profile?.displayName ?? AppUsers.defaultDisplayName(userId);
    final email = auth.email ?? profile?.email ?? '';
    final avatarImage =
        _avatarImage(profile?.avatarBase64, profile?.avatarPath);
    final initialLetter =
        displayName.isNotEmpty ? displayName[0].toUpperCase() : 'S';

    if (!_initializedName && profile != null) {
      _initializedName = true;
      _nameController.text = profile.displayName;
    }

    return Scaffold(
      backgroundColor: AppColors.bgGradientStart,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
        title: const Text('Profile & Settings'),
      ),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          children: [
            // Profile Card: Avatar + Editable Name
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
                border: Border.all(
                  color: AppColors.borderSubtle.withValues(alpha: 0.7),
                ),
              ),
              child: Column(
                children: [
                  Stack(
                    children: [
                      GestureDetector(
                        onTap: () {
                          if (avatarImage != null) {
                            ProfileImageViewer.show(
                              context,
                              imageProvider: avatarImage,
                              title: displayName,
                              heroTag: 'profile_avatar_$userId',
                            );
                          } else {
                            _pickAvatar(userId);
                          }
                        },
                        child: Hero(
                          tag: 'profile_avatar_$userId',
                          child: Container(
                            width: 84,
                            height: 84,
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlueLight,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primaryBlue,
                                width: 2.5,
                              ),
                              image: avatarImage != null
                                  ? DecorationImage(
                                      image: avatarImage,
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                            child: avatarImage != null
                                ? null
                                : Center(
                                    child: Text(
                                      initialLetter,
                                      style: const TextStyle(
                                        fontFamily: AppTypography.fontUi,
                                        fontSize: 32,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primaryBlue,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: () => _pickAvatar(userId),
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryBlue,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              size: 15,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  if (_isEditingName)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 160,
                          child: TextField(
                            controller: _nameController,
                            autofocus: true,
                            style: AppTypography.heading2,
                            textAlign: TextAlign.center,
                            decoration: const InputDecoration(
                              contentPadding: EdgeInsets.symmetric(vertical: 6),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.check_rounded,
                              color: AppColors.doneGreen),
                          onPressed: () async {
                            final newName = _nameController.text.trim();
                            if (newName.isNotEmpty) {
                              await ref
                                  .read(plannerActionsProvider)
                                  .saveDisplayName(userId, newName);
                            }
                            if (mounted) {
                              setState(() {
                                _isEditingName = false;
                              });
                            }
                          },
                        ),
                      ],
                    )
                  else
                    GestureDetector(
                      onTap: () {
                        _nameController.text = displayName;
                        setState(() {
                          _isEditingName = true;
                        });
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.heading2,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.edit_outlined,
                            size: 16,
                            color: AppColors.textLight,
                          ),
                        ],
                      ),
                    ),

                  if (email.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: AppTypography.caption
                          .copyWith(color: AppColors.textMuted),
                    ),
                  ],
                  const SizedBox(height: 10),
                  SyncBadge(status: syncStatus),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Settings Items List
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                children: [
                  _buildSettingTile(
                    icon: Icons.notifications_none_rounded,
                    title: 'Notification Settings',
                    subtitle: 'Sounds, vibration, reminder times',
                    onTap: widget.onOpenNotificationSettings,
                  ),
                  const Divider(
                      height: 1, indent: 56, color: AppColors.divider),
                  _buildSettingTile(
                    icon: Icons.lock_reset_rounded,
                    title: 'User 2 Privacy Lock',
                    subtitle: 'Update salted hash name & PIN',
                    onTap: () => _showUpdateUser2GateDialog(userId),
                  ),
                  const Divider(
                      height: 1, indent: 56, color: AppColors.divider),
                  _buildSettingTile(
                    icon: Icons.sync_rounded,
                    title: 'Sync Status',
                    subtitle: syncStatus == SyncStatus.synced
                        ? 'Firestore live sync active'
                        : (syncStatus == SyncStatus.syncing
                            ? 'Syncing pending changes...'
                            : 'Offline mode (will sync when online)'),
                    onTap: () {
                      ScaffoldMessenger.of(context)
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            duration: const Duration(seconds: 1),
                            content: Text(
                              syncStatus == SyncStatus.offline
                                  ? 'Working offline — edits will sync automatically.'
                                  : 'Cloud Firestore sync active.',
                            ),
                            backgroundColor: AppColors.primaryBlue,
                          ),
                        );
                    },
                  ),
                  const Divider(
                      height: 1, indent: 56, color: AppColors.divider),
                  _buildSettingTile(
                    icon: Icons.import_export_rounded,
                    title: 'Export Backup',
                    subtitle: 'Save JSON data to device',
                    onTap: () => _showBackupDialog(userId),
                  ),
                  const Divider(
                      height: 1, indent: 56, color: AppColors.divider),
                  _buildSettingTile(
                    icon: Icons.system_update_rounded,
                    title: 'Check for Updates',
                    subtitle: 'Ourday v1.0.0',
                    onTap: _showUpdateDialog,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Working Logout Button
            AppDangerButton(
              label: 'Logout',
              icon: Icons.logout_rounded,
              onPressed: widget.onLogout,
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 38,
        height: 38,
        decoration: const BoxDecoration(
          color: AppColors.primaryBlueLight,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppColors.primaryBlue, size: 20),
      ),
      title: Text(title, style: AppTypography.heading3.copyWith(fontSize: 14)),
      subtitle: Text(subtitle, style: AppTypography.caption),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        size: 18,
        color: AppColors.textLight,
      ),
    );
  }
}
