class AgendaTiming {
  const AgendaTiming(this.totalMinutes);

  static const limitMinutes = 45;

  final int totalMinutes;

  int get remainingMinutes =>
      totalMinutes <= limitMinutes ? limitMinutes - totalMinutes : 0;

  int get overtimeMinutes =>
      totalMinutes > limitMinutes ? totalMinutes - limitMinutes : 0;

  bool get isOvertime => overtimeMinutes > 0;
}
