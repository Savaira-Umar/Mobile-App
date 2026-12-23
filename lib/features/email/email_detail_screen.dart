import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_users.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/models/email_model.dart';
import '../../providers/app_providers.dart';
import '../../providers/email_provider.dart';

class EmailDetailScreen extends ConsumerStatefulWidget {
  final EmailItem email;
  final VoidCallback onBack;

  const EmailDetailScreen({
    super.key,
    required this.email,
    required this.onBack,
  });

  @override
  ConsumerState<EmailDetailScreen> createState() => _EmailDetailScreenState();
}

class _EmailDetailScreenState extends ConsumerState<EmailDetailScreen> {
  late EmailItem _email;

  @override
  void initState() {
    super.initState();
    _email = widget.email;
    if (!_email.isRead) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(emailAssistantActionsProvider).toggleRead(_email);
        if (mounted) {
          setState(() => _email = _email.copyWith(isRead: true));
        }
      });
    }
  }

  Future<void> _changeCategory() async {
    final chosen = await showModalBottomSheet<EmailCategory>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        constraints: const BoxConstraints(maxHeight: 520),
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
            Text(
              'Move to Category Folder',
              style: AppTypography.heading2.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: EmailCategory.values.length,
                itemBuilder: (ctx, i) {
                  final cat = EmailCategory.values[i];
                  final isCurrent = cat == _email.category;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: cat.bgColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(cat.icon, color: cat.color, size: 19),
                    ),
                    title: Text(
                      cat.label,
                      style: AppTypography.body.copyWith(
                        fontWeight:
                            isCurrent ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                    trailing: isCurrent
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.primaryBlue,
                          )
                        : null,
                    onTap: () => Navigator.of(ctx).pop(cat),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (chosen == null || chosen == _email.category) return;
    await ref
        .read(emailAssistantActionsProvider)
        .overrideCategory(_email, chosen);
    if (!mounted) return;
    setState(() {
      _email = _email.copyWith(category: chosen, isManuallyCategorized: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('EEE, d MMM yyyy • h:mm a').format(_email.receivedAt);
    final summary = _email.summary;

    return Scaffold(
      backgroundColor: AppColors.bgGradientStart,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
        title: Text(_email.category.shortLabel),
        actions: [
          IconButton(
            tooltip: _email.isImportant ? 'Unmark important' : 'Mark important',
            icon: Icon(
              _email.isImportant
                  ? Icons.star_rounded
                  : Icons.star_outline_rounded,
              color: _email.isImportant
                  ? const Color(0xFFF59E0B)
                  : AppColors.textMuted,
            ),
            onPressed: () async {
              await ref
                  .read(emailAssistantActionsProvider)
                  .toggleImportant(_email);
              if (!mounted) return;
              setState(
                () => _email = _email.copyWith(isImportant: !_email.isImportant),
              );
            },
          ),
          IconButton(
            tooltip: _email.isSaved ? 'Remove from saved' : 'Save email',
            icon: Icon(
              _email.isSaved
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              color:
                  _email.isSaved ? AppColors.primaryBlue : AppColors.textMuted,
            ),
            onPressed: () async {
              await ref.read(emailAssistantActionsProvider).toggleSaved(_email);
              if (!mounted) return;
              setState(() => _email = _email.copyWith(isSaved: !_email.isSaved));
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            // Subject & badges
            Text(
              _email.subject,
              style: AppTypography.heading2.copyWith(fontSize: 19),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                GestureDetector(
                  onTap: _changeCategory,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _email.category.bgColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _email.category.icon,
                          size: 14,
                          color: _email.category.color,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _email.category.label,
                          style: AppTypography.caption.copyWith(
                            color: _email.category.color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.edit_rounded,
                          size: 12,
                          color: _email.category.color,
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _email.priority.bgColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_email.priority.label} Priority',
                    style: AppTypography.caption.copyWith(
                      color: _email.priority.color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Sender info card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.primaryBlueLight,
                    child: Text(
                      _email.senderName.isNotEmpty
                          ? _email.senderName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryBlueDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _email.senderName,
                          style: AppTypography.heading3.copyWith(fontSize: 14.5),
                        ),
                        Text(
                          _email.senderEmail,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateStr,
                          style: AppTypography.caption.copyWith(
                            fontSize: 10.5,
                            color: AppColors.textLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Potential Spam / Phishing Warning Banner
            if (_email.isPotentialSpam || _email.category == EmailCategory.spam)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.dueRedLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.dueRed.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.dueRedDark,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _email.spamReason ??
                            'Marked as Spam / suspicious. Avoid clicking unknown links.',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.dueRedDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // AI Summary Card
            if (summary != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F6FF),
                  borderRadius: AppTheme.cardBorderRadius,
                  border: Border.all(
                    color: AppColors.primaryBlue.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 18,
                          color: AppColors.primaryBlue,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'AI Summary',
                          style: AppTypography.heading3.copyWith(
                            color: AppColors.primaryBlueDark,
                            fontSize: 14.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _SummaryRow(label: 'About', value: summary.about),
                    _SummaryRow(label: 'From', value: summary.sender),
                    _SummaryRow(
                      label: 'Why important',
                      value: summary.whyImportant,
                    ),
                    _SummaryRow(
                      label: 'Action',
                      value: summary.requiredAction,
                    ),
                    _SummaryRow(
                      label: 'Deadline',
                      value: summary.deadline ?? 'Not mentioned',
                      highlight: summary.deadline != null,
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 14),

            // Email Body
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: AppTheme.cardBorderRadius,
                boxShadow: AppTheme.cardShadow,
              ),
              child: SelectableText(
                _email.bodyText.isNotEmpty
                    ? _email.bodyText
                    : _email.bodyPreview,
                style: AppTypography.body.copyWith(height: 1.5),
              ),
            ),

            const SizedBox(height: 14),

            // Action Buttons: Unsubscribe & Move to Trash (with confirmation)
            Row(
              children: [
                if (_email.canUnsubscribe) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final uid = ref.read(authProvider).activeUserId ??
                            AppUsers.savairaUid;
                        final settings =
                            ref.read(emailSettingsProvider(uid)).valueOrNull ??
                                EmailAssistantSettings.defaults(
                                    ownerUserId: uid);
                        final msg = await ref
                            .read(emailAssistantActionsProvider)
                            .unsubscribeFromEmail(
                              email: _email,
                              settings: settings,
                            );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(SnackBar(content: Text(msg)));
                      },
                      icon: const Icon(Icons.unsubscribe_outlined, size: 17),
                      label: const Text('Unsubscribe'),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Move to Gmail Trash?'),
                          content: Text(
                            'Move "${_email.subject}" to Trash? (Recoverable for 30 days)',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(true),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.dueRedDark,
                              ),
                              child: const Text('Move to Trash'),
                            ),
                          ],
                        ),
                      );
                      if (ok != true || !mounted) return;
                      final uid = ref.read(authProvider).activeUserId ??
                          AppUsers.savairaUid;
                      final settings =
                          ref.read(emailSettingsProvider(uid)).valueOrNull ??
                              EmailAssistantSettings.defaults(ownerUserId: uid);
                      await ref
                          .read(emailAssistantActionsProvider)
                          .trashEmails(emails: [_email], settings: settings);
                      if (!mounted) return;
                      widget.onBack();
                    },
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 17,
                      color: AppColors.dueRedDark,
                    ),
                    label: const Text(
                      'Move to Trash',
                      style: TextStyle(color: AppColors.dueRedDark),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Safety notice
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.shield_outlined,
                  size: 14,
                  color: AppColors.textMuted,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Never deletes permanently or sends replies without you.',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          style: AppTypography.body.copyWith(fontSize: 13),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.textNavy,
              ),
            ),
            TextSpan(
              text: value,
              style: TextStyle(
                fontWeight: highlight ? FontWeight.w700 : FontWeight.w400,
                color: highlight ? const Color(0xFFD32F2F) : AppColors.textNavy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
