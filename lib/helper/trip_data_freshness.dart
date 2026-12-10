import 'package:ride_sharing_user_app/util/app_constants.dart';

/// Remembers when Home last loaded its trip data (last ride, ongoing trips and parcels,
/// pending requests), so a Home re-mount a few seconds later can reuse it.
///
/// Everything that can change a trip calls [invalidate]: every POST/PUT/DELETE through
/// ApiClient (accept, status updates, cancel, complete, payment, review, ...), every socket
/// event and push message, ride state changes, entering/leaving the map, app lifecycle
/// changes and logout. When in doubt, invalidate: the cost is only a reload.
class TripDataFreshness {
  TripDataFreshness._();

  static const Duration _maxAge = Duration(seconds: 15);

  /// Calls that change nothing about a trip and run all the time (location uploads, route fetch).
  static const Set<String> _nonTripChangingUris = {
    AppConstants.storeLastLocationAPI,
    AppConstants.remainDistance,
    AppConstants.appStateUri,
    AppConstants.realtimeAckUri,
  };

  static DateTime? _loadedAt;
  static int _generation = 0;

  /// Take this before loading; pass it to [markLoaded] so an invalidation that happens
  /// while the load is in flight is not overwritten.
  static int get generation => _generation;

  static bool get isFresh => _loadedAt != null && DateTime.now().difference(_loadedAt!) < _maxAge;

  /// Records a successful load that started at [startedAt] with [loadGeneration].
  static void markLoaded(int loadGeneration, DateTime startedAt) {
    if(loadGeneration == _generation) {
      _loadedAt = startedAt;
    }
  }

  static void invalidate() {
    _generation++;
    _loadedAt = null;
  }

  /// Invalidates unless [uri] is a known call that never changes a trip.
  static void invalidateForRequest(String? uri) {
    if(uri != null && _nonTripChangingUris.contains(uri.split('?').first)) return;
    invalidate();
  }
}
