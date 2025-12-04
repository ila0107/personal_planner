// Calculate BMI (Body Mass Index)
double calculateBMI(double heightCm, double weightKg) {
  final heightM = heightCm / 100; // Convert cm to meters
  return weightKg / (heightM * heightM);
}

// Get BMI category
String getBMICategory(double bmi) {
  if (bmi < 18.5) {
    return 'Underweight';
  } else if (bmi < 25) {
    return 'Normal weight';
  } else if (bmi < 30) {
    return 'Overweight';
  } else {
    return 'Obese';
  }
}

// Calculate BMR (Basal Metabolic Rate) using Mifflin-St Jeor Equation
// This is the number of calories your body needs at rest
double calculateBMR(
  double weightKg,
  double heightCm,
  int age,
  String gender,
) {
  // Mifflin-St Jeor Equation:
  // Men: BMR = (10 × weight in kg) + (6.25 × height in cm) - (5 × age in years) + 5
  // Women: BMR = (10 × weight in kg) + (6.25 × height in cm) - (5 × age in years) - 161
  
  final double bmr = (10 * weightKg) + (6.25 * heightCm) - (5 * age);
  
  if (gender.toLowerCase() == 'male') {
    return bmr + 5;
  } else {
    return bmr - 161;
  }
}

// Calculate TDEE (Total Daily Energy Expenditure) based on activity level
// BMR * activity multiplier
double calculateTDEE(double bmr, ActivityLevel activityLevel) {
  switch (activityLevel) {
    case ActivityLevel.sedentary:
      return bmr * 1.2; // Little or no exercise
    case ActivityLevel.lightlyActive:
      return bmr * 1.375; // Light exercise 1-3 days/week
    case ActivityLevel.moderatelyActive:
      return bmr * 1.55; // Moderate exercise 3-5 days/week
    case ActivityLevel.veryActive:
      return bmr * 1.725; // Heavy exercise 6-7 days/week
    case ActivityLevel.extraActive:
      return bmr * 1.9; // Very heavy exercise, physical job
  }
}

// Activity level enum
enum ActivityLevel {
  sedentary,
  lightlyActive,
  moderatelyActive,
  veryActive,
  extraActive,
}

// Calculate daily calorie deficit needed to reach target weight
double calculateDailyDeficit(
  double currentWeight,
  double targetWeight,
  DateTime targetDate,
  double bmr,
) {
  final weightToLose = currentWeight - targetWeight;
  final daysRemaining = targetDate.difference(DateTime.now()).inDays;
  
  if (daysRemaining <= 0) return 0;
  
  // 1 kg of fat = approximately 7700 kcal
  final totalCaloriesNeeded = weightToLose * 7700;
  final dailyDeficit = totalCaloriesNeeded / daysRemaining;
  
  return dailyDeficit;
}

// Calculate recommended daily calorie intake
double calculateRecommendedKcal(
  double bmr,
  ActivityLevel activityLevel,
  double dailyDeficit,
) {
  final tdee = calculateTDEE(bmr, activityLevel);
  final recommended = tdee - dailyDeficit;
  
  // Ensure it's not below 90% of BMR (safety check - no starvation)
  final minimumKcal = bmr * 0.9;
  
  return recommended < minimumKcal ? minimumKcal : recommended;
}

// Calculate days remaining to target
int daysUntilTarget(DateTime targetDate) {
  final now = DateTime.now();
  final difference = targetDate.difference(now);
  return difference.inDays;
}

// Calculate expected weight loss per week
double expectedWeightLossPerWeek(double dailyDeficit) {
  // 1 kg = 7700 kcal
  final weeklyDeficit = dailyDeficit * 7;
  return weeklyDeficit / 7700;
}

// Check if calorie target is safe (not too low)
bool isSafeCalorieTarget(double targetKcal, double bmr) {
  final minimumKcal = bmr * 0.9; // 10% below BMR is the minimum
  return targetKcal >= minimumKcal;
}