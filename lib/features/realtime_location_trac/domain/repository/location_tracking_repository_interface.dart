

abstract class LocationTrackingRepositoryInterface {
  Future<dynamic> getRideTrackingDetails(String trackingId, {String? polylineHash});
}