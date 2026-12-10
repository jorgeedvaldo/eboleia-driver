/// Remaining time and distance shown in a trip's "Remaining time" box.
class RemainingRoute {
  final int seconds;
  final double km;
  /// True when the values are the booking's estimate (no usable route from get-routes yet).
  final bool isEstimate;
  const RemainingRoute({required this.seconds, required this.km, required this.isEstimate});

  int get hours => seconds ~/ 3600;
  int get minutes => (seconds % 3600) ~/ 60;
  int get secs => seconds % 60;
}

class RemainingRouteHelper {
  /// A get-routes time shorter than a third of what the booking's planned average speed gives for the
  /// same distance is treated as unreliable (the server's pace estimate follows the GPS, which can jump).
  static const double _minShareOfPlannedTime = 1 / 3;

  /// The same source and units for rides and parcels: get-routes [routeKm] / [routeSec] (seconds), or,
  /// before the first usable route (none yet, or 0 km right after the start), the booking's estimate
  /// ([plannedKm] in km, [plannedMinutes] in minutes) instead of zeros.
  static RemainingRoute of({double? routeKm, int? routeSec, double? plannedKm, double? plannedMinutes}) {
    final double estKm = plannedKm ?? 0;
    final double estMin = plannedMinutes ?? 0;
    final bool hasRoute = routeKm != null && routeKm > 0;
    if (!hasRoute) {
      return RemainingRoute(seconds: (estMin * 60).round(), km: estKm, isEstimate: true);
    }
    int seconds = routeSec ?? 0;
    if (estKm > 0 && estMin > 0) {
      final int plannedSeconds = (routeKm * (estMin / estKm) * 60).round();
      if (seconds < plannedSeconds * _minShareOfPlannedTime) {
        seconds = plannedSeconds;
      }
    }
    return RemainingRoute(seconds: seconds, km: routeKm, isEstimate: false);
  }
}
