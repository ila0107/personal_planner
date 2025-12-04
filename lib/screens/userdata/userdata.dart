import 'package:flutter/material.dart';
import '../../models/task.dart';
import 'fasting.dart';
import 'userdata_logic.dart';

// Data model class (not a widget)
class UserDataModel {
  final double currentWeight;
  final double targetWeight;
  final DateTime targetDate;
  final double height;
  final int age;
  final String gender;
  final double recommendedKcal;
  
  final List<Task> tasks;
  final FastingLogic? fastingLogic;
  final List<double> weightHistory;

  UserDataModel({
    required this.currentWeight,
    required this.targetWeight,
    required this.targetDate,
    required this.height,
    required this.age,
    required this.gender,
    required this.recommendedKcal,
    this.tasks = const [],
    this.fastingLogic,
    this.weightHistory = const [],
  });

  // Calculated values
  double get bmi => calculateBMI(height, currentWeight);
  
  double get bmr => calculateBMR(
    currentWeight,
    height,
    age,
    gender,
  );

  // Total kcal eaten today from completed meal tasks
  double get totalKcalEaten {
    return tasks
        .where((t) => t.type == TaskType.meal && t.completed)
        .fold(0.0, (sum, t) => sum + (t.kcal ?? 0.0));
  }

  // Remaining kcal for the day
  double get remainingKcal => recommendedKcal - totalKcalEaten;

  // Get current/next ongoing task
  Task? getOngoingTask() {
    final now = DateTime.now();
    
    // First check for ongoing tasks
    final ongoing = tasks.where((t) => t.isOngoing(now)).toList();
    if (ongoing.isNotEmpty) {
      ongoing.sort((a, b) => a.time.compareTo(b.time));
      return ongoing.first;
    }
    
    // Then check for upcoming tasks
    final upcoming = tasks.where((t) => t.isUpcoming(now)).toList();
    if (upcoming.isNotEmpty) {
      upcoming.sort((a, b) => a.time.compareTo(b.time));
      return upcoming.first;
    }
    
    return null;
  }

  // Check if user can eat at a specific time (fasting check)
  bool canEatAt(DateTime mealTime) {
    if (fastingLogic == null) return true;
    
    // Find last completed meal
    final completedMeals = tasks
        .where((t) => t.type == TaskType.meal && t.completed)
        .toList();
    
    if (completedMeals.isEmpty) return true;
    
    completedMeals.sort((a, b) => b.time.compareTo(a.time));
    final lastMeal = completedMeals.first;
    
    return fastingLogic!.canEat(lastMeal.time, mealTime);
  }

  // Get tasks sorted by time
  List<Task> get sortedTasks {
    final list = List<Task>.from(tasks);
    list.sort((a, b) => a.time.compareTo(b.time));
    return list;
  }

  // Static load method (TODO: implement persistence)
  static Future<UserDataModel> load() async {
    // TODO: Load from storage
    final now = DateTime.now();
    
    return UserDataModel(
      currentWeight: 73.2,
      targetWeight: 65.0,
      targetDate: now.add(const Duration(days: 90)),
      height: 170,
      age: 25,
      gender: 'male',
      recommendedKcal: 1800,
      tasks: [],
      fastingLogic: null,
      weightHistory: [73.2],
    );
  }

  // Static save method
  static Future<void> save(UserDataModel data) async {
    // TODO: Implement persistence
  }

  // Copy with method for updates
  UserDataModel copyWith({
    double? currentWeight,
    double? targetWeight,
    DateTime? targetDate,
    double? height,
    int? age,
    String? gender,
    double? recommendedKcal,
    List<Task>? tasks,
    FastingLogic? fastingLogic,
    List<double>? weightHistory,
  }) {
    return UserDataModel(
      currentWeight: currentWeight ?? this.currentWeight,
      targetWeight: targetWeight ?? this.targetWeight,
      targetDate: targetDate ?? this.targetDate,
      height: height ?? this.height,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      recommendedKcal: recommendedKcal ?? this.recommendedKcal,
      tasks: tasks ?? this.tasks,
      fastingLogic: fastingLogic ?? this.fastingLogic,
      weightHistory: weightHistory ?? this.weightHistory,
    );
  }
}

// Widget for inputting and editing user data
class UserData extends StatefulWidget {
  const UserData({super.key});

  @override
  State<UserData> createState() => _UserDataState();
}

class _UserDataState extends State<UserData> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers for text fields
  final _currentWeightController = TextEditingController();
  final _targetWeightController = TextEditingController();
  final _heightController = TextEditingController();
  final _ageController = TextEditingController();
  final _recommendedKcalController = TextEditingController();
  
  String _selectedGender = 'male';
  DateTime _targetDate = DateTime.now().add(const Duration(days: 90));
  bool _isLoading = true;
  UserDataModel? _userData;
  
  // Calculated BMR (updates as user types)
  double _calculatedBMR = 0;
  double _minimumKcal = 0;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final data = await UserDataModel.load();
    setState(() {
      _userData = data;
      _currentWeightController.text = data.currentWeight.toString();
      _targetWeightController.text = data.targetWeight.toString();
      _heightController.text = data.height.toString();
      _ageController.text = data.age.toString();
      _selectedGender = data.gender;
      _targetDate = data.targetDate;
      _recommendedKcalController.text = data.recommendedKcal.toString();
      _isLoading = false;
      _updateCalculations();
    });
  }

  void _updateCalculations() {
    final weight = double.tryParse(_currentWeightController.text) ?? 0;
    final height = double.tryParse(_heightController.text) ?? 0;
    final age = int.tryParse(_ageController.text) ?? 0;
    
    if (weight > 0 && height > 0 && age > 0) {
      _calculatedBMR = calculateBMR(weight, height, age, _selectedGender);
      _minimumKcal = _calculatedBMR * 0.9; // 10% less than BMR minimum
      setState(() {});
    }
  }

  Future<void> _saveUserData() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final newData = _userData!.copyWith(
      currentWeight: double.parse(_currentWeightController.text),
      targetWeight: double.parse(_targetWeightController.text),
      height: double.parse(_heightController.text),
      age: int.parse(_ageController.text),
      gender: _selectedGender,
      targetDate: _targetDate,
      recommendedKcal: double.parse(_recommendedKcalController.text),
    );

    await UserDataModel.save(newData);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings saved successfully!')),
      );
      Navigator.pop(context, newData); // Return updated data to previous screen
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked != null && picked != _targetDate) {
      setState(() {
        _targetDate = picked;
      });
    }
  }

  @override
  void dispose() {
    _currentWeightController.dispose();
    _targetWeightController.dispose();
    _heightController.dispose();
    _ageController.dispose();
    _recommendedKcalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('User Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveUserData,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Current Weight
              TextFormField(
                controller: _currentWeightController,
                decoration: const InputDecoration(
                  labelText: 'Current Weight (kg)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.monitor_weight),
                ),
                keyboardType: TextInputType.number,
                onChanged: (_) => _updateCalculations(),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your current weight';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Target Weight
              TextFormField(
                controller: _targetWeightController,
                decoration: const InputDecoration(
                  labelText: 'Target Weight (kg)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.flag),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your target weight';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Height
              TextFormField(
                controller: _heightController,
                decoration: const InputDecoration(
                  labelText: 'Height (cm)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.height),
                ),
                keyboardType: TextInputType.number,
                onChanged: (_) => _updateCalculations(),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your height';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Age
              TextFormField(
                controller: _ageController,
                decoration: const InputDecoration(
                  labelText: 'Age',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.cake),
                ),
                keyboardType: TextInputType.number,
                onChanged: (_) => _updateCalculations(),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your age';
                  }
                  if (int.tryParse(value) == null) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Gender
              DropdownButtonFormField<String>(
                initialValue: _selectedGender,
                decoration: const InputDecoration(
                  labelText: 'Gender',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                items: const [
                  DropdownMenuItem(value: 'male', child: Text('Male')),
                  DropdownMenuItem(value: 'female', child: Text('Female')),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedGender = value!;
                    _updateCalculations();
                  });
                },
              ),
              const SizedBox(height: 16),

              // Target Date
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Target Date'),
                subtitle: Text(
                  '${_targetDate.day}/${_targetDate.month}/${_targetDate.year}',
                  style: const TextStyle(fontSize: 16),
                ),
                trailing: const Icon(Icons.calendar_today),
                onTap: () => _selectDate(context),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                  side: BorderSide(color: Colors.grey.shade400),
                ),
              ),
              const SizedBox(height: 16),

              // Calculated BMR Display
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your BMR: ${_calculatedBMR.toStringAsFixed(0)} kcal/day',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Minimum allowed: ${_minimumKcal.toStringAsFixed(0)} kcal/day',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Recommended Kcal
              TextFormField(
                controller: _recommendedKcalController,
                decoration: const InputDecoration(
                  labelText: 'Daily Calorie Target (kcal)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.local_fire_department),
                  helperText: 'Cannot be less than 10% below your BMR',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter your calorie target';
                  }
                  final kcal = double.tryParse(value);
                  if (kcal == null) {
                    return 'Please enter a valid number';
                  }
                  if (kcal < _minimumKcal) {
                    return 'Too low! Minimum is ${_minimumKcal.toStringAsFixed(0)} kcal';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Save Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _saveUserData,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'Save Settings',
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
}