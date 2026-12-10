import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/face_verification/controllers/face_verification_controller.dart';
import 'package:ride_sharing_user_app/features/home/widgets/home_bottom_sheet_widget.dart';
import 'package:ride_sharing_user_app/features/maintainance_mode/screens/maintainance_screen.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/map/screens/map_screen.dart';
import 'package:ride_sharing_user_app/features/map/widgets/shared_ride_request_bottom_sheet_widget.dart';
import 'package:ride_sharing_user_app/features/ride/screens/ride_request_list_screen.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/helper/date_converter.dart';
import 'package:ride_sharing_user_app/helper/pusher_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';

class HomeScreenHelper {

  static const String _mapScreenRoute = '/MapScreen';
  static const String _rideRequestScreenRoute = '/RideRequestScreen';

  /// Opens the trip map without stacking a second MapScreen: refreshes it when it is already showing,
  /// pops back to it when it is lower in the stack, and only pushes a new one otherwise.
  static void openMapScreen({String fromScreen = 'home'}) {
    if(Get.currentRoute != _mapScreenRoute && MapScreen.isInStack) {
      Get.until((route) => route.settings.name == _mapScreenRoute || route.isFirst);
    }

    if(Get.currentRoute == _mapScreenRoute) {
      final RiderMapController riderMapController = Get.find<RiderMapController>();
      Get.find<RideController>().updateRoute(false, notify: true);
      riderMapController.setSheetHeight(riderMapController.currentRideState == RideState.initial ? 300 : 270, true);
    }else {
      Get.to(() => MapScreen(fromScreen: fromScreen));
    }
  }

  static const List<String> _activeTripStatuses = [AppConstants.accepted, AppConstants.outForPickup, AppConstants.ongoing];

  /// The shared trip the driver is on (accepted / out for pickup / ongoing), from the loaded ongoing list.
  static TripDetail? get ongoingSharedTrip => (Get.find<RideController>().ongoingTrip ?? []).firstWhereOrNull(
    (trip) => trip.type == AppConstants.sharedRequest && _activeTripStatuses.contains(trip.currentStatus),
  );

  static bool _isSharedRequestSheetOpen = false;

  /// Shows the join card of the shared request [requestTripId] on the trip map. When the map is not
  /// showing, the ongoing shared trip is loaded and its map opened first, so the driver can accept.
  /// Returns false when the request or the ongoing trip could not be loaded.
  static Future<bool> showSharedRideRequest(String requestTripId, {bool fromSplash = false}) async {
    final RideController rideController = Get.find<RideController>();
    final Response response = await rideController.getRideDetailBeforeAcceptForSharedTrip(requestTripId);
    if(response.statusCode != 200) return false;

    if(Get.currentRoute != _mapScreenRoute) {
      final String ongoingTripId = ongoingSharedTrip?.id ?? '';
      if(ongoingTripId.isEmpty) return false;
      final Response tripResponse = await rideController.getRideDetails(ongoingTripId);
      if(tripResponse.statusCode != 200) return false;

      // Explicitly opening this trip: derive its state, overriding any request preview.
      rideController.enterTripState(RideState.ongoing);
      Get.find<RiderMapController>().setMarkersInitialPosition();
      rideController.remainingDistance(ongoingTripId, mapBound: true);
      if(fromSplash) {
        Get.offAll(() => const MapScreen(fromScreen: 'splash'));
      }else {
        openMapScreen(fromScreen: 'splash');
      }
      // Let the map route finish its transition before the card goes on top of it.
      await Future.delayed(const Duration(milliseconds: 400));
    }

    // An open join card rebuilds by itself with the request just loaded.
    if(_isSharedRequestSheetOpen) return true;
    if(Get.isBottomSheetOpen ?? false) {
      Get.back();
    }
    _isSharedRequestSheetOpen = true;
    Get.bottomSheet(
      const SharedRideRequestBottomSheetWidget(),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    ).whenComplete(() => _isSharedRequestSheetOpen = false);
    return true;
  }

  /// Opens the pending ride request list, refreshing it instead of pushing a duplicate when it is already showing.
  static void openRideRequestScreen() {
    if(Get.currentRoute == _rideRequestScreenRoute) {
      Get.find<RideController>().getPendingRideRequestList(1);
    }else {
      Get.to(() => const RideRequestScreen());
    }
  }

  void checkMaintanenceMode(){
    int ridingCount = (Get.find<RideController>().ongoingTrip == null || Get.find<RideController>().ongoingTrip!.isEmpty) ? 0 :
    (
        Get.find<RideController>().ongoingTrip![0].currentStatus == 'ongoing' ||
            Get.find<RideController>().ongoingTrip![0].currentStatus == 'accepted' ||
            (
                Get.find<RideController>().ongoingTrip![0].currentStatus =='completed' &&
                    Get.find<RideController>().ongoingTrip![0].paymentStatus == 'unpaid'
            ) ||
            (
                Get.find<RideController>().ongoingTrip![0].currentStatus =='cancelled' &&
                    Get.find<RideController>().ongoingTrip![0].paymentStatus == 'unpaid' &&
                    Get.find<RideController>().ongoingTrip![0].bookings?[0].cancelledBy == 'customer'
            ) && Get.find<RideController>().ongoingTrip![0].type != 'parcel'
    ) ? 1 : 0;
    int parcelCount = Get.find<RideController>().parcelListModel?.totalSize?? 0;

    if(ridingCount == 0 && parcelCount == 0){
      Get.find<SplashController>().saveOngoingRides(false);
      if(Get.find<SplashController>().config!.maintenanceMode != null &&
          Get.find<SplashController>().config!.maintenanceMode!.maintenanceStatus == 1 &&
          Get.find<SplashController>().config!.maintenanceMode!.selectedMaintenanceSystem!.driverApp == 1
      ){
        Get.offAll(() => const MaintenanceScreen());
      }
    }else{
      Get.find<SplashController>().saveOngoingRides(true);
    }
  }


  /// Pending (offered) trips no longer need a channel each: cancellations and "taken by
  /// another driver" arrive on the driver's own customer-trip-request channel. Only that
  /// channel is (re)subscribed here.
  void pendingListPusherImplementation(){
    final String driverId = Get.find<ProfileController>().driverId;
    if(driverId.isEmpty) return;
    PusherHelper().driverTripRequestSubscribe(driverId);
  }


  /// A customer cancel before the trip starts arrives as `trip-cancelled` on the driver's own
  /// customer-trip-request channel (subscribed for the whole session), so no per-trip
  /// customer-trip-cancelled channel is subscribed (legacy, backend realtime contract section 7).
  void ongoingLastRidePusherImplementation(){
    List<String> data = ["ongoing","accepted","out_for_pickup"];

    for(int i =0 ;i < Get.find<RideController>().ongoingRideList!.length; i++){
      if(data.contains(Get.find<RideController>().ongoingRideList![i].currentStatus)){
        PusherHelper().tripCancelAfterOngoing(Get.find<RideController>().ongoingRideList![i].id!);
        PusherHelper().tripPaymentSuccessful(Get.find<RideController>().ongoingRideList![i].id!);
      }
    }
  }

  void ongoingParcelListPusherImplementation(){
    List<String> data = ["ongoing","accepted","out_for_pickup"];

    for(int i =0 ;i < Get.find<RideController>().parcelListModel!.data!.length; i++){
      if(data.contains(Get.find<RideController>().parcelListModel!.data![i].currentStatus)){
        PusherHelper().tripCancelAfterOngoing(Get.find<RideController>().parcelListModel!.data![i].id!);
        PusherHelper().tripPaymentSuccessful(Get.find<RideController>().parcelListModel!.data![i].id!);
      }
    }
  }


  void checkAndShowBottomSheets(){
    if(Get.find<ProfileController>().profileInfo?.vehicle == null  &&
        Get.find<ProfileController>().isFirstTimeShowBottomSheet){

      Get.find<ProfileController>().updateFirstTimeShowBottomSheet(false);
      Future.delayed(Duration(seconds: 5)).then((_) async {

        if(Get.currentRoute == '/DashboardScreen'){
        await showModalBottomSheet(
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        context: Get.context!,
        isDismissible: false,
        builder: (_) => const HomeVehicleAddBottomSheet(),
        );

        if((Get.find<SplashController>().config?.initialFaceVerificationDuringSignUp ?? false)
        && (!(Get.find<ProfileController>().profileInfo?.isVerified ?? false)) && (Get.find<SplashController>().config?.verifyDriverIdentity ?? false)){
        faceVerificationSheet();
        }
      }

      });
    }else{
      if(_checkShowBottomSheet() && Get.find<ProfileController>().isShowFaceVerificationBottomSheet && (Get.find<SplashController>().config?.verifyDriverIdentity ?? false)){
        Get.find<ProfileController>().updateFaceVerificationBottomSheet(false);
        faceVerificationSheet();
      }
    }
  }

  void faceVerificationSheet(){
    Future.delayed(Duration(seconds: 5)).then((_) async{

      if(Get.currentRoute == '/DashboardScreen'){
        final result = await showModalBottomSheet(
          backgroundColor: Colors.transparent,
          isScrollControlled: true,
          context: Get.context!,
          isDismissible: false,
          builder: (_) => const HomeFaceVerificationBottomSheet(),
        );

        if(result == null || result){
          Get.find<FaceVerificationController>().skipFaceVerification();
        }
      }

    });
  }

  bool _checkShowBottomSheet(){

    ///"randomly_during_trips"---> TODO::::
    if(Get.find<SplashController>().config?.chooseVerificationWhenToTrigger == "within_a_time_period"){
      if(Get.find<ProfileController>().profileInfo?.triggerVerificationAt == null){
        return true;
      }else{
        DateTime time = DateConverter.isoStringToLocalDate(Get.find<ProfileController>().profileInfo!.triggerVerificationAt!);
        int difference = DateTime.now().difference(time).inSeconds;
        if(difference > 0){
          return true;
        }else{
          return false;
        }
      }
    }else{
      return false;
    }
  }

  static double calculateTotalFare(TripDetail? tripDetail){
    double totalFare = 0;
    for(int i =0 ; i< (tripDetail?.bookings ?? []).length ; i++){
      final bookings = tripDetail!.bookings![i];
      if(bookings.paidFare != '0' || bookings.currentStatus == AppConstants.completed || bookings.currentStatus =='cancelled'){
        totalFare += double.parse('${bookings.paidFare ?? 0}');
      }else{
        totalFare += double.parse('${bookings.estimatedFare ?? 0}');
      }
    }

    return totalFare;
  }
}