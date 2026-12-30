/// Estado temporal del viaje respecto a la fecha actual del dispositivo.
enum TripTimelinePhase {
  beforeTrip,
  duringTrip,
  afterTrip,
}

/// Información calculada para la tarjeta inteligente «Hoy en el viaje».
class TodayTripStatus {
  const TodayTripStatus({
    required this.phase,
    required this.todayDate,
    this.daysUntilStart,
    this.currentDayNumber,
  });

  final TripTimelinePhase phase;
  final DateTime todayDate;
  final int? daysUntilStart;
  final int? currentDayNumber;
}

/// Calcula si estamos antes, durante o después del viaje (24 mayo – 10 junio 2027).
TodayTripStatus computeTodayTripStatus({
  required DateTime now,
  required DateTime startDate,
  required DateTime endDate,
  required int totalDays,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final start = DateTime(startDate.year, startDate.month, startDate.day);
  final end = DateTime(endDate.year, endDate.month, endDate.day);

  if (today.isBefore(start)) {
    return TodayTripStatus(
      phase: TripTimelinePhase.beforeTrip,
      todayDate: today,
      daysUntilStart: start.difference(today).inDays,
    );
  }
  if (today.isAfter(end)) {
    return TodayTripStatus(
      phase: TripTimelinePhase.afterTrip,
      todayDate: today,
    );
  }

  final dayNum = (today.difference(start).inDays + 1).clamp(1, totalDays);
  return TodayTripStatus(
    phase: TripTimelinePhase.duringTrip,
    todayDate: today,
    currentDayNumber: dayNum,
  );
}
