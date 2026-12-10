import 'package:flutter_test/flutter_test.dart';
import 'package:ride_sharing_user_app/helper/idle_time_tracker.dart';

void main() {
  // 0.0001 degrees of latitude is about 11 m, so 0.00005 (~5.5 m) is inside the 10 m radius and 0.0001 is outside.
  const double lat = 23.8103;
  const double lng = 90.4125;
  const double nearLat = lat + 0.00005;
  const double farLat = lat + 0.0001;

  final DateTime t0 = DateTime(2026, 1, 1, 10, 0, 0);

  late IdleTimeTracker tracker;

  IdleTimeReport? feed(String? tripId, double latitude, Duration after) =>
      tracker.onPosition(ongoingTripId: tripId, latitude: latitude, longitude: lng, now: t0.add(after));

  setUp(() => tracker = IdleTimeTracker());

  test('GPS jitter inside 10 m is not movement', () {
    expect(feed('trip', lat, Duration.zero), isNull);
    expect(feed('trip', nearLat, const Duration(minutes: 2)), isNull);
    expect(feed('trip', lat, const Duration(minutes: 4)), isNull);
  });

  test('5 min 42 sec is sent as 6 minutes', () {
    feed('trip', lat, Duration.zero);
    final IdleTimeReport? report = feed('trip', farLat, const Duration(minutes: 5, seconds: 42));
    expect(report?.tripId, 'trip');
    expect(report?.minutes, 6);
  });

  test('5 min 25 sec is sent as 5 minutes', () {
    feed('trip', lat, Duration.zero);
    final IdleTimeReport? report = feed('trip', farLat, const Duration(minutes: 5, seconds: 25));
    expect(report?.minutes, 5);
  });

  test('a stop that rounds to 0 minutes is not sent', () {
    feed('trip', lat, Duration.zero);
    expect(feed('trip', farLat, const Duration(seconds: 29)), isNull);
  });

  test('the count restarts after moving and the next stop is reported separately', () {
    feed('trip', lat, Duration.zero);
    expect(feed('trip', farLat, const Duration(minutes: 3))?.minutes, 3);

    // Second stop starts where the driver moved to (farLat) at minute 3.
    expect(feed('trip', farLat, const Duration(minutes: 5)), isNull);
    expect(feed('trip', lat, const Duration(minutes: 7))?.minutes, 4);
  });

  test('leaving ongoing resets the count without sending it', () {
    feed('trip', lat, Duration.zero);
    expect(feed(null, lat, const Duration(minutes: 10)), isNull);

    // A later ongoing trip starts from 0 again.
    expect(feed('trip', lat, const Duration(minutes: 11)), isNull);
    expect(feed('trip', farLat, const Duration(minutes: 12))?.minutes, 1);
  });

  test('a different trip does not inherit the count', () {
    feed('trip-1', lat, Duration.zero);
    expect(feed('trip-2', lat, const Duration(minutes: 10)), isNull);
    expect(feed('trip-2', farLat, const Duration(minutes: 12))?.minutes, 2);
  });

  test('unsent time is added to the next report after a failed send', () {
    feed('trip', lat, Duration.zero);
    final IdleTimeReport failed = feed('trip', farLat, const Duration(minutes: 3))!;
    tracker.onSendFailed(failed);

    expect(feed('trip', lat, const Duration(minutes: 5))?.minutes, 5);
  });

  test('a failed send of an old trip is ignored', () {
    feed('trip-1', lat, Duration.zero);
    final IdleTimeReport failed = feed('trip-1', farLat, const Duration(minutes: 3))!;

    feed('trip-2', lat, const Duration(minutes: 4));
    tracker.onSendFailed(failed);

    expect(feed('trip-2', farLat, const Duration(minutes: 6))?.minutes, 2);
  });
}
