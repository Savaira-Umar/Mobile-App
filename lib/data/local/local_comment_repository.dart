import '../../domain/models/comment_model.dart';
import '../../domain/repositories/comment_repository.dart';
import '../../domain/repositories/task_repository.dart';
import 'local_json_storage.dart';

class LocalCommentRepository implements CommentRepository {
  static const String _filename = 'comments.json';
  final TaskRepository _taskRepository;
  List<CommentItem>? _cachedComments;

  LocalCommentRepository({required TaskRepository taskRepository})
      : _taskRepository = taskRepository;

  Future<List<CommentItem>> _ensureLoaded() async {
    if (_cachedComments != null) return _cachedComments!;

    final data = await LocalJsonStorage.readJson(_filename);
    if (data is List) {
      _cachedComments = data
          .map((item) => CommentItem.fromJson(Map<String, dynamic>.from(item as Map)))
          .where((c) => !c.deleted)
          .toList();
    } else {
      _cachedComments = [];
      await _persist();
    }
    return _cachedComments!;
  }

  Future<void> _persist() async {
    if (_cachedComments == null) return;
    final list = _cachedComments!.map((c) => c.toJson()).toList();
    await LocalJsonStorage.writeJson(_filename, list);
  }

  Future<void> _updateTaskCommentCount(String taskId) async {
    final comments = await getComments(taskId);
    final task = await _taskRepository.getTaskById(taskId);
    if (task != null) {
      await _taskRepository.saveTask(task.copyWith(commentCount: comments.length));
    }
  }

  @override
  Future<List<CommentItem>> getComments(String taskId) async {
    final comments = await _ensureLoaded();
    return comments
        .where((c) => c.taskId == taskId && !c.deleted)
        .toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  }

  @override
  Future<void> addComment(CommentItem comment) async {
    final comments = await _ensureLoaded();
    comments.add(comment);
    await _persist();
    await _updateTaskCommentCount(comment.taskId);
  }

  @override
  Future<void> deleteComment(String commentId) async {
    final comments = await _ensureLoaded();
    final index = comments.indexWhere((c) => c.id == commentId);
    if (index >= 0) {
      final taskId = comments[index].taskId;
      comments[index] = comments[index].copyWith(
        deleted: true,
        updatedAt: DateTime.now(),
        version: comments[index].version + 1,
      );
      await _persist();
      await _updateTaskCommentCount(taskId);
    }
  }

  @override
  Future<void> updateComment(CommentItem comment) async {
    final comments = await _ensureLoaded();
    final index = comments.indexWhere((c) => c.id == comment.id);
    if (index >= 0) {
      comments[index] = comment.copyWith(
        updatedAt: DateTime.now(),
        version: comments[index].version + 1,
      );
      await _persist();
    }
  }
}
