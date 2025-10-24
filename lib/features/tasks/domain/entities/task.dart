import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hive/hive.dart';

part 'task.freezed.dart';
part 'task.g.dart';

@freezed
@HiveType(typeId: 0)
class Task with _$Task {
  const factory Task({
    @HiveField(0) required String title,
    @HiveField(1) required String description,
    @HiveField(2) int? id,
    @HiveField(3) @Default(false) bool completed,
  }) = _Task;
}
