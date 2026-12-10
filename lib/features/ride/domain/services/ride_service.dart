
import 'package:image_picker/image_picker.dart';
import 'package:ride_sharing_user_app/data/api_client.dart';
import 'package:ride_sharing_user_app/features/ride/domain/repositories/ride_repository_interface.dart';
import 'package:ride_sharing_user_app/features/ride/domain/services/ride_service_interface.dart';

class RideService implements RideServiceInterface{
  final RideRepositoryInterface rideRepositoryInterface;
  RideService({required this.rideRepositoryInterface});

  @override
  Future arrivalDestination(String tripId, String destination, {required String tripBookingId}) {
   return rideRepositoryInterface.arrivalDestination(tripId, destination, tripBookingId: tripBookingId);
  }

  @override
  Future sendIdleTime(String tripId, int idleMinutes) {
    return rideRepositoryInterface.sendIdleTime(tripId, idleMinutes);
  }

  @override
  Future arrivalPickupPoint(String tripId, {required String tripBookingId}) {
   return rideRepositoryInterface.arrivalPickupPoint(tripId, tripBookingId: tripBookingId);
  }

  @override
  Future bidding(String tripId, String amount) {
    return rideRepositoryInterface.bidding(tripId, amount);
  }

  @override
  Future getFinalFare(String tripId, {required String tripBookingId}) {
    return rideRepositoryInterface.getFinalFare(tripId, tripBookingId: tripBookingId);
  }

  @override
  Future getOnGoingParcelList(int offset) {
    return rideRepositoryInterface.getOnGoingParcelList(offset);
  }

  @override
  Future getPendingRideRequestList(int offset,{int limit = 10, bool compact = false}) {
    return rideRepositoryInterface.getPendingRideRequestList(offset, limit: limit, compact: compact);
  }

  @override
  Future getRideDetailBeforeAccept(String tripId) {
    return rideRepositoryInterface.getRideDetailBeforeAccept(tripId);
  }

  @override
  Future getRideDetails(String tripId) {
    return rideRepositoryInterface.getRideDetails(tripId);
  }

  @override
  Future getUnpaidParcelList(int offset) {
    return rideRepositoryInterface.getUnpaidParcelList(offset);
  }


  @override
  Future matchOtp(String tripId, String otp, List<MultipartBody> proofImages, {required String tripBookingId}) {
    return rideRepositoryInterface.matchOtp(tripId, otp, proofImages, tripBookingId: tripBookingId);
  }

  @override
  Future startForPickup(String tripId, {required String tripBookingId}) {
    return rideRepositoryInterface.startForPickup(tripId, tripBookingId: tripBookingId);
  }

  @override
  Future ongoingTripList() {
   return rideRepositoryInterface.ongoingTripList();
  }

  @override
  Future lastRideDetail() {
   return rideRepositoryInterface.lastRideDetail();
  }

  @override
  Future remainDistance(String id, {String? knownPolylineHash}) {
    return rideRepositoryInterface.remainDistance(id, knownPolylineHash: knownPolylineHash);
  }

  @override
  Future tripAcceptOrReject(String tripId, String bookingId, String action) {
   return rideRepositoryInterface.tripAcceptOrReject(tripId, bookingId, action);
  }

  @override
  Future tripStatusUpdate(String id, String status, String cancellationCause,String dateTime, List<MultipartBody> proofImages, {required String tripBookingId}) async{
    return await rideRepositoryInterface.tripStatusUpdate(id, status, cancellationCause,dateTime, proofImages, tripBookingId: tripBookingId);
  }

  @override
  Future uploadScreenShots(String id, XFile? file, {required String tripBookingId}) {
    return rideRepositoryInterface.uploadScreenShots(id, file, tripBookingId: tripBookingId);
  }

  // @override
  // Future waitingForCustomer(String tripId, String status) {
  //   return rideRepositoryInterface.waitingForCustomer(tripId, status);
  // }

}