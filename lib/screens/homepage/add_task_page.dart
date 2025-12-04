import 'package:flutter/material.dart';
import '../../models/task.dart';
import '../userdata/userdata.dart';

class AddTaskPage extends StatefulWidget {
  const AddTaskPage({super.key});

  @override
  State<AddTaskPage> createState() => _AddTaskPageState();
}

class _AddTaskPageState extends State<AddTaskPage> {
  final _formKey = GlobalKey<FormState>();
  
  // Form fields
  String _taskName = '';
  TaskType _selectedType = TaskType.meal;
  TimeOfDay _selectedTime = TimeOfDay.now();
  TimeOfDay? _selectedEndTime;
  
  // Meal-specific fields
  final _kcalController = TextEditingController();
  final List<FoodItem> _foodItems = [];
  
  // Exercise-specific fields
  final _exerciseNameController = TextEditingController();
  final _kcalBurntController = TextEditingController();

  @override
  void dispose() {
    _kcalController.dispose();
    _exerciseNameController.dispose();
    _kcalBurntController.dispose();
    super.dispose();
  }

  Future<void> _selectTime(BuildContext context, bool isEndTime) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isEndTime ? (_selectedEndTime ?? _selectedTime) : _selectedTime,
    );
    
    if (picked != null) {
      setState(() {
        if (isEndTime) {
          _selectedEndTime = picked;
        } else {
          _selectedTime = picked;
        }
      });
    }
  }

  Future<void> _saveTask() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    _formKey.currentState!.save();

    // Load current user data
    final userData = await UserDataModel.load();
    
    // Create time with today's date
    final now = DateTime.now();
    final taskTime = DateTime(
      now.year,
      now.month,
      now.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    DateTime? endTime;
    if (_selectedEndTime != null) {
      endTime = DateTime(
        now.year,
        now.month,
        now.day,
        _selectedEndTime!.hour,
        _selectedEndTime!.minute,
      );
    }

    // Check fasting restriction for meal tasks
    if (_selectedType == TaskType.meal && userData.fastingLogic != null) {
      if (!userData.canEatAt(taskTime)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cannot add meal during fasting period!'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }
    }

    // Create new task
    final newTask = Task(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: _taskName,
      type: _selectedType,
      time: taskTime,
      endTime: endTime,
      kcal: _selectedType == TaskType.meal && _kcalController.text.isNotEmpty
          ? double.tryParse(_kcalController.text)
          : null,
      foods: _selectedType == TaskType.meal && _foodItems.isNotEmpty
          ? _foodItems
          : null,
      exerciseName: _selectedType == TaskType.exercise && _exerciseNameController.text.isNotEmpty
          ? _exerciseNameController.text
          : null,
      kcalBurnt: _selectedType == TaskType.exercise && _kcalBurntController.text.isNotEmpty
          ? double.tryParse(_kcalBurntController.text)
          : null,
    );

    // Add task to user data
    final updatedTasks = List<Task>.from(userData.tasks)..add(newTask);
    final updatedData = userData.copyWith(tasks: updatedTasks);
    await UserDataModel.save(updatedData);

    if (mounted) {
      Navigator.pop(context, true); // Return true to indicate task was added
    }
  }

  void _addFoodItem() {
    showDialog(
      context: context,
      builder: (context) {
        final nameController = TextEditingController();
        final amountController = TextEditingController();
        final kcalController = TextEditingController();

        return AlertDialog(
          title: const Text('Add Food Item'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Food Name'),
              ),
              TextField(
                controller: amountController,
                decoration: const InputDecoration(labelText: 'Amount (g)'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: kcalController,
                decoration: const InputDecoration(labelText: 'kcal per 100g'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (nameController.text.isNotEmpty &&
                    amountController.text.isNotEmpty &&
                    kcalController.text.isNotEmpty) {
                  setState(() {
                    _foodItems.add(FoodItem(
                      name: nameController.text,
                      amount: double.parse(amountController.text),
                      kcalPer100g: double.parse(kcalController.text),
                    ));
                    // Update total kcal
                    final totalKcal = _foodItems.fold<double>(
                      0,
                      (sum, item) => sum + item.totalKcal,
                    );
                    _kcalController.text = totalKcal.toStringAsFixed(0);
                  });
                  Navigator.pop(context);
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Task'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Task Name
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Task Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.label),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a task name';
                  }
                  return null;
                },
                onSaved: (value) => _taskName = value!,
              ),
              const SizedBox(height: 16),

              // Task Type
              DropdownButtonFormField<TaskType>(
                value: _selectedType,
                decoration: const InputDecoration(
                  labelText: 'Task Type',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.category),
                ),
                items: TaskType.values.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Row(
                      children: [
                        Icon(_getTaskIcon(type), size: 20),
                        const SizedBox(width: 8),
                        Text(_getTaskTypeName(type)),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedType = value!;
                  });
                },
              ),
              const SizedBox(height: 16),

              // Start Time
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Start Time'),
                subtitle: Text(_selectedTime.format(context)),
                trailing: const Icon(Icons.access_time),
                onTap: () => _selectTime(context, false),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                  side: BorderSide(color: Colors.grey.shade400),
                ),
              ),
              const SizedBox(height: 16),

              // End Time (for commute, work, leisure)
              if (_selectedType == TaskType.commute ||
                  _selectedType == TaskType.work ||
                  _selectedType == TaskType.leisure)
                Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('End Time (Optional)'),
                      subtitle: Text(
                        _selectedEndTime?.format(context) ?? 'Not set',
                      ),
                      trailing: const Icon(Icons.access_time),
                      onTap: () => _selectTime(context, true),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                        side: BorderSide(color: Colors.grey.shade400),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),

              // Meal-specific fields
              if (_selectedType == TaskType.meal) ...[
                TextFormField(
                  controller: _kcalController,
                  decoration: const InputDecoration(
                    labelText: 'Total Calories (kcal)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.local_fire_department),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter calories';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                
                // Food Items List
                if (_foodItems.isNotEmpty) ...[
                  const Text(
                    'Food Items:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ..._foodItems.map((food) => Card(
                    child: ListTile(
                      title: Text(food.name),
                      subtitle: Text(
                        '${food.amount}g • ${food.totalKcal.toStringAsFixed(0)} kcal',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          setState(() {
                            _foodItems.remove(food);
                            final totalKcal = _foodItems.fold<double>(
                              0,
                              (sum, item) => sum + item.totalKcal,
                            );
                            _kcalController.text = totalKcal.toStringAsFixed(0);
                          });
                        },
                      ),
                    ),
                  )),
                  const SizedBox(height: 8),
                ],
                
                OutlinedButton.icon(
                  onPressed: _addFoodItem,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Food Item'),
                ),
              ],

              // Exercise-specific fields
              if (_selectedType == TaskType.exercise) ...[
                TextFormField(
                  controller: _exerciseNameController,
                  decoration: const InputDecoration(
                    labelText: 'Exercise Name',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.fitness_center),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _kcalBurntController,
                  decoration: const InputDecoration(
                    labelText: 'Calories Burnt (kcal)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.local_fire_department),
                  ),
                  keyboardType: TextInputType.number,
                ),
              ],

              const SizedBox(height: 24),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _saveTask,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'Add Task',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getTaskIcon(TaskType type) {
    switch (type) {
      case TaskType.meal:
        return Icons.restaurant;
      case TaskType.exercise:
        return Icons.fitness_center;
      case TaskType.commute:
        return Icons.directions_car;
      case TaskType.work:
        return Icons.work;
      case TaskType.leisure:
        return Icons.weekend;
      case TaskType.other:
        return Icons.event;
    }
  }

  String _getTaskTypeName(TaskType type) {
    switch (type) {
      case TaskType.meal:
        return 'Meal';
      case TaskType.exercise:
        return 'Exercise';
      case TaskType.commute:
        return 'Commute';
      case TaskType.work:
        return 'Work';
      case TaskType.leisure:
        return 'Leisure';
      case TaskType.other:
        return 'Other';
    }
  }
}