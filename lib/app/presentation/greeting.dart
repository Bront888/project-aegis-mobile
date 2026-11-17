/// "Good morning" / "Good afternoon" / "Good evening" for the device's local
/// time: morning until 12:00, afternoon until 17:00, evening after that.
String timeOfDayGreeting(DateTime now) {
  final hour = now.hour;
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}
