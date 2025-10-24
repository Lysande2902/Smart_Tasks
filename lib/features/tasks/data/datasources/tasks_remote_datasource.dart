import 'package:smart_task_manager/core/network/dio_client.dart';
import 'package:smart_task_manager/core/network/network_exceptions.dart';
import 'package:smart_task_manager/features/tasks/data/models/task_model.dart';

class TasksRemoteDataSource {
  TasksRemoteDataSource(this._dioClient);
  final DioClient _dioClient;
  
  // Normaliza la respuesta de JSONPlaceholder al formato de TaskModel
  Map<String, dynamic> _normalizePostJson(Map<String, dynamic> json) {
    return {
      'id': json['id'],
      'title': json['title'] ?? '',
      // JSONPlaceholder usa 'body'; si no existe, intenta 'description'
      'description': json['body'] ?? json['description'] ?? '',
      // JSONPlaceholder no tiene 'completed'; por defecto false
      'completed': json['completed'] ?? false,
    };
  }
  
  // POST: Create a new task
  Future<TaskModel> createTask(TaskModel task) async {
    final response = await _dioClient.post(
      '/posts', // JSONPlaceholder endpoint
      // JSONPlaceholder espera 'title' y 'body'
      data: {
        'title': task.title,
        'body': task.description,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return TaskModel.fromJson(_normalizePostJson(data));
    }
    throw NetworkException('Unexpected response format');
  }
  
  // GET: Fetch task details
  Future<TaskModel> getTaskDetails(int taskId) async {
    final response = await _dioClient.get('/posts/$taskId');
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return TaskModel.fromJson(_normalizePostJson(data));
    }
    throw NetworkException('Unexpected response format');
  }
  
  // GET: Fetch all tasks
  Future<List<TaskModel>> getAllTasks() async {
    final response = await _dioClient.get('/posts');
    final data = response.data;
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(
            (json) => TaskModel.fromJson(
              _normalizePostJson(json),
            ),
          )
          .toList();
    }
    throw NetworkException('Unexpected response format');
  }

  // DELETE: Remove a task
  Future<void> deleteTask(int taskId) async {
    await _dioClient.delete('/posts/$taskId');
    // JSONPlaceholder returns empty response for DELETE
  }

  // PUT: Update an existing task
  Future<TaskModel> updateTask(TaskModel task) async {
    final response = await _dioClient.put(
      '/posts/${task.id}',
      data: {
        'id': task.id,
        'title': task.title,
        'body': task.description,
        'completed': task.completed,
      },
    );
    final data = response.data;
    if (data is Map<String, dynamic>) {
      // JSONPlaceholder returns a new ID, but it's not the one from the task.
      // It's usually 101. Let's keep the original task's id if it exists.
      data['id'] = task.id ?? data['id'];
      // JSONPlaceholder's PUT response doesn't include 'completed'. Preserve it.
      data['completed'] = task.completed;
      return TaskModel.fromJson(_normalizePostJson(data));
    }
    throw NetworkException('Unexpected response format');
  }
}
