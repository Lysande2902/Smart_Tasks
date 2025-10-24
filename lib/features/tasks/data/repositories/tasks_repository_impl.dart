import 'package:smart_task_manager/core/network/network_exceptions.dart';
import 'package:smart_task_manager/features/tasks/data/datasources/tasks_local_datasource.dart';
import 'package:smart_task_manager/features/tasks/data/datasources/tasks_remote_datasource.dart';
import 'package:smart_task_manager/features/tasks/data/models/task_model.dart';
import 'package:smart_task_manager/features/tasks/domain/entities/task.dart';
import 'package:smart_task_manager/features/tasks/domain/repositories/tasks_repository.dart';

class TasksRepositoryImpl implements TasksRepository {
  TasksRepositoryImpl(this._remoteDataSource, this._localDataSource);
  final TasksRemoteDataSource _remoteDataSource;
  final TasksLocalDataSource _localDataSource;

  @override
  Future<Task> createTask(Task task) async {
    try {
      final taskModel = await _remoteDataSource.createTask(
        TaskModel(
          title: task.title,
          description: task.description,
          completed: task.completed,
        ),
      );
      final created = Task(
        id: taskModel.id,
        title: taskModel.title,
        description: taskModel.description,
        completed: taskModel.completed,
      );
      await _localDataSource.saveTask(created);
      return created;
    } on NetworkException {
      rethrow;
    } catch (e) {
      throw NetworkException('Failed to create task: $e');
    }
  }

  @override
  Future<Task> getTaskDetails(int taskId) async {
    try {
      final taskModel = await _remoteDataSource.getTaskDetails(taskId);
      final task = Task(
        id: taskModel.id,
        title: taskModel.title,
        description: taskModel.description,
        completed: taskModel.completed,
      );
      await _localDataSource.saveTask(task);
      return task;
    } on NetworkException {
      // Fallback to local cache
      final cached = await _localDataSource.getTask(taskId);
      if (cached != null) return cached;
      rethrow;
    } catch (e) {
      throw NetworkException('Failed to fetch task: $e');
    }
  }

  @override
  Future<List<Task>> getAllTasks() async {
    try {
      final models = await _remoteDataSource.getAllTasks();
      final tasks = models
          .map(
            (m) => Task(
              id: m.id,
              title: m.title,
              description: m.description,
              completed: m.completed,
            ),
          )
          .toList();
      await _localDataSource.saveTasks(tasks);
      return tasks;
    } on NetworkException {
      // Fallback to local cache
      return _localDataSource.getAllTasks();
    } catch (e) {
      throw NetworkException('Failed to fetch tasks: $e');
    }
  }

  @override
  Future<void> deleteTask(int taskId) async {
    try {
      await _remoteDataSource.deleteTask(taskId);
      await _localDataSource.deleteTask(taskId);
    } on NetworkException {
      rethrow;
    } catch (e) {
      throw NetworkException('Failed to delete task: $e');
    }
  }

  @override
  Future<Task> updateTask(Task task) async {
    try {
      final taskModel = await _remoteDataSource.updateTask(
        TaskModel(
          id: task.id,
          title: task.title,
          description: task.description,
          completed: task.completed,
        ),
      );
      final updated = Task(
        id: taskModel.id,
        title: taskModel.title,
        description: taskModel.description,
        completed: taskModel.completed,
      );
      await _localDataSource.saveTask(updated);
      return updated;
    } on NetworkException {
      rethrow;
    } catch (e) {
      throw NetworkException('Failed to update task: $e');
    }
  }
}
