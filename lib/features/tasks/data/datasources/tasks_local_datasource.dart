import 'package:hive/hive.dart';
import 'package:smart_task_manager/features/tasks/domain/entities/task.dart';

abstract class TasksLocalDataSource {
  Future<List<Task>> getAllTasks();
  Future<Task?> getTask(int id);
  Future<void> saveTask(Task task);
  Future<void> saveTasks(List<Task> tasks);
  Future<void> deleteTask(int id);
  Future<void> clearAll();
}

class TasksLocalDataSourceImpl implements TasksLocalDataSource {
  static const String _boxName = 'tasks';
  Box<Task>? _box;

  Future<Box<Task>> _ensureBox() async {
    if (Hive.isBoxOpen(_boxName)) {
      _box ??= Hive.box<Task>(_boxName);
      return _box!;
    }
    _box = await Hive.openBox<Task>(_boxName);
    return _box!;
  }

  @override
  Future<List<Task>> getAllTasks() async {
    final box = await _ensureBox();
    return box.values.toList();
  }

  @override
  Future<Task?> getTask(int id) async {
    final box = await _ensureBox();
    return box.get(id);
  }

  @override
  Future<void> saveTask(Task task) async {
    if (task.id != null) {
      final box = await _ensureBox();
      await box.put(task.id, task);
    }
  }

  @override
  Future<void> saveTasks(List<Task> tasks) async {
    final taskMap = <int, Task>{};
    for (final task in tasks) {
      if (task.id != null) {
        taskMap[task.id!] = task;
      }
    }
    if (taskMap.isNotEmpty) {
      final box = await _ensureBox();
      await box.putAll(taskMap);
    }
  }

  @override
  Future<void> deleteTask(int id) async {
    final box = await _ensureBox();
    await box.delete(id);
  }

  @override
  Future<void> clearAll() async {
    final box = await _ensureBox();
    await box.clear();
  }
}
