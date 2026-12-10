import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ride_sharing_user_app/data/api_client.dart';
import 'package:ride_sharing_user_app/features/ride/domain/repositories/ride_repository_interface.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';

class RideRepository implements RideRepositoryInterface{
  ApiClient apiClient;
  RideRepository({required this.apiClient});


  @override
  Future<Response> bidding(String tripId, String amount) async {
    return await apiClient.postData(AppConstants.bidding,{
      "trip_request_id" : tripId,
      "bid_fare" : amount
    });
  }


  @override
  Future<Response> getRideDetails(String tripId) async {
    return await apiClient.getData('${AppConstants.tripDetails}$tripId');
  }

  @override
  Future<Response> uploadScreenShots(String id, XFile? file, {required String tripBookingId}) async {
    Map<String, String> fields = {};
    fields.addAll(<String, String>{
      'trip_request_id': id,
      'trip_booking_id': tripBookingId
    });

    return await apiClient.postMultipartData(AppConstants.uploadScreenShots,
      fields,
      [],
        MultipartBody('file', file),
      []
    );
  }

  @override
  Future<Response> getRideDetailBeforeAccept(String tripId) async {
    return await apiClient.getData('${AppConstants.tripDetails}$tripId?type=overview');
  }

  @override
  Future<Response> tripAcceptOrReject(String tripId, String bookingId, String action) async {
    return await apiClient.postData(AppConstants.tripAcceptOrReject,{
      "trip_request_id": tripId,
      "action" : action,
      "trip_booking_id" : bookingId
    });
  }

  @override
  Future<Response> matchOtp(String tripId, String otp, List<MultipartBody> proofImages, {required String tripBookingId}) async {
    return await apiClient.postMultipartData(
      AppConstants.matchOtp,
      {
        "trip_request_id": tripId,
        "otp" : otp,
        "trip_booking_id" : tripBookingId
      },
      proofImages,
      null,
      [],
    );
  }

  @override
  Future<Response> startForPickup(String tripId, {required String tripBookingId}) async {
    return await apiClient.putData("${AppConstants.outForPickupUri}$tripId",{"trip_booking_id": tripBookingId});
  }

  @override
  Future<Response> remainDistance(String id, {String? knownPolylineHash}) async {
    return await apiClient.postData(AppConstants.remainDistance,
    {
      "trip_request_id": id,
      if((knownPolylineHash ?? '').isNotEmpty) "known_polyline_hash": knownPolylineHash,
    });
  }

  @override
  Future<Response> tripStatusUpdate(String status, String id,String cancellationCause,String dateTime, List<MultipartBody> proofImages, {required String tripBookingId}) async {
    return await apiClient.postMultipartData(
        AppConstants.tripStatusUpdate,
        {
          "status": status,
          "cancel_reason": cancellationCause,
          "trip_request_id" : id,
          "_method" : 'put',
          "return_time" : dateTime,
          "trip_booking_id" : tripBookingId,
        },
      proofImages,
      null,
      []
    );
  }

  @override
  Future<Response> getPendingRideRequestList(int offset, {int limit = 10, bool compact = false}) async {
    return await apiClient.getData('${AppConstants.rideRequestList}?limit=$limit&offset=$offset${compact ? '&view=compact' : ''}');
  }

  @override
  Future<Response> ongoingTripList() async {
    return await apiClient.getData('${AppConstants.ongoingRideList}?view=compact');
  }

  @override
  Future<Response> lastRideDetail() async {
    return await apiClient.getData('${AppConstants.lastRideDetails}?view=compact');
  }

  @override
  Future<Response> getFinalFare(String tripId, {required String tripBookingId}) async {
    return await apiClient.getData('${AppConstants.finalFare}?trip_request_id=$tripId&trip_booking_id=$tripBookingId');
  }


  @override
  Future<Response> arrivalPickupPoint(String tripId, {required String tripBookingId}) async {
    return await apiClient.postData(AppConstants.arrivalPickupPoint,
        {
          "trip_request_id" : tripId,
          "trip_booking_id" : tripBookingId,
          "_method" : "put"
        });
  }

  @override
  Future<Response> arrivalDestination(String tripId, String destination, {required String tripBookingId}) async {
    return await apiClient.postData(AppConstants.arrivedDestination,
        {
          "trip_request_id" : tripId,
          "trip_booking_id" : tripBookingId,
          "is_reached": destination,
          "_method" : "put"
        });
  }

  @override
  Future<Response> sendIdleTime(String tripId, int idleMinutes) async {
    return await apiClient.postData(AppConstants.idleTimeAPI,
        {
          "trip_request_id" : tripId,
          "idle_min" : idleMinutes,
          "_method" : "put"
        });
  }

  // @override
  // Future<Response> waitingForCustomer (String tripId, String status) async {
  //   return await apiClient.postData(AppConstants.waitingUri,
  //       {
  //         "waiting_status": status,
  //         "trip_request_id" : tripId,
  //         "_method" : "put"
  //       });
  // }

  @override
  Future<Response> getOnGoingParcelList(int offset) async {
    return await apiClient.getData('${AppConstants.parcelOngoingList}$offset');
  }

  @override
  Future<Response> getUnpaidParcelList(int offset) async {
    return await apiClient.getData('${AppConstants.parcelUnpaidList}$offset');
  }

  @override
  Future add(value) {
    // TODO: implement add
    throw UnimplementedError();
  }

  @override
  Future delete(int id) {
    // TODO: implement delete
    throw UnimplementedError();
  }

  @override
  Future get(String id) {
    // TODO: implement get
    throw UnimplementedError();
  }

  @override
  Future getList({int? offset = 1}) {
    // TODO: implement getList
    throw UnimplementedError();
  }

  @override
  Future update(Map<String, dynamic> body, int id) {
    // TODO: implement update
    throw UnimplementedError();
  }

}