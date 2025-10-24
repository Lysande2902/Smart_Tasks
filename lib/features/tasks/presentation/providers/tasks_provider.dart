// ignore_for_file: document_ignores, lines_longer_than_80_chars

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_task_manager/core/network/dio_client.dart';
import 'package:smart_task_manager/features/tasks/data/datasources/tasks_remote_datasource.dart';
import 'package:smart_task_manager/features/tasks/data/datasources/tasks_local_datasource.dart';
import 'package:smart_task_manager/features/tasks/data/repositories/tasks_repository_impl.dart';
import 'package:smart_task_manager/features/tasks/domain/entities/task.dart';
import 'package:smart_task_manager/features/tasks/domain/repositories/tasks_repository.dart';

final Provider<DioClient> dioClientProvider = Provider((ref) => DioClient());

final Provider<TasksRemoteDataSource> tasksRemoteDataSourceProvider =
    Provider(
  (ref) => TasksRemoteDataSource(ref.watch(dioClientProvider)),
);

final Provider<TasksLocalDataSource> tasksLocalDataSourceProvider = Provider(
  (ref) => TasksLocalDataSourceImpl(),
);

final Provider<TasksRepository> tasksRepositoryProvider =
    Provider<TasksRepository>(
  (ref) => TasksRepositoryImpl(
    ref.watch(tasksRemoteDataSourceProvider),
    ref.watch(tasksLocalDataSourceProvider),
  ),
);

final StateNotifierProvider<TasksNotifier, AsyncValue<List<Task>>>
    tasksProvider = StateNotifierProvider<TasksNotifier,
        AsyncValue<List<Task>>>(
  (ref) => TasksNotifier(ref.watch(tasksRepositoryProvider), ref),
);
final FutureProviderFamily<Task, int> taskDetailsProvider =
    FutureProvider.family<Task, int>((ref, id) async {
  final repo = ref.watch(tasksRepositoryProvider);
  return repo.getTaskDetails(id);
});

class TasksNotifier extends StateNotifier<AsyncValue<List<Task>>> {
  TasksNotifier(this._repository, this._ref)
      : super(const AsyncValue.loading()) {
    unawaited(_loadAllTasks());
  }
  final TasksRepository _repository;
  final Ref _ref;

  Future<void> _loadAllTasks() async {
    // 1) Primer paint con caché local si existe
    try {
      final local = await _ref.read(tasksLocalDataSourceProvider).getAllTasks();
      if (local.isNotEmpty) {
        state = AsyncValue.data(_sortTasks(local));
      }
    } catch (_) {
      // Ignorar errores de caché para no bloquear
    }

    // 2) Refrescar desde remoto (con fallback a caché en repo)
    try {
      final remote = await _repository.getAllTasks();
      state = AsyncValue.data(_sortTasks(remote));
    } on Exception catch (e, st) {
      // Si no teníamos nada en pantalla, mostrar error
      final current = state.value;
      if (current == null || current.isEmpty) {
        state = AsyncValue.error(e, st);
      }
    }
  }

  List<Task> _sortTasks(List<Task> tasks) {
    return List<Task>.from(tasks)
      ..sort((a, b) {
        if (a.completed && !b.completed) return 1;
        if (!a.completed && b.completed) return -1;
        return 0;
      });
  }

  Future<void> refresh() async => _loadAllTasks();

  Future<Task> createTask(String title, String description) async {
    // Inserción optimista inmediata
    final tempId = -DateTime.now().millisecondsSinceEpoch;
    final optimistic = Task(id: tempId, title: title, description: description);
    state = state.whenData((list) => _sortTasks([optimistic, ...list]));

    try {
      final created = await _repository.createTask(
        Task(title: title, description: description),
      );
      // Reemplazar el temporal por la creada real
      state = state.whenData(
        (list) => _sortTasks(
          list.map((t) => t.id == tempId ? created : t).toList(),
        ),
      );
      return created;
    } on Exception catch (e) {
      // Quitar el temporal si falla
      state = state.whenData(
        (list) => list.where((t) => t.id != tempId).toList(),
      );
      state = AsyncValue.error(e, StackTrace.current);
      rethrow;
    }
  }

  Future<void> toggleCompleted(int id) async {
    final current = state.value;
    if (current == null) return;
    final index = current.indexWhere((t) => t.id == id);
    if (index == -1) return;
    final original = current[index];
    final optimistic = original.copyWith(completed: !original.completed);

    // Optimistic UI update
    final optimisticList = [...current];
    optimisticList[index] = optimistic;
    state = AsyncValue.data(optimisticList);

    try {
      final persisted = await _repository.updateTask(optimistic);
      state = state.whenData(
        (list) => list.map((t) => t.id == id ? persisted : t).toList(),
      );
    } on Exception catch (e) {
      // Revert on failure
      state = AsyncValue.data(current);
      state = AsyncValue.error(e, StackTrace.current);
      rethrow;
    }
  }

  Future<void> deleteTask(int taskId) async {
    try {
      await _repository.deleteTask(taskId);
      state = state.whenData((list) => list.where((t) => t.id != taskId).toList());
    } on Exception catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
      rethrow;
    }
  }

  Future<Task> updateTask(Task task) async {
    try {
      final updated = await _repository.updateTask(task);
      state = state.whenData((list) =>
          _sortTasks(list.map((t) => t.id == updated.id ? updated : t).toList()));
      return updated;
    } on Exception catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
      rethrow;
    }
  }
}
