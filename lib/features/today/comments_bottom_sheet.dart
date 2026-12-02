import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_users.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/models/comment_model.dart';
import '../../domain/models/task_model.dart';
import '../../providers/app_providers.dart';

/// Task Comments modal bottom sheet (S10):
/// - List of persistent comments with author & timestamp
/// - Author can edit/delete their own comments
/// - Send new comment input bar
class CommentsBottomSheet extends ConsumerStatefulWidget {
  final TaskItem task;
  final String currentUserName;

  const CommentsBottomSheet({
    super.key,
    required this.task,
    required this.currentUserName,
  });

  static Future<void> show(
    BuildContext context,
    TaskItem task, {
    required String currentUserName,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: CommentsBottomSheet(
          task: task,
          currentUserName: currentUserName,
        ),
      ),
    );
  }

  @override
  ConsumerState<CommentsBottomSheet> createState() =>
      _CommentsBottomSheetState();
}

class _CommentsBottomSheetState extends ConsumerState<CommentsBottomSheet> {
  final _inputController = TextEditingController();

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _sendComment() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;

    final activeUserId =
        ref.read(authProvider).activeUserId ?? AppUsers.savairaUid;
    final now = DateTime.now();

    final comment = CommentItem(
      id: 'comm_${now.millisecondsSinceEpoch}',
      taskId: widget.task.id,
      authorName: widget.currentUserName,
      authorUserId: activeUserId,
      text: text,
      timestamp: now,
      ownerUserId: widget.task.ownerUserId,
      createdAt: now,
      updatedAt: now,
      updatedBy: activeUserId,
    );

    _inputController.clear();
    await ref
        .read(plannerActionsProvider)
        .addComment(comment, widget.task.ownerUserId);
  }

  Future<void> _editComment(CommentItem comment) async {
    final controller = TextEditingController(text: comment.text);
    final updatedText = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppTheme.cardBorderRadius),
        title: const Text('Edit Note', style: AppTypography.heading3),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Update your note...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (updatedText != null && updatedText.isNotEmpty) {
      await ref.read(plannerActionsProvider).updateComment(
            comment.copyWith(text: updatedText),
          );
    }
  }

  Future<void> _deleteComment(CommentItem comment) async {
    await ref
        .read(plannerActionsProvider)
        .deleteComment(comment, widget.task.ownerUserId);
  }

  @override
  Widget build(BuildContext context) {
    final activeUserId =
        ref.watch(authProvider).activeUserId ?? AppUsers.savairaUid;
    final commentsAsync = ref.watch(commentsProvider(widget.task.id));

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.72,
      ),
      decoration: const BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.circleOutline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: AppColors.primaryBlue,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Notes & Reflections',
                            style: AppTypography.heading3),
                        Text(
                          widget.task.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.primaryBlue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            const Divider(height: 16, color: AppColors.divider),

            // Comments List
            Expanded(
              child: commentsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(child: Text('Error: $err')),
                data: (comments) {
                  if (comments.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'No notes yet. Leave an encouraging message or reflection!',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMuted,
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    itemCount: comments.length,
                    itemBuilder: (context, index) {
                      final c = comments[index];
                      final isMine = c.authorUserId == activeUserId;
                      final formattedTime =
                          DateFormat('d MMM, h:mm a').format(c.timestamp);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isMine
                              ? AppColors.primaryBlueLight.withValues(alpha: 0.6)
                              : AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isMine
                                ? AppColors.primaryBlueBorder
                                : AppColors.borderSubtle,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Wrap(
                                    spacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        c.authorName,
                                        style: AppTypography.caption.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: isMine
                                              ? AppColors.primaryBlueDark
                                              : AppColors.user2Pink,
                                        ),
                                      ),
                                      Text(
                                        '• $formattedTime',
                                        style: AppTypography.caption.copyWith(
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isMine) ...[
                                  GestureDetector(
                                    onTap: () => _editComment(c),
                                    child: const Padding(
                                      padding: EdgeInsets.only(right: 10),
                                      child: Icon(
                                        Icons.edit_outlined,
                                        size: 15,
                                        color: AppColors.primaryBlue,
                                      ),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => _deleteComment(c),
                                    child: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 15,
                                      color: AppColors.dueRed,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(c.text, style: AppTypography.body),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // Input Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                border: Border(top: BorderSide(color: AppColors.divider)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      decoration: InputDecoration(
                        hintText: 'Write a note or encouragement...',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: AppTheme.pillBorderRadius,
                          borderSide:
                              const BorderSide(color: AppColors.borderSubtle),
                        ),
                      ),
                      onSubmitted: (_) => _sendComment(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      gradient: AppColors.primaryButtonGradient,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded,
                          color: Colors.white, size: 18),
                      onPressed: _sendComment,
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
