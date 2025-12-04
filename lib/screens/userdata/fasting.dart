class FastingLogic {
final int eatingHours;
final int fastingHours;


FastingLogic(this.eatingHours, this.fastingHours);


bool canEat(DateTime lastMealTime, DateTime now) {
final nextAllowed = lastMealTime.add(Duration(hours: eatingHours));
return now.isBefore(nextAllowed);
}
}