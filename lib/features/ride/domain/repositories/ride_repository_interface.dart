

import 'package:get/get_connect/http/src/response/response.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ride_sharing_user_app/data/api_client.dart';
import 'package:ride_sharing_user_app/interface/repository_interface.dart';

abstract class RideRepositoryInterface implements RepositoryInterface{

  Future<Response> bidding(String tripId, String amount);
  Future<Response> getRideDetails(String tripId);
  Future<Response> uploadScreenShots(String id, XFile? file, {required String tripBookingId});
  Future<Response> getRideDetailBeforeAccept(String tripId);
  Future<Response> tripAcceptOrReject(String tripId, String bookingId, String action);
  Future<Response> matchOtp(String tripId, String otp, List<MultipartBody> identityImage, {required String tripBookingId});
  Future<Response> startForPickup(String tripId, {required String tripBookingId});
  /// With [knownPolylineHash] equal to the route's current polyline_hash the reply has
  /// encoded_polyline: null and polyline_changed: false (the line is not resent).
  Future<Response> remainDistance(String id, {String? knownPolylineHash});
  Future<dynamic> tripStatusUpdate(String id, String status,String cancellationCause,String dateTime, List<MultipartBody> proofImages, {required String tripBookingId});
  Future<Response> getPendingRideRequestList(int offset, {int limit = 10, bool compact = false});
  Future<Response> ongoingTripList();
  Future<Response> lastRideDetail();
  Future<Response> getFinalFare(String tripId, {required String tripBookingId});
  Future<Response> arrivalPickupPoint(String tripId, {required String tripBookingId});
  Future<Response> arrivalDestination(String tripId, String destination, {required String tripBookingId});
  Future<Response> sendIdleTime(String tripId, int idleMinutes);
  //Future<Response> waitingForCustomer (String tripId, String status);
  Future<Response> getOnGoingParcelList(int offset);
  Future<Response> getUnpaidParcelList(int offset);
}