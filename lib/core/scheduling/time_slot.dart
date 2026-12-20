class TimeSlot {
  final int hour;
  final int minute;

  const TimeSlot(this.hour, this.minute);

  factory TimeSlot.parse(String s) {
    final parts = s.split(':');
    return TimeSlot(int.parse(parts[0]), int.parse(parts[1]));
  }

  String get formatted =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  int get minutesOfDay => hour * 60 + minute;

  @override
  bool operator ==(Object other) =>
      other is TimeSlot && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() => formatted;
}