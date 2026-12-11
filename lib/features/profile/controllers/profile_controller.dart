import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:ride_sharing_user_app/data/api_checker.dart';
import 'package:ride_sharing_user_app/data/api_client.dart';
import 'package:ride_sharing_user_app/features/auth/domain/models/additional_field_model.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/out_of_zone/controllers/out_of_zone_controller.dart';
import 'package:ride_sharing_user_app/features/profile/domain/models/level_model.dart';
import 'package:ride_sharing_user_app/features/profile/domain/services/profile_service_interface.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/helper/country_code_picke.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/battery_optimization_helper.dart';
import 'package:ride_sharing_user_app/helper/file_validation_helper.dart';
import 'package:ride_sharing_user_app/helper/idle_time_tracker.dart';
import 'package:ride_sharing_user_app/helper/location_foreground_service.dart';
import 'package:ride_sharing_user_app/helper/location_task_handler.dart';
import 'package:ride_sharing_user_app/helper/pusher_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/profile/domain/models/categoty_model.dart';
import 'package:ride_sharing_user_app/features/profile/domain/models/profile_model.dart';
import 'package:ride_sharing_user_app/features/profile/domain/models/reward_model.dart';
import 'package:ride_sharing_user_app/features/profile/domain/models/vehicle_brand_model.dart';
import 'package:ride_sharing_user_app/features/profile/domain/models/vehicle_body.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/config.dart';
import 'package:ride_sharing_user_app/common_widgets/confirmation_dialog_widget.dart';

class ProfileController extends GetxController implements GetxService{
  final ProfileServiceInterface profileServiceInterface;

  ProfileController({required this.profileServiceInterface});


  bool isLoading = false;
  List<RewardModel> rewardList = [];
  List<String> termList = [];

  List<String> profileType = ['my_profile','my_level','my_vehicle',];

  int _profileTypeIndex = 0;
  int get profileTypeIndex => _profileTypeIndex;
  List<int> profileTypeIndexList = [];
  List<MultipartDocument> documents = [];
  XFile? objFile;
  XFile? get otherFile => objFile;
  List<XFile> listOfDocuments = [];
  List<String>? oldDocuments;
  bool isFirstTimeShowBottomSheet = true;
  bool isCashInHandWarningShow = false;
  bool isCashInHandHoldAccount = false;
  bool isShowFaceVerificationBottomSheet = true;

  TimeTrack? timeTrack;

  ///For Additional Data update
  List<AdditionalFieldModel> _additionalFields = [];
  List<AdditionalFieldModel> get additionalFields => _additionalFields;

  Map<String, TextEditingController> _additionalFieldControllers = {};
  Map<String, TextEditingController> get additionalFieldControllers => _additionalFieldControllers;

  Map<String, FocusNode> _additionalFieldFocusNodes = {};
  Map<String, FocusNode> get additionalFieldFocusNodes => _additionalFieldFocusNodes;
  Map<String, List<dynamic>> _additionalFieldFiles = {};
  Map<String, List<dynamic>> get additionalFieldFiles => _additionalFieldFiles;
  Map<String, dynamic> _additionalFieldCheckValues = {};
  Map<String, dynamic> get additionalFieldCheckValues => _additionalFieldCheckValues;
  final Map<String, String> _additionalFieldPhoneCountryCodes = {};
  Map<String, String> get additionalFieldPhoneCountryCodes => _additionalFieldPhoneCountryCodes;

  final Map<String, dynamic> additionalData = {};
  List<MultipartBody> additionalFiles = [];
  Map<String, dynamic> oldAdditionalImages = {};



  void updateFirstTimeShowBottomSheet(bool status){
    isFirstTimeShowBottomSheet = status;
  }

  void updateFaceVerificationBottomSheet(bool status){
    isShowFaceVerificationBottomSheet = status;
  }

  void setProfileTypeIndex(int index,{bool isUpdate = false}){
    _profileTypeIndex = index;
    if(index == 0){
      profileTypeIndexList = [];
      profileTypeIndexList.add(0);
    }else{
      profileTypeIndexList.remove(index);
      profileTypeIndexList.add(index);
    }
    if(isUpdate){
      update();
    }
  }

  void moveToPreviousProfileType(){
    _profileTypeIndex = profileTypeIndexList[profileTypeIndexList.length - 2];
    profileTypeIndexList.removeLast();
    update();
  }


  final zoomDrawerController = ZoomDrawerController();
  bool toggle = false;

  void toggleDrawer() {
    zoomDrawerController.toggle?.call();
    toggle = ! toggle;
    debugPrint("Toggle drawer===>$toggle");
    update();
  }

  int _offerSelectedIndex = 0;
  int get offerSelectedIndex => _offerSelectedIndex;

  void setOfferTypeIndex(int index){
    _offerSelectedIndex = index;
    update();
  }

  ProfileInfo? profileInfo;

  String driverName = '';
  String driverImage = '';
  String driverId = '';


  String isOnline = '0';
  Future<Response> getProfileInfo() async {
    isLoading = true;
    Response? response = await profileServiceInterface.getProfileInfo();
    if(response!.statusCode == 200){
      profileInfo = ProfileModel.fromJson(response.body).data!;
      Get.find<AuthController>().addImageAndRemoveMultiParseData();
      checkCashInHandWarningShow();
      driverId = profileInfo!.id!;
      // Registry-backed: repeat calls for the same driver are no-ops, and the subscription is
      // deferred until the socket connects (covers sessions where the splash/login path didn't subscribe).
      PusherHelper().driverTripRequestSubscribe(driverId);
      PusherHelper().driverSharedTripRequestSubscribe(driverId);
      driverImage = profileInfo!.profileImage??'';
      final String previousIsOnline = isOnline;
      isOnline = profileInfo?.details?.isOnline ?? '0';
      oldDocuments = profileInfo?.documents;
      if (isOnline == "1") {
        // Only start tracking when the driver just went online or tracking is not running;
        // a plain profile refresh must not restart the GPS stream / foreground service.
        if (previousIsOnline != "1" || _locationSubscription == null) {
          await _startLocationRecordWithPermission();
        }
      } else {
        stopLocationRecord();
      }
    }else{
      ApiChecker.checkApi(response);
    }
    isLoading = false;
    update();
    return response;

  }


  Future<void> getDailyLog() async {
    Response? response = await profileServiceInterface.dailyLog();
    if(response!.statusCode == 200){
      timeTrack = TimeTrack.fromJson(response.body['data']);
    }
    update();

  }

  Future<Response> updateProfile(
      String firstName, String lastName, String email, String identityNumber,
      List<String> services, String gender
      ) async {
    isLoading = true;
    update();

    await getAdditionalFieldValues();

    Response? response = await profileServiceInterface.updateProfileInfo(
        firstName: firstName, lastname: lastName, email: email,
        identityType: Get.find<AuthController>().identityType,
        identityNumber: identityNumber,
        profile:  Get.find<AuthController>().pickedProfileFile,
        identityImage:  Get.find<AuthController>().multipartList,
        services: services,
        oldDocuments:  oldDocuments ?? [],
        newDocuments:  Get.find<AuthController>().otherDocuments,
        gender: gender,
        additionalData: additionalData,
        additionalFiles: additionalFiles,
        oldAdditionalImages: oldAdditionalImages
    );
    if(response!.statusCode == 200){
      Get.back();
      showCustomSnackBar('profile_info_updated_successfully'.tr, isError: false);
      isLoading = false;
      getProfileInfo();
      Get.find<AuthController>().clearOtherDocuments();
      disposeAdditionalFields();
    }else{
      isLoading = false;
      ApiChecker.checkApi(response);
    }

    isLoading = false;
    update();
    return response;

  }

  Future<Response> profileOnlineOffline( bool value) async {
    isLoading = true;
    update();
    Response? response = await profileServiceInterface.profileOnlineOffline(value);
    if(response!.statusCode == 200){
      final dynamic data = response.body is Map ? response.body['data'] : null;
      final String? serverIsOnline = data is Map ? data['is_online']?.toString() : null;
      if(serverIsOnline == '1' || serverIsOnline == '0'){
        // The server's resulting state (the request asks for [value]; it may already have been so).
        isOnline = serverIsOnline!;
      }else if(isOnline == "0"){
        // Older server without `data.is_online`: it toggled.
        isOnline = "1";
      }else if(isOnline == "1"){
        isOnline = "0";
      }
      // A later getProfileInfo is no longer guaranteed to run, so tracking is stopped here; going online
      // starts it via startLocationRecordIfNotRunning() once the caller has closed its loader dialog
      // (the permission explainer may open a dialog of its own).
      if(isOnline == "0"){
        stopLocationRecord();
      }
    }else{
      Get.back();
      isLoading = false;
      ApiChecker.checkApi(response);
    }
    // Going online is refused while on hold and allowed once the hold is lifted: either way the
    // server has just decided, so the on-hold banner follows it.
    refreshPauseState();
    isLoading = false;
    update();
    return response;

  }

  List<Brand> brandList = [];
  List<VehicleModels> modelList = [];
  int selectedBrandIndex = 0;
  int selectedBrandId = 0;
  int selectedModelId = 0;
  int selectedModelIndex = 0;
  List<int> brandIds = [];
  List<int> modelIds = [];

  Brand? selectedBrand;

  Future<Response> getVehicleBrandList(int offset) async {
    brandIds = [];
    brandIds.add(0);
    isLoading = true;
    Response? response = await profileServiceInterface.getVehicleBrandList(offset);
    if(response!.statusCode == 200){
      brandList = [];
      brandList.add(Brand(id: 'abc', name: 'select_brand_model'.tr, vehicleModels: []));
      brandList.addAll(VehicleBrandModel.fromJson(response.body).data!);

      int index = brandList.indexWhere((value)=> value.name == profileInfo?.vehicle?.brand?.name);
      if(index == -1){
        setBrandIndex(brandList[0], true);
      }else{
        setBrandIndex(brandList[index], true);
      }

    }else{
      ApiChecker.checkApi(response);
    }
    isLoading = false;
    update();
    return response;

  }

  void setBrandIndex(Brand brand, bool notify) {
    selectedBrand = brand;
    modelList = [];
    if(selectedBrand != null){
      modelList.add(VehicleModels(id: 'abc', name: 'select_vehicle_model'));
      modelList.addAll(selectedBrand!.vehicleModels!);

      int index = modelList.indexWhere((value)=> value.name == profileInfo?.vehicle?.model?.name);
      if(index == -1){
        selectedModel = modelList[0];
      }else{
        selectedModel = modelList[index];
      }

    }
    if(notify) {
      update();
    }
  }
  VehicleModels selectedModel = VehicleModels();
  void setModelIndex(VehicleModels model, bool notify) {
    selectedModel = model;
    if(notify) {
      update();
    }
  }


  String selectedFuelType = 'select_fuel_type';
  void setFuelType(String type, bool notify){
    selectedFuelType = type;
    if(notify){
      update();
    }
  }



  List<Category> categoryList =[];
  Future<void> getCategoryList(int offset) async {
    Response? response = await profileServiceInterface.getCategoryList(offset);
    if(response!.statusCode == 200 && response.body['data'] != null){
      categoryList = [];
      categoryList.add(Category(id: 'abc', name: 'select_vehicle_category'));
      categoryList.addAll(CategoryModel.fromJson(response.body).data!);
      int index = categoryList.indexWhere((value)=> value.name == profileInfo?.vehicle?.category?.name);
      if(index == -1){
        selectedCategory = categoryList[0];
      }else{
        selectedCategory = categoryList[index];
      }
    }else{
      isLoading = false;
     ApiChecker.checkApi(response);
    }
    update();
  }


  Category selectedCategory = Category();
  void setCategoryIndex(Category category, bool notify) {
    selectedCategory = category;
    if(notify) {
      update();
    }
  }

  DateTime? _startDate;
  DateTime? _endDate;
  final DateFormat _dateFormat = DateFormat('yyyy-MM-d');
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  DateFormat get dateFormat => _dateFormat;

  void setStartDate(DateTime startDate){
    _startDate = startDate;
  }

  void selectDate(String type, BuildContext context){
    showDatePicker(
      cancelText: 'cancel'.tr,
      confirmText: 'ok'.tr,
      helpText: 'select_date'.tr,
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(DateTime.now().year - 10, DateTime.now().month, DateTime.now().day),
      lastDate: DateTime(DateTime.now().year + 10, DateTime.now().month, DateTime.now().day),
    ).then((date) {
      if (type == 'start'){
        _startDate = date!;
      }else{
        _endDate = date!;
      }
      update();
    });
  }


  bool creating = false;
  Future<void> addNewVehicle(VehicleBody vehicleBody) async {
    creating = true;
    update();
    Response? response = await profileServiceInterface.addNewVehicle(vehicleBody, documents);
    if(response!.statusCode == 200){
      creating = false;
      Get.find<ProfileController>().updateFaceVerificationBottomSheet(false);
      getProfileInfo().then((value) {
        if(value.statusCode == 200){
          Get.offAll(()=> const DashboardScreen());
          showCustomSnackBar('vehicle_added_successfully'.tr, isError: false);
        }
      });
    }else{
      creating = false;
      ApiChecker.checkApi(response);
    }
    creating = false;
    update();
  }

  Future<Response> updateVehicle(VehicleBody vehicleBody, String driverId) async {
    creating = true;
    update();
    Response? response = await profileServiceInterface.updateVehicle(vehicleBody, driverId);
    if(response!.statusCode == 200){
      creating = false;
      getProfileInfo().then((value) {
        if(value.statusCode == 200){
          showCustomSnackBar(response.body['message'], isError: false);
        }
      });
    }else{
      creating = false;
      ApiChecker.checkApi(response);
    }
    creating = false;
    update();
    return response;
  }

  void clearVehicleData(){
    listOfDocuments = [];
  }


  File? selectedFileForImport = File('');
  void setSelectedFileName(File fileName){
    selectedFileForImport = fileName;
    update();
  }


  Future<bool> pickOtherFile(bool isRemove) async {
    if(isRemove){
      objFile=null;
    }else{
      final PlatformFile? pickedFile = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['csv', 'doc','jpeg','jpg','pdf','png','webp','xlsx', 'docx', 'zip'],
      );
      if (pickedFile != null) {
       final XFile xFile = pickedFile.xFile;
       if(await FileValidationHelper.validateDocumentFileSizeAsync(file: xFile)){
         listOfDocuments.add(xFile);
         objFile = xFile;
         documents.add(MultipartDocument('upload_documents[]', objFile));
       }
      }
    }
    update();
    return true;
  }

  void removeFile(int index) async {
    listOfDocuments.removeAt(index);
    documents.removeAt(index);
    update();
  }


  StreamSubscription? _locationSubscription;
  Position? _lastProcessedPosition;
  DateTime? _lastProcessedAt;
  final IdleTimeTracker _idleTimeTracker = IdleTimeTracker();
  /// Latest fix of the tracking stream (null while tracking is stopped); lets other features
  /// (e.g. the out-of-zone check) reuse it instead of requesting the GPS themselves.
  Position? _lastKnownPosition;
  Position? get lastKnownPosition => _lastKnownPosition;
  /// Cached result of [LocationForegroundService.isRunning] (set on start/stop) so the position
  /// listener does not make platform calls on every fix.
  bool _isLocationServiceRunning = false;

  LocationSettings _locationSettings() {
    if (!kIsWeb && GetPlatform.isAndroid) {
      return AndroidSettings(distanceFilter: 5, intervalDuration: const Duration(seconds: 3));
    }
    return const LocationSettings(distanceFilter: 5);
  }

  /// Starts tracking (with the permission check) unless it is already running.
  Future<void> startLocationRecordIfNotRunning() async {
    if(_locationSubscription == null){
      await _startLocationRecordWithPermission();
    }
  }

  /// Starts tracking, first asking for location permission (with the explainer dialog) when needed.
  Future<void> _startLocationRecordWithPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if(permission == LocationPermission.denied || permission == LocationPermission.deniedForever
        || ((kIsWeb || GetPlatform.isIOS) ? false : permission == LocationPermission.whileInUse)) {
      Get.dialog(ConfirmationDialogWidget(
        icon: Images.location,
        description: 'this_app_collects_location_data'.tr,
        onYesPressed: () {
          Get.back();
          _checkPermission(() => startLocationRecord());
        },
      ), barrierDismissible: false);
    }else {
      startLocationRecord();
    }
  }

  bool get _isTripActive {
    List<String> status = ['accepted', 'ongoing', 'outForPickup'];
    return Get.find<RideController>().tripDetail != null && status.contains(Get.find<RiderMapController>().currentRideState.name) && Get.find<AuthController>().getUserToken() != '';
  }

  void startLocationRecord() {
    // Foreground service: keeps uploading the location when the app is in the background or killed.
    _startLocationService();
    // While the service runs it does the upload; refresh the route only after it has saved the location.
    LocationForegroundService.listenForLocationUploads(_refreshActiveTripRoute);

    if (_locationSubscription != null) {
      _locationSubscription!.cancel();
    }

    Get.find<OutOfZoneController>().resumeListener();

    _tripHeartbeatTimer?.cancel();
    _tripHeartbeatTimer = Timer.periodic(_tripHeartbeatInterval, (_) => _sendTripHeartbeatIfServiceNotRunning());

    _locationSubscription = Geolocator.getPositionStream(locationSettings: _locationSettings()).listen((newLocalData) async {
      _lastKnownPosition = newLocalData;
      bool isTripActive = _isTripActive;

      _syncTripContextToService(isTripActive);

      // Needs every position (not only the uploaded ones), so it runs before the filter below.
      _trackIdleTimeIfServiceNotRunning(newLocalData, isTripActive);

      if(isTripActive){
        Get.find<RiderMapController>().setDriverGpsPosition(newLocalData);
      }

      final Position? lastPosition = _lastProcessedPosition;
      if(lastPosition != null) {
        double distance = Geolocator.distanceBetween(
          lastPosition.latitude, lastPosition.longitude, newLocalData.latitude, newLocalData.longitude,
        );
        bool hasLeftRoute = false;
        if(isTripActive){
          hasLeftRoute = Get.find<RiderMapController>().updateRouteWithDriverPosition(LatLng(newLocalData.latitude, newLocalData.longitude));
        }

        if(hasLeftRoute) {
          // Off the drawn route: upload this fix now (or have the service upload its next one), so the
          // route asked for right after that upload is rebuilt from here instead of on the next interval.
          if(_isLocationServiceRunning) {
            LocationForegroundService.requestUpload();
          }
        }else if(!isLocationUploadDue(metersSinceLastUpload: distance, lastUploadAt: _lastProcessedAt, isTripActive: isTripActive)) {
          return;
        }
      }
      _uploadLocationIfServiceNotRunning(newLocalData, isTripActive);
    });

  }

  /// Asks the server for the trip route. Only call it after the latest location was saved,
  /// so the route, distance and ETA are measured from where the driver is now.
  void _refreshActiveTripRoute() {
    final String? tripId = Get.find<RideController>().tripDetail?.id;
    if(_isTripActive && tripId != null) {
      Get.find<RideController>().remainingDistance(tripId);
    }
  }

  void stopLocationRecord() {
    _locationSubscription?.cancel();
    _locationSubscription = null;
    _tripHeartbeatTimer?.cancel();
    _tripHeartbeatTimer = null;
    _lastProcessedPosition = null;
    _lastProcessedAt = null;
    _lastKnownPosition = null;
    Get.find<OutOfZoneController>().stopListener();
    _idleTimeTracker.reset();
    _isLocationServiceRunning = false;
    LocationForegroundService.stop();
  }

  Future<void> _startLocationService() async {
    final bool isStarted = await LocationForegroundService.start(driverId: driverId);
    _isLocationServiceRunning = isStarted;
    if(isStarted) {
      BatteryOptimizationHelper.requestIfNeeded();
    }
  }

  /// Saves the active trip so the foreground service can keep doing the trip handling of this
  /// listener (remainingDistance -> arrived at pickup / destination) once the app is killed.
  void _syncTripContextToService(bool isTripActive) {
    final rideController = Get.find<RideController>();
    final tripDetail = rideController.tripDetail;
    LocationForegroundService.syncTripContext(isTripActive && tripDetail?.id != null ? {
      'trip_id': tripDetail!.id,
      'trip_booking_id': rideController.destinationBookingId,
      'pickup_booking_id': tripDetail.bookings
          ?.firstWhereOrNull((booking) => booking.currentStatus == AppConstants.accepted || booking.currentStatus == AppConstants.outForPickup)
          ?.bookingId,
      'trip_status': tripDetail.currentStatus,
      'completion_radius': Get.find<SplashController>().config?.completionRadius,
    } : null);
  }

  /// Idle time (driver standing still during an `ongoing` trip) is measured and sent by the
  /// foreground service, which keeps working when the app is in the background or killed.
  /// This is the fallback for when the service is not running; while it runs it owns the
  /// measurement, so nothing is counted or sent twice.
  Future<void> _trackIdleTimeIfServiceNotRunning(Position position, bool isTripActive) async {
    if(_isLocationServiceRunning) {
      _idleTimeTracker.reset();
      return;
    }

    final String? tripId = Get.find<RideController>().tripDetail?.id;
    final bool isOngoing = isTripActive && tripId != null && Get.find<RideController>().tripDetail?.currentStatus == AppConstants.ongoing;

    final IdleTimeReport? report = _idleTimeTracker.onPosition(
      ongoingTripId: isOngoing ? tripId : null,
      latitude: position.latitude,
      longitude: position.longitude,
    );
    if(report == null) return;

    final Response response = await Get.find<RideController>().sendIdleTime(report.tripId, report.minutes);
    if(response.statusCode != 200) {
      // Keep the time so it is sent together with the next idle period.
      _idleTimeTracker.onSendFailed(report);
    }
  }

  /// The foreground service uploads the location itself (it keeps running when the app is killed) and
  /// then tells this isolate, which refreshes the route (see [startLocationRecord]). This stream only
  /// uploads as a fallback when the service is not running, and refreshes the route after its own upload.
  /// The last processed position only moves once the location is saved (or the service owns the
  /// upload), so a failed upload is retried with the next fix instead of waiting for the next interval.
  Future<void> _uploadLocationIfServiceNotRunning(Position position, bool isTripActive) async {
    if(_isLocationServiceRunning) {
      _markProcessed(position);
      return;
    }
    if(_isUploadingLocation) return;
    if(!Get.find<AuthController>().isLoggedIn()) {
      _markProcessed(position);
      return;
    }

    _isUploadingLocation = true;
    try {
      final bool isSaved = await Get.find<LocationController>().storeLastLocationApi(
        position.latitude.toString(), position.longitude.toString(),
        recordedAt: position.timestamp.millisecondsSinceEpoch, heading: position.heading, speed: position.speed,
      );
      if(!isSaved) return;
      _markProcessed(position);
    } finally {
      _isUploadingLocation = false;
    }
    if(isTripActive) {
      _refreshActiveTripRoute();
    }
  }

  bool _isUploadingLocation = false;

  /// During an active trip the last fix is re-sent this often when the driver stands still
  /// (the position stream sends nothing then), so the customer's "last seen" stays fresh.
  /// Same rule as the foreground service's heartbeat; this one only runs while the service does not.
  static const Duration _tripHeartbeatInterval = Duration(seconds: AppConstants.tripLocationUpdateIntervalInSeconds);
  Timer? _tripHeartbeatTimer;

  /// Re-sends the last fix (stamped now) when a trip is active, the service is not running and
  /// nothing was saved for an interval. A failed upload is retried on the next tick.
  Future<void> _sendTripHeartbeatIfServiceNotRunning() async {
    final Position? position = _lastKnownPosition;
    final DateTime? lastUploadAt = _lastProcessedAt;
    if(_isLocationServiceRunning || _isUploadingLocation || position == null) return;
    if(lastUploadAt != null && DateTime.now().difference(lastUploadAt) < _tripHeartbeatInterval) return;
    if(!_isTripActive || !Get.find<AuthController>().isLoggedIn()) return;

    _isUploadingLocation = true;
    try {
      final bool isSaved = await Get.find<LocationController>().storeLastLocationApi(
        position.latitude.toString(), position.longitude.toString(),
        recordedAt: DateTime.now().millisecondsSinceEpoch, heading: position.heading, speed: position.speed,
      );
      // Same position, so the route is unchanged: it is not refreshed here.
      if(isSaved) {
        _markProcessed(position);
      }
    } finally {
      _isUploadingLocation = false;
    }
  }

  void _markProcessed(Position position) {
    _lastProcessedPosition = position;
    _lastProcessedAt = DateTime.now();
  }

  void _checkPermission(Function callback) async {
    LocationPermission permission = await Geolocator.requestPermission();
    permission = await Geolocator.checkPermission();
    if(permission == LocationPermission.denied
        || ((kIsWeb || GetPlatform.isIOS) ? false : permission == LocationPermission.whileInUse)) {
      Get.dialog(ConfirmationDialogWidget(description: 'you_denied'.tr, onYesPressed: () async {
        Get.back();
        await Geolocator.requestPermission();
        _checkPermission(callback);
      }, icon: Images.logo,), barrierDismissible: false);
    }else if(permission == LocationPermission.deniedForever) {
      Get.dialog(ConfirmationDialogWidget(description: 'you_denied_forever'.tr, onYesPressed: () async {
        Get.back();
        await Geolocator.openAppSettings();
        _checkPermission(callback);
      }, icon: Images.logo,), barrierDismissible: false);
    }else {
      callback();
    }
    await Permission.notification.isDenied.then((value) {
      if (value) {
        Permission.notification.request();
      }
    });
  }

  LevelModel? _levelModel;
  LevelModel? get levelModel => _levelModel;

 Future<void> getProfileLevelInfo() async{
   Response response = await profileServiceInterface.getProfileLevelInfo();
   if(response.statusCode == 200){
     _levelModel = LevelModel.fromJson(response.body);
   }else{
     ApiChecker.checkApi(response);
   }
   update();
 }

  void removeOldDocument(int index) async {
    oldDocuments?.removeAt(index);
    update();
  }

  void checkCashInHandWarningShow(){
   double payableBalance = (profileInfo?.wallet?.payableBalance ?? 0) - (profileInfo?.wallet?.receivableBalance ?? 0);
   double maxCashInHand = Get.find<SplashController>().config?.cashInHandMaxAmountHold ?? 0;
   double percentageCashInHand = maxCashInHand * 0.8;
   final bool? isServerPaused = profileInfo?.isPaused;
   if(isServerPaused != null){
     // The server pauses and resumes the driver for the cash-in-hand limit: its state decides the hold,
     // the configured limit only drives the early warning.
     isCashInHandHoldAccount = isServerPaused && profileInfo?.pausedReason == _cashInHandLimitPauseReason;
     isCashInHandWarningShow = !isCashInHandHoldAccount && maxCashInHand > 0 && payableBalance >= percentageCashInHand
         && (Get.find<SplashController>().config?.cashInHandSetupStatus ?? false);
   }else if((payableBalance >= percentageCashInHand) && (payableBalance < maxCashInHand) && (Get.find<SplashController>().config?.cashInHandSetupStatus ?? false)){
     isCashInHandHoldAccount = false;
     isCashInHandWarningShow = true;
   }else if((payableBalance >= maxCashInHand) && (Get.find<SplashController>().config?.cashInHandSetupStatus ?? false)){
     isCashInHandHoldAccount = true;
     isCashInHandWarningShow = false;
   }else{
     isCashInHandHoldAccount = false;
     isCashInHandWarningShow = false;
   }
  }

  static const String _cashInHandLimitPauseReason = 'cash_in_hand_limit';

  bool _isRefreshingPauseState = false;

  /// Re-reads the pause / on-hold state and the wallet from the server: a hold can be lifted while the
  /// app runs (the admin collected the cash, the driver paid the dues, a pause expired), and the banner
  /// must follow `is_paused` instead of the profile loaded at start. Unlike [getProfileInfo] it does not
  /// touch location tracking or the socket subscriptions.
  Future<void> refreshPauseState() async {
    if(_isRefreshingPauseState || profileInfo == null) return;
    _isRefreshingPauseState = true;
    try {
      final Response? response = await profileServiceInterface.getProfileInfo();
      final ProfileInfo? fresh = response?.statusCode == 200 ? ProfileModel.fromJson(response!.body).data : null;
      if(fresh == null || profileInfo == null) return;
      profileInfo!
        ..isPaused = fresh.isPaused
        ..pausedReason = fresh.pausedReason
        ..pauseDuration = fresh.pauseDuration
        ..wallet = fresh.wallet;
      checkCashInHandWarningShow();
      update();
    } finally {
      _isRefreshingPauseState = false;
    }
  }

  /// Reloads the business configuration (e.g. the cash-in-hand limit an admin changed while the app
  /// was running) and re-evaluates the cash-in-hand hold and warning with it.
  Future<void> refreshCashInHandState() async {
    await Get.find<SplashController>().getConfigData(reload: false);
    checkCashInHandWarningShow();
    update();
  }

  void removeCashInHandWarnings(){
    isCashInHandHoldAccount = false;
    isCashInHandWarningShow = false;
    update();
  }

  void removeFaveVerificationSuspendWarning(){
   profileInfo?.isPaused = false;
   update();
  }

  void loadAdditionalFields() {
   _additionalFields = Get.find<SplashController>().config?.additionalFieldList ?? [];

   for (var controller in _additionalFieldControllers.values) {
     controller.dispose();
   }
   for (var node in _additionalFieldFocusNodes.values) {
     node.dispose();
   }
   _additionalFieldControllers.clear();
   _additionalFieldFocusNodes.clear();
   _additionalFieldFiles.clear();
   _additionalFieldCheckValues.clear();
   _additionalFieldPhoneCountryCodes.clear();

   for (var field in _additionalFields) {
      if (field.fieldType == AdditionalFieldType.checkbox) {
        if (field.options?.isNotEmpty == true) {
          _additionalFieldCheckValues[field.id] = <String>[];

          profileInfo?.additionalData?.forEach((additionData){
            if(additionData.title == field.title && additionData.type == field.fieldType.name){
              _additionalFieldCheckValues[field.id] = additionData.value ?? [];
            }
          });
        } else {
          _additionalFieldCheckValues[field.id] = false;

          profileInfo?.additionalData?.forEach((additionData){
            if(additionData.title == field.title && additionData.type == field.fieldType.name){
              _additionalFieldCheckValues[field.id] = (additionData.value?.isNotEmpty == true && additionData.value![0] == '1');
            }
          });
        }
       }
      else if (field.fieldType == AdditionalFieldType.radio || field.fieldType == AdditionalFieldType.select) {
        _additionalFieldCheckValues[field.id] = '';

        profileInfo?.additionalData?.forEach((additionData){
          if(additionData.title == field.title && additionData.type == field.fieldType.name){
            _additionalFieldCheckValues[field.id] = additionData.value?[0] ?? '';
          }
        });
     }
      else if (field.fieldType == AdditionalFieldType.file) {
       _additionalFieldFiles[field.id] = [];

       profileInfo?.additionalData?.forEach((additionData){
         if(additionData.title == field.title && additionData.type == field.fieldType.name){
           additionData.value?.forEach((v) {
             _additionalFieldFiles[field.id]?.add(v);
           });
         }
       });
     }
      else {
       _additionalFieldFocusNodes[field.id] = FocusNode();
       _additionalFieldControllers[field.id] = TextEditingController();

       if (field.fieldType == AdditionalFieldType.phone) {
         _additionalFieldPhoneCountryCodes[field.id] = CountryCode.fromCountryCode(Get.find<SplashController>().config!.countryCode!).dialCode ?? '+880';
       }

       profileInfo?.additionalData?.forEach((additionData){
         if(additionData.title == field.title && additionData.type == field.fieldType.name){
           String phoneWithCountry = additionData.value?[0] ?? '';
           if (field.fieldType == AdditionalFieldType.phone && phoneWithCountry.isNotEmpty) {
             String? countryCode = CountryCodeHelper.getCountryCode(phoneWithCountry);
             if (countryCode != null) {
               _additionalFieldPhoneCountryCodes[field.id] = countryCode;
               _additionalFieldControllers[field.id]?.text = phoneWithCountry.substring(countryCode.length);
             } else {
               _additionalFieldControllers[field.id]?.text = phoneWithCountry;
             }
           } else {
             _additionalFieldControllers[field.id]?.text = phoneWithCountry;
           }
         }
       });
     }
   }
  }

  void setAdditionalFieldPhoneCountryCode(String fieldId, String countryCode) {
    _additionalFieldPhoneCountryCodes[fieldId] = countryCode;
    update();
  }

  void setAdditionalFieldFile(String fieldId, List<dynamic> files) {
    _additionalFieldFiles[fieldId] = files;
    update();
  }

  void setAdditionalFieldCheckValue(String fieldId, dynamic value) {
    _additionalFieldCheckValues[fieldId] = value;
    update();
  }

  Future<Map<String, dynamic>> getAdditionalFieldValues() async{
    additionalFiles = [];
    additionalData.clear();
    oldAdditionalImages.clear();
    for (var field in _additionalFields) {
      if (field.fieldType == AdditionalFieldType.checkbox || field.fieldType == AdditionalFieldType.radio || field.fieldType == AdditionalFieldType.select) {
        additionalData[field.title] = _additionalFieldCheckValues[field.id] ?? (field.options?.isNotEmpty == true ? [] : false);
      } else if (field.fieldType == AdditionalFieldType.file) {
        _additionalFieldFiles[field.id]?.forEach((file){
          if(file is XFile){
            additionalFiles.add(MultipartBody('additional_data[${field.title}][]', file));
          }else if(file is String){
            if (oldAdditionalImages[field.title] == null) {
              oldAdditionalImages[field.title] = <String>[];
            }
            oldAdditionalImages[field.title].add(file);
          }

        });
      } else {
        String value = _additionalFieldControllers[field.id]?.text.trim() ?? '';
        if (field.fieldType == AdditionalFieldType.phone && value.isNotEmpty) {
          value = (_additionalFieldPhoneCountryCodes[field.id] ?? '') + value;
        }
        additionalData[field.title] = value;
      }
    }
    return additionalData;
  }

  void disposeAdditionalFields() {
    for (var controller in _additionalFieldControllers.values) {
      controller.dispose();
    }
    for (var node in _additionalFieldFocusNodes.values) {
      node.dispose();
    }
    _additionalFieldControllers = {};
    _additionalFieldFocusNodes = {};
    _additionalFieldFiles = {};
    _additionalFieldCheckValues = {};
    additionalFiles = [];
    oldAdditionalImages = {};
  }

  String? validateAdditionalFields() {
    for (var field in _additionalFields) {
      if (!field.isRequired) continue;

      if (field.fieldType == AdditionalFieldType.checkbox) {
        final value = _additionalFieldCheckValues[field.id];
        if (field.options?.isNotEmpty == true) {
          if (value is! List || value.isEmpty) {
            return field.title;
          }
        } else {
          if (value != true) {
            return field.title;
          }
        }
      } else if (field.fieldType == AdditionalFieldType.radio || field.fieldType == AdditionalFieldType.select) {
        final value = _additionalFieldCheckValues[field.id] as String?;
        if (value == null || value.isEmpty) {
          return field.title;
        }
      } else if (field.fieldType == AdditionalFieldType.file) {
        if (_additionalFieldFiles[field.id] == null || _additionalFieldFiles[field.id]!.isEmpty) {
          return field.title;
        }
      } else {
        final value = _additionalFieldControllers[field.id]?.text.trim() ?? '';
        if (value.isEmpty) {
          return field.title;
        }
      }
    }
    return null;
  }
}