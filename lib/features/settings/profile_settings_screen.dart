import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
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
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 70,
      );
      if (picked != null) {
        await ref.read(plannerActionsProvider).saveAvatar(userId, picked.path);
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              duration: Duration(seconds: 1),
              content: Text('Profile photo updated!'),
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
            Text('Savaira v1.0.0 (Build 1)', style: AppTypography.heading3),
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

  Future<void> _showBackupDialog() async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppTheme.cardBorderRadius),
        title: const Text('Backup Data', style: AppTypography.heading3),
        content: const Text(
          'Export your tasks, goals, prayers, and reflections as a local JSON backup file.',
          style: AppTypography.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final path =
                  await ref.read(plannerActionsProvider).exportBackupJson();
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

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final userId = auth.activeUserId ?? 'savaira';
    final profileAsync = ref.watch(profileProvider(userId));
    final profile = profileAsync.valueOrNull;

    final displayName = profile?.displayName ?? auth.displayName;
    final email = profile?.email ?? '$userId@savaira.app';
    final avatarPath = profile?.avatarPath;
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
                  GestureDetector(
                    onTap: () => _pickAvatar(userId),
                    child: Stack(
                      children: [
                        Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlueLight,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primaryBlue,
                              width: 2.5,
                            ),
                            image: avatarPath != null &&
                                    File(avatarPath).existsSync()
                                ? DecorationImage(
                                    image: FileImage(File(avatarPath)),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: avatarPath != null &&
                                  File(avatarPath).existsSync()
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
                        Positioned(
                          bottom: 0,
                          right: 0,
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
                      ],
                    ),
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

                  const SizedBox(height: 4),
                  Text(
                    email,
                    style: AppTypography.caption
                        .copyWith(color: AppColors.textMuted),
                  ),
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
                    icon: Icons.sync_rounded,
                    title: 'Sync Status',
                    subtitle: 'Offline JSON storage active',
                    onTap: () {
                      ScaffoldMessenger.of(context)
                        ..clearSnackBars()
                        ..showSnackBar(
                          const SnackBar(
                            duration: Duration(seconds: 1),
                            content: Text('Offline local JSON storage active.'),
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
                    onTap: _showBackupDialog,
                  ),
                  const Divider(
                      height: 1, indent: 56, color: AppColors.divider),
                  _buildSettingTile(
                    icon: Icons.system_update_rounded,
                    title: 'Check for Updates',
                    subtitle: 'Current version: v1.0.0',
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
