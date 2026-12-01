import '../models/comment_model.dart';

abstract class CommentRepository {
  Future<List<CommentItem>> getComments(String taskId);
  Future<void> addComment(CommentItem comment);
  Future<void> deleteComment(String commentId);
  Future<void> updateComment(CommentItem comment);
}
