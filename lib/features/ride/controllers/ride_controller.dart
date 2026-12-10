import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart' show FlutterImageCompress, CompressFormat;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ride_sharing_user_app/helper/trip_data_freshness.dart';
import 'package:ride_sharing_user_app/common_widgets/expandable_bottom_sheet.dart';
import 'package:ride_sharing_user_app/data/api_checker.dart';
import 'package:ride_sharing_user_app/data/api_client.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/map/controllers/otp_time_count_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/services/ride_service_interface.dart';
import 'package:ride_sharing_user_app/features/safety_setup/controllers/safety_alert_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/helper/home_screen_helper.dart';
import 'package:ride_sharing_user_app/features/trip/controllers/trip_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/pusher_helper.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_sharing_user_app/helper/pickup_estimate_helper.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/on_going_trip_model.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/parcel_list_model.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/pending_ride_request_model.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/remaining_distance_model.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/trip/screens/payment_received_screen.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:video_thumbnail/video_thumbnail.dart';



class RideController extends GetxController with WidgetsBindingObserver implements GetxService{
  final RideServiceInterface rideServiceInterface;
  RideController({required this.rideServiceInterface});
  int _orderStatusSelectedIndex = 0;
  int get orderStatusSelectedIndex => _orderStatusSelectedIndex;
  /// Foreground actions only (bidding, trip status update); background calls never touch it.
  bool isLoading = false;
  bool isPendingListLoading = false;
  bool isDetailsLoading = false;
  bool isFinalFareLoading = false;
  /// Last load of the respective list failed (lists show a Retry instead of "empty").
  bool pendingListError = false;
  bool ongoingListError = false;
  bool parcelListError = false;
  bool isPinVerificationLoading = false;

  Timer? _resumeSyncTimer;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _resumeSyncTimer?.cancel();
    super.onClose();
  }

  /// App-level resume re-sync (replaces the per-screen observers), debounced so one resume = one sync.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Trips may have changed while the app was not in front (missed events, background arrival calls).
    TripDataFreshness.invalidate();
    if(state == AppLifecycleState.resumed){
      _resumeSyncTimer?.cancel();
      _resumeSyncTimer = Timer(const Duration(seconds: 2), _syncOnResume);
    }
  }

  Future<void> _syncOnResume() async {
    if(!Get.find<AuthController>().isLoggedIn()) return;

    final client = PusherHelper.pusherClient;
    if(client != null && !client.isDisposed && Get.find<SplashController>().pusherConnectionStatus != 'Connected'){
      client.reconnect();
    }

    ongoingTripList();
    // Online status and the on-hold / paused state may have changed while the app was in the background
    // (another device, an admin): the profile brings the toggle and the banner back to the server state.
    Get.find<ProfileController>().getProfileInfo();
    // "Taken by another driver" is socket only (no push), so an open request list may be stale.
    if(Get.currentRoute == '/RideRequestScreen'){
      getPendingRideRequestList(1);
    }

    final String? tripId = tripDetail?.id;
    if(tripId == null) return;

    final RiderMapController mapController = Get.find<RiderMapController>();
    final RideState stateBeforeSync = mapController.currentRideState;
    final Response response = await getRideDetails(tripId, fromHomeScreen: true);
    if(response.statusCode != 200 || tripDetail?.id != tripId) return;
    final TripDetail trip = tripDetail!;

    if(Get.currentRoute == '/MapScreen' && stateBeforeSync != RideState.initial && stateBeforeSync != RideState.pending){
      if(trip.currentStatus == AppConstants.accepted || trip.currentStatus == AppConstants.outForPickup || trip.currentStatus == AppConstants.ongoing){
        updateRoute(false, notify: true);
        mapController.setMarkersInitialPosition();
        remainingDistance(tripId, mapBound: true);
      }else if(trip.currentStatus == AppConstants.completed && trip.paymentStatus == AppConstants.unPaid){
        getFinalFare(tripId, tripBookingId: trip.bookings?.firstOrNull?.bookingId ?? '');
        Get.offAll(() => const PaymentReceivedScreen());
      }else if(trip.currentStatus == AppConstants.cancelled){
        Get.offAll(() => const DashboardScreen());
      }
    }else if(Get.currentRoute == '/PaymentReceivedScreen'){
      if(trip.paymentStatus == AppConstants.paid){
        Get.offAll(() => const DashboardScreen());
      }else{
        getFinalFare(tripId, tripBookingId: trip.bookings?.firstOrNull?.bookingId ?? '');
      }
    }
  }

  /// Single place that stores a fetched trip and derives the map's ride state from the server status.
  /// Request-preview states (pending / acceptingRider) belong to another trip candidate and are left alone,
  /// unless [overridePreview] is set (the driver is explicitly being taken to this trip).
  /// Returns whether the trip's status maps to a ride state.
  bool applyTripDetail(TripDetail trip, {bool overridePreview = false}){
    final TripDetail? previousTrip = tripDetail;
    tripDetail = trip;
    final RideState? derived = switch(trip.currentStatus){
      AppConstants.accepted => RideState.accepted,
      AppConstants.outForPickup => RideState.outForPickup,
      AppConstants.ongoing => RideState.ongoing,
      _ => null,
    };
    final RiderMapController mapController = Get.find<RiderMapController>();
    final bool isPreview = mapController.currentRideState == RideState.pending || mapController.currentRideState == RideState.acceptingRider;
    if(derived != null && mapController.currentRideState != derived && (overridePreview || !isPreview)){
      mapController.setRideCurrentState(derived);
    }
    _onSharedPassengerFinished(previousTrip, trip);
    if(Get.isRegistered<ProfileController>()){
      PusherHelper.syncSharedTripRouteChannels(trip, Get.find<ProfileController>().driverId);
    }
    return derived != null;
  }

  /// The shared trip's route changed (a passenger joined): reload the trip and draw the new merged
  /// route. Used by the `shared-trip-route-updated` socket event and its fallback push.
  Future<void> refreshSharedTripRoute(String tripId) async {
    if(tripId.isEmpty) return;
    await getRideDetails(tripId);
    Get.find<RiderMapController>().setMarkersInitialPosition();
    remainingDistance(tripId, mapBound: true);
  }

  /// Booking id of the shared passenger the trip sheet should switch to, set when another passenger of
  /// the trip on the map has just been dropped or cancelled. Read once, by [takeSharedBookingToFocus].
  String? _sharedBookingToFocus;

  String? takeSharedBookingToFocus() {
    final String? bookingId = _sharedBookingToFocus;
    _sharedBookingToFocus = null;
    return bookingId;
  }

  static bool _isBookingFinished(String? status) => status == AppConstants.completed || status == AppConstants.cancelled;

  /// A shared passenger was just dropped or cancelled while another is still riding: point the sheet at
  /// the active passenger and bring the camera back to the car and the rest of the route, instead of
  /// staying on the finished passenger's drop.
  void _onSharedPassengerFinished(TripDetail? previousTrip, TripDetail trip) {
    if(previousTrip?.id != trip.id) {
      _sharedBookingToFocus = null;
      return;
    }
    if(trip.type != AppConstants.sharedRequest) return;

    final bool hasJustFinished = (trip.bookings ?? []).any((booking) {
      final Bookings? before = previousTrip?.bookings?.firstWhereOrNull((old) => old.bookingId == booking.bookingId);
      return before != null && !_isBookingFinished(before.currentStatus) && _isBookingFinished(booking.currentStatus);
    });
    final Bookings? activeBooking = (trip.bookings ?? []).firstWhereOrNull((booking) =>
        booking.currentStatus == AppConstants.accepted || booking.currentStatus == AppConstants.outForPickup || booking.currentStatus == AppConstants.ongoing);
    if(!hasJustFinished || activeBooking == null) return;

    _sharedBookingToFocus = activeBooking.bookingId;
    final RiderMapController mapController = Get.find<RiderMapController>();
    if(_polylineStates.contains(mapController.currentRideState.name) && (trip.id ?? '').isNotEmpty) {
      mapController.fitCameraOnNextRoute();
      remainingDistance(trip.id!, mapBound: true);
    }
  }

  /// For flows that move the driver onto [tripDetail] (e.g. a bid accepted): derives the state from the
  /// fetched trip, and uses [fallback] only when the server status doesn't map to a ride state.
  void enterTripState(RideState fallback){
    final TripDetail? trip = tripDetail;
    if(trip == null || !applyTripDetail(trip, overridePreview: true)){
      Get.find<RiderMapController>().setRideCurrentState(fallback);
    }
  }

  static const List<String> _mapTripStatuses = [AppConstants.accepted, AppConstants.outForPickup, AppConstants.ongoing];
  bool _isReopeningMap = false;

  /// The map is opened again from the home edge handle (tap or drag): it shows what is still current.
  /// - A ride request still on offer keeps its card; it is re-checked and dropped once no longer pending (E06).
  /// - An active trip (accepted / on the way / ongoing) gets its trip card, refreshed from the server. When
  ///   [tripDetail] is not that trip (null or stale), the most recent active ride or parcel is opened the
  ///   way the ongoing list opens it (E23).
  /// - Only with nothing active does the map start in the initial "stay online" state.
  Future<void> reopenMapFromHome() async {
    if(_isReopeningMap) return;
    _isReopeningMap = true;
    try {
      final RiderMapController mapController = Get.find<RiderMapController>();
      final TripDetail? trip = tripDetail;

      final bool isRequestOnOffer = trip != null && (trip.id ?? '').isNotEmpty
          && trip.currentStatus == AppConstants.pending
          && (mapController.currentRideState == RideState.pending || mapController.currentRideState == RideState.acceptingRider);
      if(isRequestOnOffer){
        final String tripId = trip.id!;
        HomeScreenHelper.openMapScreen();
        final Response response = await getRideDetailBeforeAccept(tripId);
        final bool stillOffered = response.statusCode == 200 && tripDetail?.id == tripId && tripDetail?.currentStatus == AppConstants.pending;
        if(!stillOffered && mapController.currentRideState == RideState.pending){
          mapController.setRideCurrentState(RideState.initial);
        }
        return;
      }

      // The trip on screen is still active: show its card at once, then refresh it from the server.
      if(trip != null && (trip.id ?? '').isNotEmpty && _mapTripStatuses.contains(trip.currentStatus)){
        applyTripDetail(trip, overridePreview: true);
        HomeScreenHelper.openMapScreen();
        await _openActiveTripOnMap(trip.id!);
        return;
      }

      final String? activeTripId = await _latestActiveTripId();
      if(activeTripId != null){
        await _openActiveTripOnMap(activeTripId);
        HomeScreenHelper.openMapScreen();
        return;
      }

      mapController.setRideCurrentState(RideState.initial);
      HomeScreenHelper.openMapScreen();
    } finally {
      _isReopeningMap = false;
    }
  }

  /// The most recent active ride or parcel of the driver, from the loaded lists (reloaded when the app
  /// knows of ongoing rides but has none loaded).
  Future<String?> _latestActiveTripId() async {
    String? find() => [...?ongoingTrip, ...?parcelListModel?.data]
        .firstWhereOrNull((trip) => (trip.id ?? '').isNotEmpty && _mapTripStatuses.contains(trip.currentStatus))?.id;
    final String? loaded = find();
    if(loaded != null || !Get.find<SplashController>().haveOngoingRides()) return loaded;
    await ongoingTripList();
    return find();
  }

  /// Loads [tripId] and puts the map in its state, like opening it from the ongoing list.
  Future<void> _openActiveTripOnMap(String tripId) async {
    final Response response = await getRideDetails(tripId, fromHomeScreen: true);
    final RiderMapController mapController = Get.find<RiderMapController>();
    final TripDetail? trip = tripDetail;
    if(response.statusCode != 200 || trip?.id != tripId || !_mapTripStatuses.contains(trip?.currentStatus)){
      // Finished or no longer this driver's while the driver was on Home.
      if(const [RideState.accepted, RideState.outForPickup, RideState.ongoing].contains(mapController.currentRideState)){
        mapController.setRideCurrentState(RideState.initial);
      }
      return;
    }
    enterTripState(trip!.currentStatus == AppConstants.accepted ? RideState.accepted
        : trip.currentStatus == AppConstants.outForPickup ? RideState.outForPickup : RideState.ongoing);
    mapController.setMarkersInitialPosition();
    remainingDistance(tripId, mapBound: true);
    updateRoute(false, notify: true);
  }

  /// Clears [tripDetail] after the navigation that leaves the trip screens has rendered,
  /// so widgets of the outgoing routes never rebuild against a null trip.
  void clearTripDetailAfterNavigation(){
    WidgetsBinding.instance.addPostFrameCallback((_) => tripDetail = null);
  }
  String? _rideId;
  String? get rideId => _rideId;
  /// Video thumbnails keyed by video URL; generated lazily by the refund UI, once per URL.
  final Map<String, Future<String?>> _videoThumbnailCache = {};
  double totalParcelWeight = 0;
  int totalParcelCount = 0;
  TripDetail? tripDetail;
  JustTheController justTheController = JustTheController();

  bool isShowDriverArrivalTooltip = false;

  void setRideId(String id){
    _rideId = id;
  }


  void setOrderStatusTypeIndex(int index){
    _orderStatusSelectedIndex = index;
    update();
  }



  Future<Response> bidding(String tripId, String amount) async {
    isLoading = true;
    update();
    Response response = await rideServiceInterface.bidding(tripId, amount);
    if (response.statusCode == 200) {
      Get.back();
      isLoading = false;
     showCustomSnackBar('bid_submitted_successfully'.tr, isError: false);
     getPendingRideRequestList(1);
    } else {
      isLoading = false;
      ApiChecker.checkApi(response);
    }
    update();
    return response;
  }


  bool notSplashRoute= false;
  void updateRoute(bool showHideIcon, {bool notify = false}){
    notSplashRoute = showHideIcon;
    if(notify){
      update();
    }

  }

  Future<Response> getRideDetails(String tripId, {bool fromHomeScreen = false}) async {
    isDetailsLoading = true;
    if (kDebugMode) {
      print('details api call-====> $tripId');
    }
    Response response = await rideServiceInterface.getRideDetails(tripId);
    if (response.statusCode == 200) {
      applyTripDetail(TripDetailsModel.fromJson(response.body).data!);
      if(tripDetail?.type == AppConstants.sharedRequest){
        polyline = tripDetail?.tempEncodedPolyline ?? '';
      }else{
        polyline = tripDetail?.bookings?.firstOrNull?.encodedPolyline ?? '';
      }

      isDetailsLoading = false;

    }else if(response.statusCode == 403){
      isDetailsLoading = false;
    }else{
      isDetailsLoading = false;
      fromHomeScreen ? null : ApiChecker.checkApi(response);
    }
    update();
    return response;
  }

  Future<Response> uploadScreenShots(String tripId, XFile file, {required String tripBookingId}) async {
    Response response = await rideServiceInterface.uploadScreenShots(tripId, file, tripBookingId: tripBookingId);
    if (response.statusCode == 200) {
    }
    update();
    return response;
  }


  String polyline = '';

  Future<Response> getRideDetailBeforeAccept(String tripId) async {
    isDetailsLoading = true;
    update();
    Response response = await rideServiceInterface.getRideDetailBeforeAccept(tripId);
    if (response.statusCode == 200) {
      tripDetail = TripDetailsModel.fromJson(response.body).data!;
      isDetailsLoading = false;
      polyline = tripDetail?.bookings?.firstOrNull?.encodedPolyline ?? '';
      Get.find<RideController>().remainingDistance(tripId,mapBound: true);
      Get.find<RiderMapController>().getPickupToDestinationPolyline();
      if (kDebugMode) {
        print('polyline is ====> $polyline');
      }
    }else{
      isDetailsLoading = false;
      ApiChecker.checkApi(response);
    }

    update();
    return response;
  }

  TripDetail? sharedTripDetails;

  Future<Response> getRideDetailBeforeAcceptForSharedTrip(String tripId) async {
    isDetailsLoading = true;
    update();
    Response response = await rideServiceInterface.getRideDetailBeforeAccept(tripId);
    if (response.statusCode == 200) {
      sharedTripDetails = TripDetailsModel.fromJson(response.body).data!;
      isDetailsLoading = false;
    }else{
      isDetailsLoading = false;
      ApiChecker.checkApi(response);
    }

    update();
    return response;
  }

  List<TripDetail>? ongoingTrip, lastRideDetails;
  List<TripDetail>? get ongoingRideList => ongoingTrip;

  Future<Response> ongoingTripList() async {
    Response response = await rideServiceInterface.ongoingTripList();
    ongoingListError = response.statusCode != 200;
    if (response.statusCode == 200) {
      ongoingTrip = [];
      if(response.body['data'] != null){
        ongoingTrip!.addAll(OngoingTripModel.fromJson(response.body).data!);
      }

    }else{
      ApiChecker.checkApi(response);
    }
    update();
    return response;
  }

  Future<Response> getLastRideDetail() async {
    Response response = await rideServiceInterface.lastRideDetail();
    if (response.statusCode == 200) {
      lastRideDetails = [];
      if(response.body['data'] != null){
        lastRideDetails!.addAll(OngoingTripModel.fromJson(response.body).data!);
      }

    }else{
      ApiChecker.checkApi(response);
    }
    update();
    return response;
  }

  bool accepting = false;
  String? onPressedTripId ;

  /// [holdAccepting]: on a successful accept, keep [accepting] true (spinner instead of the buttons) so the caller
  /// can finish its follow-up calls and navigation first; the caller must then call [clearAccepting].
  Future<Response> tripAcceptOrRejected({
    required String tripId, required String bookingId, required String action,
    required String type, required String parcelWeight, bool showSuccess = true, bool holdAccepting = false,
  }) async {
    onPressedTripId = tripId;
    accepting = true;
    update();
    Response response = await rideServiceInterface.tripAcceptOrReject(tripId, bookingId, action);
    final bool keepAccepting = holdAccepting && response.statusCode == 200 && action == 'accepted';
    if (response.statusCode == 200) {
      accepting = false;
      if(action == 'rejected'){
        showCustomSnackBar('trip_is_rejected'.tr, isError: false);
      }else{
        _applyAcceptResponse(tripId, response.body);

        if(type == 'parcel'){
          totalParcelCount ++;
          totalParcelWeight += double.parse(parcelWeight);
        }

        if(showSuccess){
          showCustomSnackBar('trip_is_accepted'.tr, isError: false);
        }

        Future.delayed(const Duration(seconds: 15)).then((_){
          if((Get.find<SplashController>().config?.maximumParcelRequestAcceptLimitStatus ?? false) && type == 'parcel'){
            if(totalParcelCount ==  Get.find<SplashController>().config?.maximumParcelRequestAcceptLimit){
              showCustomSnackBar(
                  isError: true,
                  'booking_acceptance_limit_reached'.tr,
                  subMessage: 'kindly_complete_the_delivery_of_the_ongoing'.tr,
                  seconds: 5
              );
            }
          }

          if(
          type == 'parcel' &&
              (totalParcelWeight > (Get.find<ProfileController>().profileInfo?.vehicle?.parcelWeightCapacity ?? 0)) &&
              (Get.find<ProfileController>().profileInfo?.vehicle?.parcelWeightCapacity != null)
          ){
            showCustomSnackBar(
                isError: true,
                'parcel_weight_limit_exceeded'.tr,
                subMessage: 'parcel_weight_exceeds_the_set_limit'.tr,
                seconds: 5
            );
          }
        });

        Get.find<OtpTimeCountController>().initialCounter();

      }

    }else{

      accepting = false;
    }
    if(keepAccepting){
      accepting = true;
    }else{
      accepting = false;
      onPressedTripId = null;
    }
    update();
    return response;
  }

  /// Trip id whose details came with the accept response (so no separate details call is needed).
  String? acceptedTripDetailId;
  String? _acceptedRouteTripId;
  String? _acceptedRoutePolyline;

  /// The accept response also returns the trip and its route: store them instead of loading
  /// details and route again. Without them (older server), load the route as before.
  void _applyAcceptResponse(String requestTripId, dynamic body) {
    final dynamic data = body is Map ? body['data'] : null;
    final String acceptedTripId = '${(data is Map ? data['trip_id'] : null) ?? requestTripId}';
    acceptedTripDetailId = null;
    _acceptedRouteTripId = null;
    _acceptedRoutePolyline = null;

    if(data is Map && data['trip'] is Map){
      try {
        applyTripDetail(TripDetail.fromJson(Map<String, dynamic>.from(data['trip'])));
        polyline = tripDetail?.type == AppConstants.sharedRequest
            ? (tripDetail?.tempEncodedPolyline ?? '')
            : (tripDetail?.bookings?.firstOrNull?.encodedPolyline ?? '');
        acceptedTripDetailId = acceptedTripId;
      } catch (_) {}
    }

    if(data is Map && data['route'] is Map){
      _applyRouteResponse(acceptedTripId, [data['route']]);
      final dynamic encodedPolyline = data['route']['encoded_polyline'];
      if(encodedPolyline is String && encodedPolyline.isNotEmpty){
        _acceptedRouteTripId = acceptedTripId;
        _acceptedRoutePolyline = encodedPolyline;
      }
    }else{
      remainingDistance(acceptedTripId, mapBound: true);
    }
  }

  /// Draws the route that came with the accept response once the map is in a trip state,
  /// or asks the server for it when the accept response had none.
  void showAcceptedRoute(String tripId){
    final String? acceptedPolyline = _acceptedRoutePolyline;
    if(_acceptedRouteTripId == tripId && acceptedPolyline != null){
      _acceptedRoutePolyline = null;
      Get.find<RiderMapController>().getDriverToPickupOrDestinationPolyline(acceptedPolyline, mapBound: true);
    }else{
      remainingDistance(tripId, mapBound: true);
    }
  }

  void clearAccepting(){
    accepting = false;
    onPressedTripId = null;
    update();
  }


  String _verificationCode = '';
  String _otp = '';
  String get otp => _otp;
  String get verificationCode => _verificationCode;

  void updateVerificationCode(String query) {
    _verificationCode = query;
    if(_verificationCode.isNotEmpty){
      _otp = _verificationCode;
    }
    update();
  }

  void clearVerificationCode() {
    _verificationCode = '';
    update();
  }


  Uint8List? imageFile;

  Future<Response> matchOtp(String tripId, String otp, List<MultipartBody> proofImages, {required String tripBookingId}) async {
    isPinVerificationLoading = true;
    update();
    if (kDebugMode) {
      print('otp and id ===> $tripId/$otp');
    }
    Response response = await rideServiceInterface.matchOtp(tripId, otp, proofImages, tripBookingId: tripBookingId);
    if (response.statusCode == 200) {

      if(tripDetail?.type != 'parcel'){
        Get.find<SafetyAlertController>().checkDriverNeedSafety();
      }

      clearVerificationCode();
      if(tripDetail!.type! == 'parcel' &&  tripDetail?.parcelInformation?.payer == 'sender'){
        Get.find<RiderMapController>().setRideCurrentState(RideState.ongoing);
        getFinalFare(tripId, tripBookingId: tripDetail!.bookings![0].bookingId!).then((value) {
          if(value.statusCode == 200){
            Get.to(()=> const PaymentReceivedScreen(fromParcel: true,));
          }
        });
      }else{
        remainingDistance(tripDetail!.id!,mapBound: true);
        // The details response derives the ride state (applyTripDetail); fall back only if it fails.
        getRideDetails(tripDetail!.id!).then((value){
          if(value.statusCode != 200){
            Get.find<RiderMapController>().setRideCurrentState(RideState.ongoing);
          }else{
            // The details now carry start_coordinates: move the pickup pin to the actual pickup.
            Get.find<RiderMapController>().setMarkersInitialPosition(fitCamera: false);
          }
        });
      }

      if(otp.isEmpty){
        showCustomSnackBar('trip_started'.tr, isError: false);
      }else{
        showCustomSnackBar('otp_verified_successfully'.tr, isError: false);
      }

      isPinVerificationLoading = false;
      final String snapshotTripId = tripDetail!.id!;
      Future.delayed(const Duration(seconds: 12)).then((value) async{
        // The map screen may have been left (and its GoogleMapController disposed) during the delay.
        final mapController = Get.find<RiderMapController>().mapController;
        if(mapController == null) return;
        try {
          imageFile = await mapController.takeSnapshot();
        } catch (e) {
          imageFile = null;
          if (kDebugMode) {
            print('trip snapshot failed: $e');
          }
        }
        if(imageFile != null) {
          // Upload the snapshot as JPEG (q70) instead of an uncompressed PNG.
          try {
            imageFile = await FlutterImageCompress.compressWithList(imageFile!, quality: 70, format: CompressFormat.jpeg);
          } catch (_) {}
        }
        if(imageFile!= null) {
          uploadScreenShots(snapshotTripId, XFile.fromData(imageFile!), tripBookingId: tripBookingId);
        }
      });

      PusherHelper().tripCancelAfterOngoing(tripDetail!.id!);
      PusherHelper().tripPaymentSuccessful(tripDetail!.id!);

    }else{
      final Map? error = ApiChecker.firstError(response);
      if(error != null) {
        showCustomSnackBar('${error['error_code']}',subMessage: '${error['message']}');
      }else {
        // Network failure or an unexpected body: show the generic message instead of throwing.
        ApiChecker.checkApi(response);
      }
      isPinVerificationLoading = false;
    }
    update();
    return response;
  }


  RemainingDistanceModel? matchedMode;
  List<RemainingDistanceModel> remainingDistanceItem = [];

  /// Driver → pickup previews of offered requests, per trip id. Kept apart from [matchedMode] and the
  /// drawn route, which belong to the trip on the map.
  final Map<String, RemainingDistanceModel> _pickupPreviews = {};
  final Map<String, DateTime> _pickupPreviewCheckedAt = {};
  /// Where the driver was when each preview was asked for.
  final Map<String, LatLng> _pickupPreviewCheckedFrom = {};
  final Set<String> _pickupPreviewsLoading = {};
  /// Each preview is a Maps call on the server: at most one per trip in this time, and a loaded
  /// preview is only asked for again once the driver moved more than [_pickupPreviewMinMoveMeters].
  static const Duration _pickupPreviewMinInterval = Duration(minutes: 3);
  static const double _pickupPreviewMinMoveMeters = 300;

  RemainingDistanceModel? pickupPreview(String tripId) => _pickupPreviews[tripId];
  bool isPickupPreviewLoading(String tripId) => _pickupPreviewsLoading.contains(tripId);

  /// Loads the pickup preview of the pending request [tripId] (get-routes answers a pending trip with
  /// the way from the driver to its pickup). Only for the request sheet of an offered trip; list cards
  /// use the on-device estimate (PickupEstimateHelper). Skipped while loading, within
  /// [_pickupPreviewMinInterval] of the last call, and when a preview is loaded and the driver has not
  /// moved more than [_pickupPreviewMinMoveMeters] since.
  Future<void> loadPickupPreview(String tripId) async {
    // The route asked for when the request was opened (same call) seeds the preview: see _applyRouteResponse.
    if(tripId.isEmpty || _pickupPreviewsLoading.contains(tripId) || _routeRequestsInFlight.containsKey(tripId)) return;

    final LatLng? driverPosition = PickupEstimateHelper.driverPosition();
    final DateTime? checkedAt = _pickupPreviewCheckedAt[tripId];
    if(checkedAt != null) {
      if(DateTime.now().difference(checkedAt) < _pickupPreviewMinInterval) return;
      final LatLng? checkedFrom = _pickupPreviewCheckedFrom[tripId];
      if(_pickupPreviews.containsKey(tripId) && checkedFrom != null && driverPosition != null
          && PickupEstimateHelper.metersBetween(checkedFrom, driverPosition) <= _pickupPreviewMinMoveMeters) {
        return;
      }
    }

    _pickupPreviewsLoading.add(tripId);
    if(driverPosition != null) {
      _pickupPreviewCheckedFrom[tripId] = driverPosition;
    }
    try {
      final Response response = await rideServiceInterface.remainDistance(tripId);
      final dynamic body = response.body;
      if(response.statusCode == 200 && body is List && body.isNotEmpty && body.first is Map) {
        _pickupPreviews[tripId] = RemainingDistanceModel.fromJson(Map<String, dynamic>.from(body.first));
      }
    } finally {
      _pickupPreviewsLoading.remove(tripId);
      final DateTime now = DateTime.now();
      _pickupPreviewCheckedAt[tripId] = now;
      // Requests are short-lived: forget previews nobody asked for in a while.
      _pickupPreviewCheckedAt.removeWhere((id, at) => now.difference(at) > const Duration(minutes: 10));
      _pickupPreviews.removeWhere((id, _) => !_pickupPreviewCheckedAt.containsKey(id));
      _pickupPreviewCheckedFrom.removeWhere((id, _) => !_pickupPreviewCheckedAt.containsKey(id));
    }
    update();
  }

  static const _polylineStates = ['accepted', 'ongoing', 'outForPickup'];
  static const _arrivalRadiusMeters = 100;

  /// The route is refreshed every few seconds during a trip, so each arrival is reported (and the
  /// sound played) once per booking; a failed report is retried on the next refresh.
  final Set<String> _pickupArrivalSentFor = {};
  final Set<String> _destinationArrivalSentFor = {};
  final AudioPlayer _arrivalSoundPlayer = AudioPlayer();

  final Map<String, Future<Response>> _routeRequestsInFlight = {};
  /// A call made while the trip's request runs is queued (value: mapBound) and runs once after it,
  /// so the newest saved location is still used without stacking requests.
  final Map<String, bool> _routeRefreshQueued = {};

  Future<Response> remainingDistance(String tripId, {bool mapBound = false}) {
    final Future<Response>? running = _routeRequestsInFlight[tripId];
    if (running != null) {
      _routeRefreshQueued[tripId] = (_routeRefreshQueued[tripId] ?? false) || mapBound;
      return running;
    }

    final Future<Response> request = _requestRemainingDistance(tripId, mapBound: mapBound).whenComplete(() {
      _routeRequestsInFlight.remove(tripId);
      final bool? queuedMapBound = _routeRefreshQueued.remove(tripId);
      if (queuedMapBound != null) {
        remainingDistance(tripId, mapBound: queuedMapBound);
      }
    });
    _routeRequestsInFlight[tripId] = request;
    return request;
  }

  Future<Response> _requestRemainingDistance(String tripId, {bool mapBound = false}) async {
    final RiderMapController mapController = Get.find<RiderMapController>();
    // Ask the server to skip the line only when it is drawn and kept as is: a mapBound call
    // (accept, map open, status change, resume) fits the camera to it, so it always gets the line.
    final String? knownPolylineHash = !mapBound && _polylineStates.contains(mapController.currentRideState.name)
        ? mapController.drawnRouteHash(tripId) : null;
    final response = await rideServiceInterface.remainDistance(tripId, knownPolylineHash: knownPolylineHash);

    if (response.statusCode == 200 && response.body is List) {
      _applyRouteResponse(tripId, response.body as List, mapBound: mapBound);

      // The line was not resent, but another line replaced the drawn one while waiting: fetch it in full once.
      final List body = response.body as List;
      final bool isLineSkipped = knownPolylineHash != null && body.isNotEmpty && body.first is Map && body.first['polyline_changed'] == false;
      if (isLineSkipped && mapController.drawnRouteHash(tripId) != knownPolylineHash
          && _polylineStates.contains(mapController.currentRideState.name)) {
        _routeRefreshQueued[tripId] = (_routeRefreshQueued[tripId] ?? false) || mapBound;
      }
    }

    update();
    return response;
  }

  /// Stores a get-routes reply (also used for the route that comes with the accept response).
  void _applyRouteResponse(String tripId, List body, {bool mapBound = false}) {
    final mapController = Get.find<RiderMapController>();

    // encoded_polyline is null (polyline_changed: false) when the line drawn now is unchanged: keep it.
    final dynamic encodedPolyline = body.isNotEmpty && body.first is Map ? body.first['encoded_polyline'] : null;
    if (encodedPolyline is String && encodedPolyline.isNotEmpty && _polylineStates.contains(mapController.currentRideState.name)) {
      final dynamic polylineHash = body.first['polyline_hash'];
      mapController.getDriverToPickupOrDestinationPolyline(
        encodedPolyline, mapBound: mapBound,
        routeTripId: tripId, routeHash: polylineHash is String ? polylineHash : null,
      );
    }

    remainingDistanceItem = body.whereType<Map>().map((item) => RemainingDistanceModel.fromJson(Map<String, dynamic>.from(item))).toList();
    if (remainingDistanceItem.isNotEmpty) {
      matchedMode = remainingDistanceItem.first;
      // For an offered (pending) trip this is the driver → pickup route: reuse it as the request
      // sheet's pickup preview instead of asking for the same route again.
      if (tripDetail?.id == tripId && tripDetail?.currentStatus == AppConstants.pending) {
        _pickupPreviews[tripId] = remainingDistanceItem.first;
        _pickupPreviewCheckedAt[tripId] = DateTime.now();
        final LatLng? driverPosition = PickupEstimateHelper.driverPosition();
        if (driverPosition != null) {
          _pickupPreviewCheckedFrom[tripId] = driverPosition;
        }
      }
    }

    _checkPickupArrival(tripId);
    _checkDestinationArrival(tripId, mapController);
  }

  /// Reports "arrived at pickup" once per booking, picked by booking id (not by list position):
  /// of the bookings still to be picked up, the nearest pickup within the radius. A shared trip
  /// can have several, and the per-booking route ends at that booking's own pickup.
  void _checkPickupArrival(String tripId) {
    final trip = tripDetail;
    final mode = matchedMode;
    if (trip == null || mode == null) return;

    Bookings? arrivedBooking;
    double? arrivedDistanceKm;
    for (final Bookings booking in trip.bookings ?? []) {
      final BookingWiseDistance? bookingRoute = mode.routeForBooking(booking.bookingId);
      final double? distanceKm = bookingRoute?.distance;
      if (bookingRoute == null || distanceKm == null || distanceKm * 1000 > _arrivalRadiusMeters) continue;

      // The status in the route reply is newer than the loaded trip details (which can still say pending).
      final String? status = bookingRoute.currentStatus ?? booking.currentStatus;
      if (status != AppConstants.accepted && status != AppConstants.outForPickup) continue;

      if (arrivedDistanceKm == null || distanceKm < arrivedDistanceKm) {
        arrivedBooking = booking;
        arrivedDistanceKm = distanceKm;
      }
    }

    final String bookingId = arrivedBooking?.bookingId ?? '';
    if (bookingId.isEmpty || !_pickupArrivalSentFor.add(bookingId)) return;

    arrivalPickupPoint(tripId, tripBookingId: bookingId).then((response) {
      if (response.statusCode != 200) _pickupArrivalSentFor.remove(bookingId);
    });
    // Local booking status is stale (still pending): refresh the trip details once for this booking.
    if (arrivedBooking?.currentStatus == AppConstants.pending) {
      getRideDetails(tripId);
    }
  }

  void _checkDestinationArrival(String tripId, RiderMapController mapController) {
    final trip = tripDetail;
    final mode = matchedMode;
    if (trip == null || mode == null) return;

    final isOngoing = trip.currentStatus == 'ongoing';
    final isPicked = mode.isPicked == true;

    final String bookingId = destinationBookingId;
    if (isOngoing && isPicked && mapController.isInside && _destinationArrivalSentFor.add(bookingId)) {
      arrivalDestination(tripId, 'destination', tripBookingId: bookingId).then((response) {
        if (response.statusCode != 200) _destinationArrivalSentFor.remove(bookingId);
      });
      _arrivalSoundPlayer.play(AssetSource('notification.wav'));
    }
  }

  /// The booking being dropped off: the first ongoing one, else the first booking of the trip.
  String get destinationBookingId {
    final bookings = tripDetail?.bookings ?? [];
    if (bookings.isEmpty) return '';
    final ongoing = bookings.where((b) => b.currentStatus == AppConstants.ongoing);
    return (ongoing.isNotEmpty ? ongoing.first : bookings.first).bookingId ?? '';
  }

  bool isStatusUpdating = false;

  /// True from a trip "end"/"complete" action until its navigation starts or a call fails, so it can't run twice.
  bool isCompleting = false;

  /// Runs [completion] (update-status → final-fare → navigation) unless one is already in flight.
  Future<void> runTripCompletion(Future<void> Function() completion) async {
    if(isCompleting) return;
    isCompleting = true;
    update();
    try {
      await completion();
    } finally {
      isCompleting = false;
      update();
    }
  }

  Future<Response> tripStatusUpdate(String status,String id, String message, String cancellationCause, List<MultipartBody> proofImages, {String? dateTime, required String tripBookingId}) async {
    isLoading = true;
    isStatusUpdating = true;
    update();
    Response response = await rideServiceInterface.tripStatusUpdate(status, id,cancellationCause,dateTime ?? '', proofImages, tripBookingId: tripBookingId);

    if (response.statusCode == 200) {
      if(tripDetail?.type == AppConstants.sharedRequest && ((tripDetail?.bookings ?? []).length == 2)){
        Get.find<SafetyAlertController>().cancelDriverNeedSafetyStream();
        remainingDistance(id, mapBound: true);
      }else{
        Get.find<TripController>().othersCancellationController.clear();
        Get.find<SafetyAlertController>().cancelDriverNeedSafetyStream();
        showCustomSnackBar(message.tr, isError: false);
        Get.find<OtpTimeCountController>().clearAllImages();
      }

      isLoading = false;
    }else{
      isLoading = false;
      ApiChecker.checkApi(response);
    }
    isStatusUpdating = false;
    update();
    return response;
  }


  PendingRideRequestModel? pendingRideRequestModel;
  PendingRideRequestModel? get getPendingRideRequestModel => pendingRideRequestModel;

  Future<Response> getPendingRideRequestList(int offset, {int limit = 10, bool isUpdate = false}) async {
    isPendingListLoading = true;
    if(isUpdate){
      update();
    }
    // Compact items carry no fare biddings, which the bid button needs; use them only when bidding is off.
    final bool compact = !(Get.find<SplashController>().config?.bidOnFare ?? false);
    Response response = await rideServiceInterface.getPendingRideRequestList(offset, limit: limit, compact: compact);
    pendingListError = response.statusCode != 200;
    if (response.statusCode == 200) {
      // Only page 1 replaces the list; later pages are appended to it.
      if(offset == 1){
        pendingRideRequestModel?.data = [];
        pendingRideRequestModel?.totalSize = 0;
        pendingRideRequestModel?.offset = '1';
      }
      if(response.body['data'] != null && response.body['data'] != ''){
        if(offset == 1 || pendingRideRequestModel?.data == null){
          pendingRideRequestModel = PendingRideRequestModel.fromJson(response.body);
        }else{
          final PendingRideRequestModel page = PendingRideRequestModel.fromJson(response.body);
          pendingRideRequestModel!.totalSize = page.totalSize;
          pendingRideRequestModel!.offset = page.offset;
          pendingRideRequestModel!.data!.addAll(page.data!);
        }
      }

      isPendingListLoading = false;
    }
    else{
      pendingRideRequestModel?.data = [];
      pendingRideRequestModel?.totalSize = 0;
      pendingRideRequestModel?.offset = '1';
      isPendingListLoading = false;
      if(!(Get.find<ProfileController>().profileInfo?.vehicle == null  && Get.find<ProfileController>().isFirstTimeShowBottomSheet)){
       // ApiChecker.checkApi(response);
      }
    }
    update();
    return response;
  }


  TripDetail? finalFare;
  Future<Response> getFinalFare(String tripId, {required String tripBookingId}) async {
    isFinalFareLoading = true;
    // Never let another trip's fare show while this one loads (same-trip refreshes keep it on screen).
    if(finalFare?.id != tripId){
      finalFare = null;
    }
    update();
    Response response = await rideServiceInterface.getFinalFare(tripId, tripBookingId: tripBookingId);
    if (response.statusCode == 200 ) {
      Get.find<RiderMapController>().initializeData();
      if(response.body['data'] != null){
        finalFare = TripDetailsModel.fromJson(response.body).data!;

      }
      isFinalFareLoading = false;
    }else{
      isFinalFareLoading = false;
      ApiChecker.checkApi(response);
    }
    update();
    return response;
  }


  Future<TripDetail?> getBookingFinalFare(String tripId, String tripBookingId) async {
    Response response = await rideServiceInterface.getFinalFare(tripId, tripBookingId: tripBookingId);
    if (response.statusCode == 200 && response.body['data'] != null) {
      return TripDetailsModel.fromJson(response.body).data;
    }
    ApiChecker.checkApi(response);
    return null;
  }

  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  final DateFormat _dateFormat = DateFormat('yyyy-MM-d');
  DateTime get startDate => _startDate;
  DateTime get endDate => _endDate;
  DateFormat get dateFormat => _dateFormat;

  void selectDate(String type, BuildContext context){
    showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2022),

      lastDate: DateTime(2030),
    ).then((date) {
      if (type == 'start'){
        _startDate = date!;
      }else{
        _endDate = date!;
      }

      update();
    });
  }



  Future<Response> arrivalPickupPoint(String tripId, {required String tripBookingId}) async {
    if (kDebugMode) {
      print('details api call-====> $tripId');
    }
    Response response = await rideServiceInterface.arrivalPickupPoint(tripId, tripBookingId: tripBookingId);
    if (response.statusCode == 200) {
    }else{
    //  ApiChecker.checkApi(response);
    }
    update();
    return response;
  }

  /// Reports the minutes the driver stood still during the ongoing trip. Silent on purpose
  /// (no snackbar, no loading state): it runs while the driver is driving, and the caller
  /// retries a failed send with the next idle period.
  Future<Response> sendIdleTime(String tripId, int idleMinutes) async {
    final Response response = await rideServiceInterface.sendIdleTime(tripId, idleMinutes);
    if (response.statusCode == 401) {
      ApiChecker.checkApi(response);
    }
    return response;
  }

  Future<Response> arrivalDestination(String tripId, String type, {required String tripBookingId}) async {
    Response response = await rideServiceInterface.arrivalDestination(tripId, type, tripBookingId: tripBookingId);
    if (response.statusCode == 200) {
      if (kDebugMode) {
        print("===Arrived destination aria===");
      }
    }else{

      ApiChecker.checkApi(response);
    }
    update();
    return response;
  }

  // bool isPauseLoading = false;
  // Future<Response> waitingForCustomer (String tripId, String waitingStatus) async {
  //   isLoading = true;
  //   isPauseLoading = true;
  //   update();
  //   Response response = await rideServiceInterface.waitingForCustomer(tripId, waitingStatus);
  //   if (response.statusCode == 200) {
  //     getRideDetails(tripId);
  //     isLoading = false;
  //     showCustomSnackBar('trip_status_updated_successfully'.tr, isError: false);
  //   }else{
  //     isLoading = false;
  //     ApiChecker.checkApi(response);
  //   }
  //   isPauseLoading = false;
  //   update();
  //   return response;
  // }

  Future<void> focusOnBottomSheet(GlobalKey<ExpandableBottomSheetState> key) async {
    if(key.currentState?.expansionStatus == ExpansionStatus.expanded) {
      // ignore: invalid_use_of_protected_member
      key.currentState?.reassemble();
      await Future.delayed(const Duration(milliseconds: 500));
    }
    key.currentState?.expand();
  }

  ParcelListModel? parcelListModel;
  Future<Response> getOngoingParcelList() async {
    Response? response = await rideServiceInterface.getOnGoingParcelList(1);
    parcelListError = response!.statusCode != 200;
    if(response.statusCode == 200 ){
      if(response.body['data'] != null){
        parcelListModel = ParcelListModel.fromJson(response.body);
      }
    }else{
      ApiChecker.checkApi(response);
    }
    update();
    _calculateTotalParcelWeight();
    return response;
  }

  void _calculateTotalParcelWeight(){
    totalParcelWeight = 0;
    totalParcelCount = 0;
    if(parcelListModel != null){
      totalParcelCount = parcelListModel!.data!.length;
      for(int i = 0 ; i< parcelListModel!.data!.length ; i++){
        totalParcelWeight += double.parse(parcelListModel?.data?[i].parcelInformation?.weight ?? '0');
      }
    }
  }

  ParcelListModel? unpaidParcelListModel;
  Future<Response> getUnpaidParcelList() async {
    Response? response = await rideServiceInterface.getUnpaidParcelList(1);
    if(response!.statusCode == 200 ){
      if(response.body['data'] != null){
        unpaidParcelListModel = ParcelListModel.fromJson(response.body);
      }
    }else{
      ApiChecker.checkApi(response);
    }
    update();
    return response;
  }

  /// Cached per video URL so repeated detail loads / rebuilds never re-download the video.
  Future<String?> getVideoThumbnail(String videoUrl) {
    return _videoThumbnailCache.putIfAbsent(videoUrl, () => generateThumbnail(videoUrl).catchError((_) {
      _videoThumbnailCache.remove(videoUrl);
      return null;
    }));
  }

  Future<String?> generateThumbnail(String filePath) async {
    final directory = await getTemporaryDirectory();

    final thumbnailPath = await VideoThumbnail.thumbnailFile(
      video: filePath, // Replace with your video URL
      thumbnailPath: directory.path,
      imageFormat: ImageFormat.PNG,  // You can use JPEG or WEBP too
      maxHeight: 100,                 // Specify the height of the thumbnail
      maxWidth: 200,                 // Specify the Width of the thumbnail
      quality: 1,                    // Quality of the thumbnail
    );

    return thumbnailPath;
  }

  String loadingId = '';

  /// Opens trip [tripId] via [open] (details/fare fetch -> navigation), using [loadingId] as the
  /// tap guard + spinner id so repeated taps never stack requests or screens.
  Future<void> runTripOpen(String tripId, Future<void> Function() open) async {
    if(loadingId.isNotEmpty) return;
    loadingId = tripId;
    update();
    try {
      await open();
    } finally {
      loadingId = '';
      update();
    }
  }
  Future<Response> checkDriverReachedDestination(String tripId) async {
    isLoading = true;
    update();
    Response response = await rideServiceInterface.remainDistance(tripId);
    if (response.statusCode == 200) {
      getRideDetails(tripId);
      isLoading = false;
      if(response.body is List && (response.body as List).isNotEmpty && response.body[0]['encoded_polyline'] is String) {
        Get.find<RiderMapController>().checkDriverReachedDestination(response.body[0]['encoded_polyline']);
      }

      remainingDistanceItem = [];
      response.body.forEach((distance) {
        remainingDistanceItem.add(RemainingDistanceModel.fromJson(distance));
      });

      if(remainingDistanceItem.isNotEmpty){
        matchedMode =  remainingDistanceItem[0];
      }

    }else{
      isLoading = false;
    }
    update();
    return response;
  }

  void showSafetyAlertTooltip(){
    justTheController.showTooltip();
  }

  Future<Response> startForPickup(String tripId, {required String tripBookingId}) async {
    isPinVerificationLoading = true;
    update();

    Response response = await rideServiceInterface.startForPickup(tripId, tripBookingId: tripBookingId);
    if (response.statusCode == 200) {
        // The details response derives the ride state (applyTripDetail); fall back only if it fails.
        getRideDetails(tripDetail!.id!).then((value){
          if(value.statusCode != 200){
            Get.find<RiderMapController>().setRideCurrentState(RideState.outForPickup);
          }
        });

      // if(otp.isEmpty){
      //   showCustomSnackBar('trip_started'.tr, isError: false);
      // }else{
      //   showCustomSnackBar('otp_verified_successfully'.tr, isError: false);
      // }

      isPinVerificationLoading = false;

    }else{
      isPinVerificationLoading = false;
    }
    update();
    return response;
  }

  void toggleShowDriverNearByTooltip(bool action){
    isShowDriverArrivalTooltip = action;
    update();
  }

  bool isAllSharedRidesCompleted() {
    final bookings = tripDetail?.bookings;

    if (bookings == null || bookings.isEmpty) {
      return true;
    }

    return bookings.every(_isBookingSettled);
  }

  bool _isBookingSettled(Bookings booking) {
    final isFinished = booking.currentStatus == AppConstants.completed || booking.currentStatus == AppConstants.cancelled;

    final paidFare = double.tryParse('${booking.paidFare}') ?? 0;
    final isPaymentSettled = booking.paymentStatus == AppConstants.paid || (booking.paymentStatus == AppConstants.unPaid && paidFare == 0);

    return isFinished && isPaymentSettled;
  }

}