// Task Type Enum
enum TaskType {
  meal,
  exercise,
  commute,
  work,
  leisure,
  other,
}

// Food Item Model (for meals)
class FoodItem {
  final String name;
  final double amount; // in grams
  final double kcalPer100g;

  FoodItem({
    required this.name,
    required this.amount,
    required this.kcalPer100g,
  });

  double get totalKcal => (amount / 100) * kcalPer100g;

  Map<String, dynamic> toJson() => {
    'name': name,
    'amount': amount,
    'kcalPer100g': kcalPer100g,
  };

  factory FoodItem.fromJson(Map<String, dynamic> json) => FoodItem(
    name: json['name'],
    amount: json['amount'],
    kcalPer100g: json['kcalPer100g'],
  );
}

// Main Task Model
class Task {
  final String id;
  final String name;
  final TaskType type;
  final DateTime time;
  final DateTime? endTime; // For tasks with duration (commute, work, etc.)
  final bool completed;

  // Meal-specific fields
  final double? kcal;
  final List<FoodItem>? foods;

  // Exercise-specific fields
  final String? exerciseName;
  final double? kcalBurnt;

  Task({
    required this.id,
    required this.name,
    required this.type,
    required this.time,
    this.endTime,
    this.completed = false,
    this.kcal,
    this.foods,
    this.exerciseName,
    this.kcalBurnt,
  });

  // Check if task is currently ongoing
  bool isOngoing(DateTime now) {
    if (endTime == null) {
      // For tasks without end time, consider ongoing if within 1 hour
      final duration = now.difference(time);
      return duration.inMinutes >= 0 && duration.inMinutes <= 60;
    }
    // For tasks with end time, check if now is between start and end
    return now.isAfter(time) && now.isBefore(endTime!);
  }

  // Check if task is upcoming (in the future)
  bool isUpcoming(DateTime now) {
    return time.isAfter(now);
  }

  // Check if task is past
  bool isPast(DateTime now) {
    if (endTime != null) {
      return endTime!.isBefore(now);
    }
    // For tasks without end time, consider past if more than 1 hour ago
    return now.difference(time).inMinutes > 60;
  }

  // JSON serialization
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.toString().split('.').last,
    'time': time.toIso8601String(),
    'endTime': endTime?.toIso8601String(),
    'completed': completed,
    'kcal': kcal,
    'foods': foods?.map((f) => f.toJson()).toList(),
    'exerciseName': exerciseName,
    'kcalBurnt': kcalBurnt,
  };

  factory Task.fromJson(Map<String, dynamic> json) => Task(
    id: json['id'],
    name: json['name'],
    type: TaskType.values.firstWhere(
      (e) => e.toString().split('.').last == json['type'],
    ),
    time: DateTime.parse(json['time']),
    endTime: json['endTime'] != null ? DateTime.parse(json['endTime']) : null,
    completed: json['completed'] ?? false,
    kcal: json['kcal']?.toDouble(),
    foods: json['foods'] != null
        ? (json['foods'] as List).map((f) => FoodItem.fromJson(f)).toList()
        : null,
    exerciseName: json['exerciseName'],
    kcalBurnt: json['kcalBurnt']?.toDouble(),
  );

  // Copy with method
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