import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';

/// Driver → pickup estimate for request cards, computed on the device (no Maps call): the
/// straight-line distance times a road factor, and the time at an average urban speed.
class PickupEstimate {
  final int minutes;
  final String distanceText;
  const PickupEstimate({required this.minutes, required this.distanceText});
}

class PickupEstimateHelper {
  PickupEstimateHelper._();

  /// Roads are longer than the straight line between two points.
  static const double roadFactor = 1.3;
  static const double averageSpeedKmh = 25;

  /// The driver's latest known position: the live location stream while online, else the last fix
  /// the location controller took. Null when none is known yet.
  static LatLng? driverPosition() {
    if (Get.isRegistered<ProfileController>()) {
      final Position? position = Get.find<ProfileController>().lastKnownPosition;
      if (position != null) return LatLng(position.latitude, position.longitude);
    }
    if (Get.isRegistered<LocationController>()) {
      final Position position = Get.find<LocationController>().position;
      if (position.latitude != 0 || position.longitude != 0) return LatLng(position.latitude, position.longitude);
    }
    return null;
  }

  /// Pickup of the trip's first booking (GeoJSON order: [lng, lat]).
  static LatLng? pickupOf(TripDetail trip) {
    final List<double>? coordinates = trip.bookings?.firstOrNull?.pickupCoordinates?.coordinates;
    if (coordinates == null || coordinates.length < 2) return null;
    return LatLng(coordinates[1], coordinates[0]);
  }

  static double metersBetween(LatLng from, LatLng to) =>
      Geolocator.distanceBetween(from.latitude, from.longitude, to.latitude, to.longitude);

  static PickupEstimate? estimate(TripDetail trip) {
    final LatLng? driver = driverPosition();
    final LatLng? pickup = pickupOf(trip);
    if (driver == null || pickup == null) return null;

    final double roadKm = metersBetween(driver, pickup) / 1000 * roadFactor;
    final int minutes = math.max(1, (roadKm / averageSpeedKmh * 60).ceil());
    return PickupEstimate(minutes: minutes, distanceText: '${roadKm.toStringAsFixed(1)} km');
  }
}
