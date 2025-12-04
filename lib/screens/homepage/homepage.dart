import 'package:flutter/material.dart';
import '../userdata/userdata.dart';
import 'task_block.dart';
import '../../models/task.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  UserDataModel? _userData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final data = await UserDataModel.load();
    setState(() {
      _userData = data;
      _isLoading = false;
    });
  }

  void _onUserDataChanged(UserDataModel newData) {
    setState(() {
      _userData = newData;
    });
  }

  Future<void> _navigateToUserData() async {
    final result = await Navigator.pushNamed(context, '/userdata');
    // If user updated their settings, refresh data
    if (result != null && result is UserDataModel) {
      setState(() {
        _userData = result;
      });
    } else {
      // Reload data just in case
      _loadData();
    }
  }

  Future<void> _navigateToAddTask() async {
    final result = await Navigator.pushNamed(context, '/addTask');
    // If a new task was added, refresh data
    if (result != null) {
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Planner'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),

      // ======== SIDE MENU / DRAWER ========
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.deepPurple, Colors.purpleAccent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.fitness_center, size: 48, color: Colors.white),
                  SizedBox(height: 8),
                  Text(
                    'Diet Planner',
                    style: TextStyle(
                      fontSize: 24,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.person, color: Colors.deepPurple),
              title: const Text("My Profile"),
              onTap: () {
                Navigator.pop(context); // close drawer
                _navigateToUserData();
              },
            ),
            ListTile(
              leading: const Icon(Icons.monitor_weight, color: Colors.deepPurple),
              title: const Text("Weight Tracker"),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/weighttracker');
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.refresh, color: Colors.grey),
              title: const Text("Refresh Data"),
              onTap: () {
                Navigator.pop(context);
                _loadData();
              },
            ),
          ],
        ),
      ),

      // ========== MAIN PAGE BODY ==========
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),

                    // ======= Summary Header (User Data) =======
                    _buildSummaryCard(),

                    const SizedBox(height: 20),

                    // ======= Ongoing Task Card =======
                    _buildOngoingTaskCard(),

                    const SizedBox(height: 16),

                    // ======= Task List Header =======
                    const Text(
                      'Today\'s Schedule',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ======== TASK BLOCKS =========
                    Expanded(
                      child: TaskBlockList(
                        userData: _userData!,
                        onUserDataChanged: _onUserDataChanged,
                      ),
                    ),
                  ],
                ),
              ),
            ),

      // ========== ADD TASK BUTTON ==========
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToAddTask,
        backgroundColor: Colors.deepPurple,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSummaryCard() {
    final user = _userData!;
    final kcalRemaining = user.remainingKcal;
    final isOverEating = kcalRemaining < 0;

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Calories Today',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${user.totalKcalEaten.toStringAsFixed(0)} / ${user.recommendedKcal.toStringAsFixed(0)} kcal',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                CircleAvatar(
                  radius: 30,
                  backgroundColor: isOverEating 
                      ? Colors.red 
                      : Colors.green,
                  child: Icon(
                    isOverEating ? Icons.warning : Icons.check_circle,
                    color: isOverEating ? Colors.red : Colors.green,
                    size: 32,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: (user.totalKcalEaten / user.recommendedKcal).clamp(0.0, 1.0),
              backgroundColor: Colors.grey.shade300,
              valueColor: AlwaysStoppedAnimation<Color>(
                isOverEating ? Colors.red : Colors.green,
              ),
              minHeight: 8,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStatItem(
                  'Remaining',
                  '${kcalRemaining.abs().toStringAsFixed(0)} kcal',
                  isOverEating ? Colors.red : Colors.green,
                ),
                _buildStatItem(
                  'Current Weight',
                  '${user.currentWeight.toStringAsFixed(1)} kg',
                  Colors.blue,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildOngoingTaskCard() {
    final ongoingTask = _userData!.getOngoingTask();

    if (ongoingTask == null) {
      return const SizedBox.shrink(); // Hide if no ongoing task
    }

    return Card(
      elevation: 2,
      color: Colors.deepPurple.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              _getTaskIcon(ongoingTask.type),
              size: 32,
              color: Colors.deepPurple,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Current Task',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ongoingTask.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (ongoingTask.type == TaskType.meal && ongoingTask.kcal != null)
                    Text(
                      '${ongoingTask.kcal!.toStringAsFixed(0)} kcal',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              Icons.access_time,
              color: Colors.deepPurple.shade300,
            ),
          ],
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
      default:
        return Icons.event;
    }
  }
}