import 'package:flutter/material.dart';

class WeightEntry {
  final DateTime date;
  final double weight;

  WeightEntry(this.date, this.weight);
}

enum TimeFilter { daily, weekly, monthly }

class WeightTrackerPage extends StatefulWidget {
  const WeightTrackerPage({super.key});

  @override
  State<WeightTrackerPage> createState() => _WeightTrackerPageState();
}

class _WeightTrackerPageState extends State<WeightTrackerPage> {
  List<WeightEntry> entries = [
  ];

  TimeFilter selectedFilter = TimeFilter.daily;
  final TextEditingController weightController = TextEditingController();
  final ScrollController verticalScrollController = ScrollController();
  final ScrollController horizontalScrollController = ScrollController();

  @override
  void dispose() {
    weightController.dispose();
    verticalScrollController.dispose();
    horizontalScrollController.dispose();
    super.dispose();
  }

  void addWeight() {
    final weight = double.tryParse(weightController.text);
    if (weight != null && weight > 0) {
      setState(() {
        entries.add(WeightEntry(DateTime.now(), weight));
        entries.sort((a, b) => a.date.compareTo(b.date));
      });
      weightController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Weight added!')),
      );
    }
  }

  List<WeightEntry> getFilteredEntries() {
    final now = DateTime.now();
    switch (selectedFilter) {
      case TimeFilter.daily:
        return entries.where((e) => now.difference(e.date).inDays <= 7).toList();
      case TimeFilter.weekly:
        return entries.where((e) => now.difference(e.date).inDays <= 30).toList();
      case TimeFilter.monthly:
        return entries;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredEntries = getFilteredEntries();
    final currentWeight = entries.isNotEmpty ? entries.last.weight : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Weight Tracker'),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Filter Buttons
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildFilterChip('Daily', TimeFilter.daily),
                _buildFilterChip('Weekly', TimeFilter.weekly),
                _buildFilterChip('Monthly', TimeFilter.monthly),
              ],
            ),
          ),

          // Scrollable Chart
          Expanded(
            child: WeightChart(
              entries: filteredEntries,
              currentWeight: currentWeight,
              verticalScrollController: verticalScrollController,
              horizontalScrollController: horizontalScrollController,
            ),
          ),

          // Input Section
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black,
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: weightController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Enter weight (kg)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(Icons.monitor_weight),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: addWeight,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Add'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, TimeFilter filter) {
    final isSelected = selectedFilter == filter;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          selectedFilter = filter;
        });
      },
      selectedColor: Theme.of(context).colorScheme.primary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black87,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }
}

class WeightChart extends StatelessWidget {
  final List<WeightEntry> entries;
  final double currentWeight;
  final ScrollController verticalScrollController;
  final ScrollController horizontalScrollController;

  const WeightChart({
    super.key,
    required this.entries,
    required this.currentWeight,
    required this.verticalScrollController,
    required this.horizontalScrollController,
  });

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const Center(child: Text('No weight entries yet'));
    }

    final minWeight = entries.map((e) => e.weight).reduce((a, b) => a < b ? a : b);
    final maxWeight = entries.map((e) => e.weight).reduce((a, b) => a > b ? a : b);
    
    // Calculate Y-axis range with 1kg intervals
    final minY = (minWeight - 2).floorToDouble();
    final maxY = (maxWeight + 2).ceilToDouble();
    final yAxisValues = List.generate(
      ((maxY - minY) / 1.0).ceil() + 1,
      (i) => minY + i,
    );

    final chartWidth = entries.length * 60.0;
    final chartHeight = yAxisValues.length * 60.0;

    return Row(
      children: [
        // Y-axis (scrollable)
        SizedBox(
          width: 50,
          child: SingleChildScrollView(
            controller: verticalScrollController,
            child: SizedBox(
              height: chartHeight,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: yAxisValues.reversed.map((weight) {
                  return SizedBox(
                    height: 60,
                    child: Center(
                      child: Text(
                        '${weight.toInt()}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),

        // Chart area (scrollable horizontally)
        Expanded(
          child: SingleChildScrollView(
            controller: horizontalScrollController,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: chartWidth,
              child: SingleChildScrollView(
                controller: verticalScrollController,
                child: SizedBox(
                  height: chartHeight,
                  child: CustomPaint(
                    painter: WeightChartPainter(
                      entries: entries,
                      minY: minY,
                      maxY: maxY,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Current weight indicator (right side)
        Container(
          width: 80,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            border: Border(
              left: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 2,
              ),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${currentWeight.toStringAsFixed(1)}',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'kg',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class WeightChartPainter extends CustomPainter {
  final List<WeightEntry> entries;
  final double minY;
  final double maxY;

  WeightChartPainter({
    required this.entries,
    required this.minY,
    required this.maxY,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blue
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final pointPaint = Paint()
      ..color = Colors.blue
      ..style = PaintingStyle.fill;

    final gridPaint = Paint()
      ..color = Colors.grey
      ..strokeWidth = 1;

    // Draw horizontal grid lines
    final yRange = maxY - minY;
    for (int i = 0; i <= yRange.toInt(); i++) {
      final y = size.height - (i / yRange) * size.height;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Calculate points
    final points = <Offset>[];
    for (int i = 0; i < entries.length; i++) {
      final x = (i / (entries.length - 1)) * size.width;
      final normalizedWeight = (entries[i].weight - minY) / yRange;
      final y = size.height - (normalizedWeight * size.height);
      points.add(Offset(x, y));
    }

    // Draw line
    if (points.length > 1) {
      final path = Path();
      path.moveTo(points[0].dx, points[0].dy);
      for (int i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      canvas.drawPath(path, paint);
    }

    // Draw points and dates
    for (int i = 0; i < points.length; i++) {
      canvas.drawCircle(points[i], 5, pointPaint);
      
      // Draw date labels
      final textPainter = TextPainter(
        text: TextSpan(
          text: _formatDate(entries[i].date),
          style: const TextStyle(color: Colors.black87, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(points[i].dx - textPainter.width / 2, size.height + 8),
      );
    }
  }

  String _formatDate(DateTime d) => "${d.month}/${d.day}";

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}