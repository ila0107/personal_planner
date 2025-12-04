import 'package:flutter/material.dart';
import '../userdata/userdata.dart';
import '../../models/task.dart';

// This widget receives userData as a parameter instead of loading it
class TaskBlockList extends StatelessWidget {
  final UserDataModel userData;
  final Function(UserDataModel) onUserDataChanged;

  const TaskBlockList({
    super.key,
    required this.userData,
    required this.onUserDataChanged,
  });

  void _toggleTaskCompletion(int index, bool? value) {
    final tasks = List<Task>.from(userData.tasks);
    tasks[index] = tasks[index].copyWith(completed: value ?? false);
    
    final updatedData = userData.copyWith(tasks: tasks);
    UserDataModel.save(updatedData);
    onUserDataChanged(updatedData);
  }

  @override
  Widget build(BuildContext context) {
    final tasks = userData.sortedTasks; // Get sorted tasks

    if (tasks.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No tasks yet',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Tap + to add your first task',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: tasks.length,
      padding: const EdgeInsets.all(8),
      itemBuilder: (context, index) {
        final task = tasks[index];
        
        // Find the original index in userData.tasks (not sorted)
        final originalIndex = userData.tasks.indexOf(task);

        // === FASTING CHECK ===
        bool fastingBlocked = false;
        
        if (task.type == TaskType.meal && userData.fastingLogic != null) {
          final completedMeals = tasks
              .where((e) => e.type == TaskType.meal && e.completed)
              .toList();
          
          if (completedMeals.isNotEmpty) {
            completedMeals.sort((a, b) => b.time.compareTo(a.time));
            final lastMeal = completedMeals.first;
            fastingBlocked = !userData.fastingLogic!.canEat(lastMeal.time, task.time);
          }
        }
        // ======================

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          elevation: 2,
          child: ListTile(
            leading: _getTaskIcon(task.type),
            title: Text(
              task.name,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                decoration: task.completed ? TextDecoration.lineThrough : null,
                color: task.completed ? Colors.grey : null,
              ),
            ),
            subtitle: _buildSubtitle(task, fastingBlocked),
            trailing: _buildTrailing(task, fastingBlocked, originalIndex),
          ),
        );
      },
    );
  }

  Widget _getTaskIcon(TaskType type) {
    IconData iconData;
    Color color;

    switch (type) {
      case TaskType.meal:
        iconData = Icons.restaurant;
        color = Colors.orange;
        break;
      case TaskType.exercise:
        iconData = Icons.fitness_center;
        color = Colors.green;
        break;
      case TaskType.commute:
        iconData = Icons.directions_car;
        color = Colors.blue;
        break;
      case TaskType.work:
        iconData = Icons.work;
        color = Colors.purple;
        break;
      case TaskType.leisure:
        iconData = Icons.weekend;
        color = Colors.pink;
        break;
      default:
        iconData = Icons.event;
        color = Colors.grey;
    }

    return CircleAvatar(
      backgroundColor: color.withOpacity(0.2),
      child: Icon(iconData, color: color, size: 20),
    );
  }

  Widget _buildSubtitle(Task task, bool fastingBlocked) {
    if (fastingBlocked) {
      return const Text(
        '⛔ CANNOT EAT (fasting period)',
        style: TextStyle(
          color: Colors.red,
          fontWeight: FontWeight.bold,
        ),
      );
    }

    final timeStr = '${task.time.hour}:${task.time.minute.toString().padLeft(2, '0')}';
    
    List<String> details = ['🕒 $timeStr'];

    switch (task.type) {
      case TaskType.meal:
        if (task.kcal != null) {
          details.add('🔥 ${task.kcal!.toStringAsFixed(0)} kcal');
        }
        break;
      case TaskType.exercise:
        if (task.exerciseName != null) {
          details.add('💪 ${task.exerciseName}');
        }
        if (task.kcalBurnt != null) {
          details.add('🔥 -${task.kcalBurnt!.toStringAsFixed(0)} kcal');
        }
        break;
      case TaskType.commute:
        if (task.endTime != null) {
          final endTimeStr = '${task.endTime!.hour}:${task.endTime!.minute.toString().padLeft(2, '0')}';
          details.add('→ $endTimeStr');
        }
        break;
      default:
        break;
    }

    return Text(details.join(' • '));
  }

  Widget? _buildTrailing(Task task, bool fastingBlocked, int originalIndex) {
    if (task.type == TaskType.meal) {
      return Checkbox(
        value: task.completed,
        onChanged: fastingBlocked
            ? null
            : (val) => _toggleTaskCompletion(originalIndex, val),
      );
    }
    
    if (task.type == TaskType.exercise) {
      return IconButton(
        icon: Icon(
          task.completed ? Icons.check_circle : Icons.circle_outlined,
          color: task.completed ? Colors.green : Colors.grey,
        ),
        onPressed: () => _toggleTaskCompletion(originalIndex, !task.completed),
      );
    }

    return null;
  }
}

// Extension method for Task to support copyWith
extension TaskCopyWith on Task {
  Task copyWith({
    String? id,
    String? name,
    TaskType? type,
    DateTime? time,
    DateTime? endTime,
    bool? completed,
    double? kcal,
    List<FoodItem>? foods,
    String? exerciseName,
    double? kcalBurnt,
  }) {
    return Task(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      time: time ?? this.time,
      endTime: endTime ?? this.endTime,
      completed: completed ?? this.completed,
      kcal: kcal ?? this.kcal,
      foods: foods ?? this.foods,
      exerciseName: exerciseName ?? this.exerciseName,
      kcalBurnt: kcalBurnt ?? this.kcalBurnt,
    );
  }
}