
abstract class LocationTrackingServiceInterface {
  Future<dynamic> getRideTrackingDetails(String trackingId, {String? polylineHash});
}