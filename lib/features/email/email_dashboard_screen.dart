import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_users.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/empty_state.dart';
import '../../domain/models/email_model.dart';
import '../../providers/app_providers.dart';
import '../../providers/email_provider.dart';

class EmailDashboardScreen extends ConsumerStatefulWidget {
  final ValueChanged<EmailItem> onOpenEmail;
  final VoidCallback onOpenSettings;

  const EmailDashboardScreen({
    super.key,
    required this.onOpenEmail,
    required this.onOpenSettings,
  });

  @override
  ConsumerState<EmailDashboardScreen> createState() =>
      _EmailDashboardScreenState();
}

class _EmailDashboardScreenState extends ConsumerState<EmailDashboardScreen> {
  final _searchController = TextEditingController();
  final _commandController = TextEditingController();
  String _searchQuery = '';
  EmailCategory? _selectedCategory;
  String _selectedFilter = 'all'; // all, urgent, high, medium, low, important, saved

  @override
  void dispose() {
    _searchController.dispose();
    _commandController.dispose();
    super.dispose();
  }

  /// Parses natural language bulk commands safely (e.g., "delete facebook emails",
  /// "promotions delete karo", "spam clean karo") and ALWAYS asks confirmation.
  Future<void> _handleSmartCommand(
    String rawCommand,
    List<EmailItem> allEmails,
    EmailAssistantSettings settings,
  ) async {
    final cmd = rawCommand.trim().toLowerCase();
    if (cmd.isEmpty) return;

    final isDeleteIntent = cmd.contains('delete') ||
        cmd.contains('trash') ||
        cmd.contains('remove') ||
        cmd.contains('clean') ||
        cmd.contains('delte') ||
        cmd.contains('hatado') ||
        cmd.contains('saaf');

    if (!isDeleteIntent) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 3),
            content: Text(
              'Try: "delete facebook emails", "clean spam", or "delete promotions"',
            ),
          ),
        );
      return;
    }

    List<EmailItem> matched = [];
    String matchLabel = '';

    for (final cat in EmailCategory.values) {
      if (cmd.contains(cat.shortLabel.toLowerCase()) ||
          cmd.contains(cat.name.toLowerCase())) {
        matched = allEmails.where((e) => e.category == cat).toList();
        matchLabel = cat.label;
        break;
      }
    }

    if (matched.isEmpty) {
      // Match specific sender/keyword mentioned in command
      final stopWords = {
        'delete', 'trash', 'remove', 'clean', 'delte', 'all', 'emails', 'email',
        'wali', 'sari', 'saari', 'folder', 'ki', 'ka', 'ke', 'karo', 'do', 'se',
        'my', 'the', 'from', 'of', 'in', 'this', 'is', 'hatado', 'saaf', 'please',
      };
      final keywords = cmd
          .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
          .split(RegExp(r'\s+'))
          .where((w) => w.length >= 3 && !stopWords.contains(w))
          .toList();

      if (keywords.isNotEmpty) {
        matched = allEmails.where((e) {
          final hay =
              '${e.senderName} ${e.senderEmail} ${e.subject}'.toLowerCase();
          return keywords.any((k) => hay.contains(k));
        }).toList();
        matchLabel = keywords.join(' ');
      }
    }

    if (matched.isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            content: Text('No matching emails found for that command.'),
          ),
        );
      return;
    }

    await _confirmBulkTrash(matched, matchLabel, settings);
  }

  Future<void> _confirmBulkTrash(
    List<EmailItem> targets,
    String label,
    EmailAssistantSettings settings,
  ) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        constraints: const BoxConstraints(maxHeight: 420),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(
                  Icons.delete_sweep_rounded,
                  color: AppColors.dueRedDark,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Move ${targets.length} emails to Trash?',
                    style: AppTypography.heading2.copyWith(fontSize: 17.5),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Matched "$label". Emails go to Gmail Trash (30-day recoverable, never hard-deleted).',
              style: AppTypography.bodyMuted.copyWith(fontSize: 12.5),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: targets.length > 5 ? 5 : targets.length,
                itemBuilder: (_, i) {
                  final e = targets[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• ${e.senderName}: ${e.subject}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(fontSize: 12),
                    ),
                  );
                },
              ),
            ),
            if (targets.length > 5)
              Text(
                '...and ${targets.length - 5} more',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                  fontStyle: FontStyle.italic,
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.dueRedDark,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Move to Trash'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    _commandController.clear();
    final msg = await ref
        .read(emailAssistantActionsProvider)
        .trashEmails(emails: targets, settings: settings);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          content: Text(msg),
          backgroundColor: AppColors.primaryBlueDark,
        ),
      );
  }

  void _showConnectGmailSetupDialog(
    EmailAssistantSettings settings,
    String activeUid,
  ) {
    final workerUrl = settings.backendWorkerUrl?.trim() ?? '';
    final hasWorker = workerUrl.isNotEmpty;
    final oauthUrl = hasWorker
        ? '${workerUrl.replaceAll(RegExp(r'/$'), '')}/oauth/start?uid=$activeUid'
        : '';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderSubtle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(
                    Icons.mail_lock_rounded,
                    color: AppColors.primaryBlue,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Connect Gmail (Free Setup)',
                      style: AppTypography.heading2.copyWith(fontSize: 18),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                hasWorker
                    ? 'Backend URL is saved! Copy the link below and open it in Chrome to authorize your Gmail:'
                    : 'Your real Gmail account will NOT be connected until you deploy the free backend and save the Worker URL:',
                style: AppTypography.bodyMuted.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 14),
              if (hasWorker) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F6FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primaryBlue.withValues(alpha: 0.3),
                    ),
                  ),
                  child: SelectableText(
                    oauthUrl,
                    style: AppTypography.caption.copyWith(
                      fontSize: 11.5,
                      color: AppColors.primaryBlueDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: oauthUrl));
                      if (!ctx.mounted) return;
                      Navigator.of(ctx).pop();
                      if (!mounted) return;
                      ScaffoldMessenger.of(context)
                        ..clearSnackBars()
                        ..showSnackBar(
                          const SnackBar(
                            duration: Duration(seconds: 3),
                            content: Text(
                              'OAuth link copied! Paste in Chrome to connect Gmail.',
                            ),
                            backgroundColor: AppColors.primaryBlueDark,
                          ),
                        );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Copy Connect Gmail Link'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ] else ...[
                const _SetupStep(
                  number: '1',
                  title: 'Cloudflare Workers (Free Tier)',
                  subtitle:
                      'Stores OAuth refresh token securely & runs scheduled sync every 10 min.',
                ),
                const _SetupStep(
                  number: '2',
                  title: 'Google Cloud OAuth (gmail.modify)',
                  subtitle:
                      'Allows reading, Spam check & confirmed Move to Trash. No password stored.',
                ),
                const _SetupStep(
                  number: '3',
                  title: 'Gemini API Key (Free Tier)',
                  subtitle:
                      'Classifies emails into 13 folders (incl. Spam), sets priority & summaries.',
                ),
                const _SetupStep(
                  number: '4',
                  title: 'Paste Worker URL in Settings',
                  subtitle:
                      'Tap "Configure Backend" below to enter your deployed Worker URL.',
                ),
                const SizedBox(height: 12),
              ],
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.doneGreenLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.shield_rounded,
                      color: AppColors.doneGreenDark,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Safety Guarantee: Never permanently deletes emails or sends replies.',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.doneGreenDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Close'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        widget.onOpenSettings();
                      },
                      icon: const Icon(Icons.tune_rounded, size: 17),
                      label: const Text('Configure'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<EmailItem> _applyFilters(List<EmailItem> emails) {
    final q = _searchQuery.trim().toLowerCase();
    return emails.where((e) {
      if (_selectedCategory != null && e.category != _selectedCategory) {
        return false;
      }
      if (_selectedFilter == 'important' && !e.isImportant) return false;
      if (_selectedFilter == 'saved' && !e.isSaved) return false;
      if (_selectedFilter == 'urgent' && e.priority != EmailPriority.urgent) {
        return false;
      }
      if (_selectedFilter == 'high' && e.priority != EmailPriority.high) {
        return false;
      }
      if (_selectedFilter == 'medium' && e.priority != EmailPriority.medium) {
        return false;
      }
      if (_selectedFilter == 'low' && e.priority != EmailPriority.low) {
        return false;
      }
      if (q.isNotEmpty) {
        final match = e.subject.toLowerCase().contains(q) ||
            e.senderName.toLowerCase().contains(q) ||
            e.senderEmail.toLowerCase().contains(q) ||
            e.bodyPreview.toLowerCase().contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final activeUid =
        ref.watch(authProvider).activeUserId ?? AppUsers.savairaUid;
    final emailsAsync = ref.watch(emailItemsProvider(activeUid));
    final settingsAsync = ref.watch(emailSettingsProvider(activeUid));

    final allEmails = emailsAsync.valueOrNull ?? const <EmailItem>[];
    final settings = settingsAsync.valueOrNull ??
        EmailAssistantSettings.defaults(ownerUserId: activeUid);

    final totalUnread = allEmails.where((e) => !e.isRead).length;
    final importantCount = allEmails.where((e) => e.isImportant).length;
    final jobsCount = allEmails
        .where(
          (e) =>
              e.category == EmailCategory.jobsInternships ||
              e.category == EmailCategory.interviews,
        )
        .length;
    final deadlinesCount = allEmails.where((e) => e.hasDeadline).length;

    final unreadByCategory = <EmailCategory, int>{};
    for (final cat in EmailCategory.values) {
      unreadByCategory[cat] =
          allEmails.where((e) => e.category == cat && !e.isRead).length;
    }

    final filtered = _applyFilters(allEmails);

    return SafeArea(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Email Assistant',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.heading1.copyWith(fontSize: 21),
                    ),
                    Text(
                      settings.isGmailConnected
                          ? (settings.connectedEmail ?? 'Gmail Connected')
                          : 'Gmail not connected yet',
                      style: AppTypography.caption.copyWith(
                        color: settings.isGmailConnected
                            ? AppColors.doneGreenDark
                            : AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'AI Email Settings',
                onPressed: widget.onOpenSettings,
                icon: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.cardWhite,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.borderSubtle.withValues(alpha: 0.7),
                    ),
                  ),
                  child: const Icon(
                    Icons.tune_rounded,
                    size: 19,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Connect Gmail Card (when not connected)
          if (!settings.isGmailConnected) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFEAF2FF), Color(0xFFF6F9FF)],
                ),
                borderRadius: AppTheme.cardBorderRadius,
                border: Border.all(
                  color: AppColors.primaryBlue.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.mark_email_read_rounded,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Connect Gmail (OAuth)',
                          style: AppTypography.heading3.copyWith(fontSize: 13.5),
                        ),
                        Text(
                          settings.backendWorkerUrl?.isNotEmpty == true
                              ? 'Tap Connect to authorize your Gmail'
                              : 'Configure free backend URL first',
                          style: AppTypography.caption.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  ElevatedButton(
                    onPressed: () =>
                        _showConnectGmailSetupDialog(settings, activeUid),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      settings.backendWorkerUrl?.isNotEmpty == true
                          ? 'Connect'
                          : 'Setup',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // 2x2 Dashboard Stats Grid
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Unread',
                  count: totalUnread,
                  icon: Icons.mark_email_unread_rounded,
                  color: AppColors.primaryBlue,
                  onTap: () => setState(() {
                    _selectedCategory = null;
                    _selectedFilter = 'all';
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  label: 'Important',
                  count: importantCount,
                  icon: Icons.star_rounded,
                  color: const Color(0xFFF59E0B),
                  onTap: () => setState(() {
                    _selectedCategory = null;
                    _selectedFilter = 'important';
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Jobs & Interviews',
                  count: jobsCount,
                  icon: Icons.work_rounded,
                  color: const Color(0xFFD32F2F),
                  onTap: () => setState(() {
                    _selectedCategory = EmailCategory.jobsInternships;
                    _selectedFilter = 'all';
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  label: 'Deadlines',
                  count: deadlinesCount,
                  icon: Icons.alarm_rounded,
                  color: const Color(0xFF6A1B9A),
                  onTap: () => setState(() {
                    _selectedCategory = null;
                    _selectedFilter = 'urgent';
                  }),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Smart AI Command Bar (e.g., "Delete Facebook emails")
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F6FF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.primaryBlue.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 18,
                  color: AppColors.primaryBlue,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _commandController,
                    textInputAction: TextInputAction.send,
                    decoration: const InputDecoration(
                      hintText:
                          'Command: "delete facebook emails" or "clean spam"',
                      hintStyle: TextStyle(fontSize: 12),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      isDense: true,
                    ),
                    onSubmitted: (val) =>
                        _handleSmartCommand(val, allEmails, settings),
                  ),
                ),
                IconButton(
                  tooltip: 'Run command (asks confirmation)',
                  icon: const Icon(
                    Icons.send_rounded,
                    size: 18,
                    color: AppColors.primaryBlue,
                  ),
                  onPressed: () => _handleSmartCommand(
                    _commandController.text,
                    allEmails,
                    settings,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Search Bar
          TextField(
            controller: _searchController,
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: 'Search emails, senders, subjects...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.primaryBlue,
                size: 20,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Priority & Quick Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                for (final entry in const <String, String>{
                  'all': 'All',
                  'urgent': 'Urgent',
                  'high': 'High',
                  'medium': 'Medium',
                  'low': 'Low',
                  'important': 'Important',
                  'saved': 'Saved',
                }.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        entry.value,
                        style: const TextStyle(fontSize: 12),
                      ),
                      selected: _selectedFilter == entry.key,
                      onSelected: (_) =>
                          setState(() => _selectedFilter = entry.key),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Category Folders Horizontal Strip
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Folders', style: AppTypography.heading3),
              if (_selectedCategory != null)
                GestureDetector(
                  onTap: () => setState(() => _selectedCategory = null),
                  child: Text(
                    'Show all',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: EmailCategory.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = EmailCategory.values[index];
                final unread = unreadByCategory[cat] ?? 0;
                final isSelected = _selectedCategory == cat;
                return GestureDetector(
                  onTap: () => setState(
                    () => _selectedCategory = isSelected ? null : cat,
                  ),
                  child: Container(
                    width: 84,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? cat.color : AppColors.cardWhite,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? cat.color
                            : AppColors.borderSubtle.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              cat.icon,
                              size: 22,
                              color: isSelected ? Colors.white : cat.color,
                            ),
                            if (unread > 0)
                              Positioned(
                                right: -8,
                                top: -6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.dueRed,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '$unread',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color:
                                          isSelected ? cat.color : Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          cat.shortLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color:
                                isSelected ? Colors.white : AppColors.textNavy,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          // Recent / Filtered Emails
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _selectedCategory != null
                      ? _selectedCategory!.label
                      : 'Recent Emails',
                  style: AppTypography.heading3,
                ),
              ),
              if (_selectedCategory != null && filtered.isNotEmpty)
                TextButton.icon(
                  onPressed: () => _confirmBulkTrash(
                    filtered,
                    _selectedCategory!.label,
                    settings,
                  ),
                  icon: const Icon(
                    Icons.delete_sweep_outlined,
                    size: 16,
                    color: AppColors.dueRedDark,
                  ),
                  label: const Text(
                    'Trash folder',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.dueRedDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              Text(
                '${filtered.length} emails',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (emailsAsync.isLoading && allEmails.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filtered.isEmpty)
            EmptyStateWidget(
              title: allEmails.isEmpty
                  ? 'No emails synced yet'
                  : 'No emails match this filter',
              message: allEmails.isEmpty
                  ? 'Tap "Setup" above to review the free backend configuration before connecting your Gmail.'
                  : 'Try clearing search or choosing another folder.',
            )
          else
            ...filtered.map(
              (email) => _EmailListCard(
                email: email,
                onTap: () => widget.onOpenEmail(email),
                onToggleSave: () =>
                    ref.read(emailAssistantActionsProvider).toggleSaved(email),
              ),
            ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _StatCard({
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.cardShadow,
          border: Border.all(
            color: AppColors.borderSubtle.withValues(alpha: 0.6),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count',
                    style: AppTypography.heading2.copyWith(fontSize: 18),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      fontSize: 10.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmailListCard extends StatelessWidget {
  final EmailItem email;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;

  const _EmailListCard({
    required this.email,
    required this.onTap,
    required this.onToggleSave,
  });

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('d MMM').format(email.receivedAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: AppTheme.cardBorderRadius,
        boxShadow: AppTheme.cardShadow,
        border: Border.all(
          color: !email.isRead
              ? AppColors.primaryBlue.withValues(alpha: 0.35)
              : AppColors.borderSubtle.withValues(alpha: 0.6),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppTheme.cardBorderRadius,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: email.category.bgColor,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    email.category.icon,
                    color: email.category.color,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (!email.isRead)
                            Container(
                              width: 7,
                              height: 7,
                              margin: const EdgeInsets.only(right: 5),
                              decoration: const BoxDecoration(
                                color: AppColors.primaryBlue,
                                shape: BoxShape.circle,
                              ),
                            ),
                          Expanded(
                            child: Text(
                              email.senderName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.caption.copyWith(
                                fontWeight: !email.isRead
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: AppColors.textNavy,
                              ),
                            ),
                          ),
                          Text(
                            dateLabel,
                            style: AppTypography.caption.copyWith(
                              fontSize: 10.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email.subject,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body.copyWith(
                          fontWeight: !email.isRead
                              ? FontWeight.w800
                              : FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email.bodyPreview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyMuted.copyWith(fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: email.priority.bgColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              email.priority.label,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: email.priority.color,
                              ),
                            ),
                          ),
                          if (email.hasDeadline)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.dueRedLight,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Due: ${email.summary!.deadline}',
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.dueRedDark,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: Icon(
                    email.isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 19,
                    color: email.isSaved
                        ? AppColors.primaryBlue
                        : AppColors.textLight,
                  ),
                  onPressed: onToggleSave,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SetupStep extends StatelessWidget {
  final String number;
  final String title;
  final String subtitle;

  const _SetupStep({
    required this.number,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: AppColors.primaryBlueLight,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryBlueDark,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                Text(
                  subtitle,
                  style: AppTypography.bodyMuted.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
