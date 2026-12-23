import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_users.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import '../../domain/models/email_model.dart';
import '../../providers/app_providers.dart';
import '../../providers/email_provider.dart';

class EmailSettingsScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;

  const EmailSettingsScreen({
    super.key,
    required this.onBack,
  });

  @override
  ConsumerState<EmailSettingsScreen> createState() =>
      _EmailSettingsScreenState();
}

class _EmailSettingsScreenState extends ConsumerState<EmailSettingsScreen> {
  final _instructionsController = TextEditingController();
  final _workerUrlController = TextEditingController();
  bool _loaded = false;
  bool _saving = false;
  Map<String, bool> _notifPrefs = {};
  bool _autoSync = true;

  static const List<String> _quickSuggestions = [
    'Notify immediately for job or interview emails.',
    'Keep university emails in a separate folder.',
    'Do not notify for Facebook, Instagram, promotions or spam.',
    'Notify me about scholarship and assignment deadlines.',
  ];

  @override
  void dispose() {
    _instructionsController.dispose();
    _workerUrlController.dispose();
    super.dispose();
  }

  Future<void> _save(String userId, EmailAssistantSettings base) async {
    setState(() => _saving = true);
    try {
      final updated = base.copyWith(
        aiInstructions: _instructionsController.text.trim(),
        backendWorkerUrl: _workerUrlController.text.trim(),
        categoryNotifications: _notifPrefs,
        autoSyncEnabled: _autoSync,
      );
      await ref.read(emailAssistantActionsProvider).saveSettings(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            content: Text('AI Email preferences saved.'),
            backgroundColor: AppColors.primaryBlueDark,
          ),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _appendSuggestion(String line) {
    final current = _instructionsController.text.trim();
    if (current.contains(line)) return;
    _instructionsController.text = current.isEmpty ? line : '$current\n$line';
  }

  @override
  Widget build(BuildContext context) {
    final activeUid =
        ref.watch(authProvider).activeUserId ?? AppUsers.savairaUid;
    final settingsAsync = ref.watch(emailSettingsProvider(activeUid));
    final settings = settingsAsync.valueOrNull ??
        EmailAssistantSettings.defaults(ownerUserId: activeUid);

    if (!_loaded && settingsAsync.hasValue) {
      _loaded = true;
      _instructionsController.text = settings.aiInstructions;
      _workerUrlController.text = settings.backendWorkerUrl ?? '';
      _notifPrefs = Map<String, bool>.from(settings.categoryNotifications);
      _autoSync = settings.autoSyncEnabled;
    } else if (_notifPrefs.isEmpty) {
      _notifPrefs = Map<String, bool>.from(settings.categoryNotifications);
    }

    return Scaffold(
      backgroundColor: AppColors.bgGradientStart,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
        title: const Text('Email AI Settings'),
      ),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            // Backend status card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.cloud_done_outlined,
                        color: AppColors.primaryBlue,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Free Backend (Option B)',
                          style: AppTypography.heading3.copyWith(fontSize: 14.5),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: settings.isGmailConnected
                              ? AppColors.doneGreenLight
                              : const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          settings.isGmailConnected
                              ? 'Connected'
                              : 'Pending Setup',
                          style: AppTypography.caption.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: settings.isGmailConnected
                                ? AppColors.doneGreenDark
                                : const Color(0xFFE65100),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Cloudflare Workers (Free Tier) + Gemini API (Free) + FCM Push. No credit card required.',
                    style: AppTypography.bodyMuted.copyWith(fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'gmail.modify scope: moves to Trash only after your confirmation. Never permanently deletes or sends replies.',
                    style: AppTypography.caption.copyWith(
                      fontSize: 11,
                      color: AppColors.doneGreenDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _workerUrlController,
                    decoration: const InputDecoration(
                      labelText: 'Cloudflare Worker URL (optional until deploy)',
                      hintText: 'https://ourday-email-worker.yourname.workers.dev',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Automatic Background Sync',
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    subtitle: Text(
                      'Runs on schedule even when app is closed',
                      style: AppTypography.caption.copyWith(fontSize: 11),
                    ),
                    value: _autoSync,
                    activeTrackColor: AppColors.primaryBlue,
                    onChanged: (val) => setState(() => _autoSync = val),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Personalized AI Instructions
            const Text(
              'Personalized AI Instructions',
              style: AppTypography.heading3,
            ),
            const SizedBox(height: 4),
            Text(
              'Write rules in plain language. AI applies them to every incoming email.',
              style: AppTypography.bodyMuted.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: TextField(
                controller: _instructionsController,
                maxLines: 6,
                decoration: const InputDecoration(
                  hintText:
                      'e.g. Whenever I receive a job or interview email, notify me immediately...',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.all(14),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _quickSuggestions
                  .map(
                    (s) => ActionChip(
                      label: Text(
                        '+ $s',
                        style: const TextStyle(fontSize: 11),
                      ),
                      onPressed: () => _appendSuggestion(s),
                    ),
                  )
                  .toList(),
            ),

            const SizedBox(height: 20),

            // Category Notification Toggles
            const Text(
              'Notifications by Category',
              style: AppTypography.heading3,
            ),
            const SizedBox(height: 4),
            Text(
              'Social Media and Promotions are silenced by default.',
              style: AppTypography.bodyMuted.copyWith(fontSize: 12),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                children: EmailCategory.values.map((cat) {
                  final enabled = _notifPrefs[cat.name] ?? cat.defaultNotify;
                  return SwitchListTile.adaptive(
                    secondary: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: cat.bgColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(cat.icon, color: cat.color, size: 18),
                    ),
                    title: Text(
                      cat.label,
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    value: enabled,
                    activeTrackColor: AppColors.primaryBlue,
                    onChanged: (val) =>
                        setState(() => _notifPrefs[cat.name] = val),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 22),

            AppPrimaryButton(
              label: 'Save AI Preferences',
              icon: Icons.check_rounded,
              isLoading: _saving,
              onPressed: () => _save(activeUid, settings),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
