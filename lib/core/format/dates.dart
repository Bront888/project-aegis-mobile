const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// `2026-10-27` becomes `M`. Empty when the text is not a date.
String weekdayInitial(String isoDate) {
  final date = DateTime.tryParse(isoDate);
  if (date == null) return '';
  return _weekdays[date.weekday - 1][0];
}

/// `2026-10-27` becomes `Tue 27 Oct`. Returns the input when it is not a date.
String shortDate(String isoDate) {
  final date = DateTime.tryParse(isoDate);
  if (date == null) return isoDate;
  return '${_weekdays[date.weekday - 1]} ${date.day} ${_months[date.month - 1]}';
}
