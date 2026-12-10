import 'package:image_picker/image_picker.dart';
import 'package:ride_sharing_user_app/data/api_client.dart';

abstract class RideServiceInterface {
  Future<dynamic> bidding(String tripId, String amount);
  Future<dynamic> getRideDetails(String tripId);
  Future<dynamic> uploadScreenShots(String id, XFile? file, {required String tripBookingId});
  Future<dynamic> getRideDetailBeforeAccept(String tripId);
  Future<dynamic> tripAcceptOrReject(String tripId, String bookingId, String action);
  Future<dynamic> matchOtp(String tripId, String otp, List<MultipartBody> identityImage, {required String tripBookingId});
  Future<dynamic> startForPickup(String tripId, {required String tripBookingId});
  Future<dynamic> remainDistance(String id, {String? knownPolylineHash});
  Future<dynamic> tripStatusUpdate(String status, String id,String cancellationCause,String dateTime, List<MultipartBody> proofImages, {required String tripBookingId});
  Future<dynamic> getPendingRideRequestList(int offset, {int limit = 10, bool compact = false});
  Future<dynamic> ongoingTripList();
  Future<dynamic> lastRideDetail();
  Future<dynamic> getFinalFare(String tripId, {required String tripBookingId});
  Future<dynamic> arrivalPickupPoint(String tripId, {required String tripBookingId});
  Future<dynamic> arrivalDestination(String tripId, String destination, {required String tripBookingId});
  Future<dynamic> sendIdleTime(String tripId, int idleMinutes);
  //Future<dynamic> waitingForCustomer (String tripId, String status);
  Future<dynamic> getOnGoingParcelList(int offset);
  Future<dynamic> getUnpaidParcelList(int offset);
}