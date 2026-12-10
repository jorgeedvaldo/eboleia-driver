import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:collection';
import 'package:custom_map_markers/custom_map_markers.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_sharing_user_app/helper/trip_data_freshness.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/map/widgets/map_info_window_widget.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';


enum RideState{initial, pending, accepted, outForPickup, ongoing, acceptingRider}
class RiderMapController extends GetxController implements GetxService {

  /// GetBuilder id of MapScreen's GoogleMap; plain update() does not rebuild it.
  static const String mapBuilderId = 'map';




  final bool _showCancelTripButton = false;
  bool get showCancelTripButton => _showCancelTripButton;

  bool _isLoading = false;
  bool get isLoading => _isLoading;
  bool isRefresh = false;

  bool _checkIsRideAccept = false;
  bool get checkIsRideAccept => _checkIsRideAccept;
  bool isTrafficEnable = false;





  /// Replaced, never changed in place, whenever a marker changes; MapScreen hands this exact
  /// Set to GoogleMap without copying it.
  Set<Marker> _markers = const <Marker>{};
  Set<Marker> get markers => _markers;
  final List<MarkerData> _customMarkers = [];
  List<MarkerData> get customMarkers => _customMarkers;
  /// Replaced, never changed in place, whenever the route changes (see [markers]).
  Set<Polyline> polylines = const <Polyline>{};
  List<LatLng> polylineCoordinateList = [];

  GoogleMapController? mapController;

  /// GetBuilder id of the trip pins' info window drawn over the map (see [MapInfoWindowWidget]).
  static const String infoWindowBuilderId = 'info_window';
  /// Title and snippet of each trip pin, by marker id. The native InfoWindow ignores the app's text
  /// styles, so the pins open a Flutter info window instead.
  Map<String, MapInfoWindowData> _infoWindows = const {};
  String? _selectedInfoWindowId;
  MapInfoWindowData? get selectedInfoWindow => _infoWindows[_selectedInfoWindowId];
  /// Where the selected pin is on screen, in logical pixels; null while it is not known.
  final ValueNotifier<Offset?> infoWindowOffset = ValueNotifier<Offset?>(null);
  int _infoWindowOffsetRequest = 0;

  void showInfoWindow(String markerId) {
    _selectedInfoWindowId = markerId;
    infoWindowOffset.value = null;
    refreshInfoWindowPosition();
    update([infoWindowBuilderId]);
  }

  void hideInfoWindow() {
    if(_selectedInfoWindowId == null) return;
    _selectedInfoWindowId = null;
    infoWindowOffset.value = null;
    update([infoWindowBuilderId]);
  }

  /// Called on every camera move so the info window follows its pin.
  Future<void> refreshInfoWindowPosition() async {
    final MapInfoWindowData? info = selectedInfoWindow;
    final GoogleMapController? controller = mapController;
    if(info == null || controller == null) return;
    final int request = ++_infoWindowOffsetRequest;
    try {
      final ScreenCoordinate point = await controller.getScreenCoordinate(info.position);
      // A newer move already asked for the position.
      if(request != _infoWindowOffsetRequest || selectedInfoWindow == null) return;
      // Android reports physical pixels, iOS logical ones.
      final double ratio = defaultTargetPlatform == TargetPlatform.android ? Get.pixelRatio : 1;
      infoWindowOffset.value = Offset(point.x / ratio, point.y / ratio);
    } catch (_) {
      // The map was disposed meanwhile.
    }
  }

  Marker _tripPin(Map<String, MapInfoWindowData> infoWindows, {required String id, required LatLng position,
    required BitmapDescriptor icon, required String title, required String snippet}) {
    infoWindows[id] = MapInfoWindowData(position: position, title: title, snippet: snippet);
    return Marker(
      markerId: MarkerId(id),
      position: position,
      anchor: const Offset(0.5, 0.6),
      icon: icon,
      onTap: () => showInfoWindow(id),
    );
  }



  bool profileOnline = true;
  void toggleProfileStatus(){
    profileOnline = ! profileOnline;
    update();
  }



  bool clickedAssistant = false;
  void toggleAssistant(){
    clickedAssistant = !clickedAssistant;
    update();
  }


  double panelHeightOpen = 0;


  RideState currentRideState = RideState.initial;
  void setRideCurrentState(RideState newState, {bool notify = true}){
    TripDataFreshness.invalidate();
    clearDrawnRouteHash();
    // A new trip or leg (accept, out for pickup, start): show its route once it is drawn.
    if(newState != currentRideState && _tripRouteStates.contains(newState)){
      fitCameraOnNextRoute();
    }
    currentRideState = newState;
    if(currentRideState == RideState.initial){
      initializeData();
    }

    if(notify){
      update();
      update([mapBuilderId]);
    }

  }


  Future<Uint8List> getBytesFromAsset(String path, int width) async {
    ByteData data = await rootBundle.load(path);
    ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List(), targetWidth: width);
    ui.FrameInfo fi = await codec.getNextFrame();
    return (await fi.image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  }


  final double _distance = 0;
  double get distance => _distance;
  late Position _position;
  Position get position => _position;
  LatLng _initialPosition = const LatLng(23.83721, 90.363715);
  LatLng get initialPosition => _initialPosition;


  final LatLng _customerPosition = const LatLng(12,12);
  late LatLng _destinationPosition = const LatLng(23.83721, 90.363715);
  LatLng get customerInitialPosition => _customerPosition;
  LatLng get destinationPosition => _destinationPosition;


  @override
  void onInit() {
    initializeData();
    _markerIconsReady = _loadMarkerIcons();
    super.onInit();
  }

  /// Driver marker icons, decoded once instead of on every GPS fix.
  late final BitmapDescriptor _locationMarkerIcon;
  late final BitmapDescriptor _carMarkerIcon;
  late final BitmapDescriptor _bikeMarkerIcon;
  late final Future<void> _markerIconsReady;
  bool _markerIconsLoaded = false;

  Future<void> _loadMarkerIcons() async {
    _locationMarkerIcon = BitmapDescriptor.bytes(await convertAssetToUnit8List(Images.mapCurrentLocation, width: 64));
    _carMarkerIcon = BitmapDescriptor.bytes(await convertAssetToUnit8List(Images.mapDriverCar, width: 44));
    _bikeMarkerIcon = BitmapDescriptor.bytes(await convertAssetToUnit8List(Images.mapDriverBike, width: 44));
    _markerIconsLoaded = true;
  }


  void initializeData() {
    clearDrawnRouteHash();
    Get.find<RideController>().polyline = '';
    _resetDriverHeading();
    _markers = const <Marker>{};
    _infoWindows = const {};
    hideInfoWindow();
    polylines = const <Polyline>{};
    _driverRoutePoints = [];
    _routeProgressIndex = 0;
    _isOffRoute = false;
    _isLoading = false;
  }


  void acceptedRideRequest(){
    _checkIsRideAccept = !_checkIsRideAccept;
  }

  void setMapController(GoogleMapController mapController) {
    this.mapController = mapController;
  }

  /// Called by MapScreen.dispose: drops the shared reference only if it is that screen's (now disposed) controller.
  void clearMapController(GoogleMapController? disposedController) {
    if(disposedController != null && identical(mapController, disposedController)) {
      mapController = null;
    }
  }

  /// polyline_hash of the server route drawn by the last full route draw, with its trip. Sent to
  /// get-routes as known_polyline_hash so an unchanged line is not resent. Any other full draw,
  /// a reset, a ride state change or the map opening/closing clears it.
  String? _drawnRouteHash;
  String? _drawnRouteTripId;

  /// The hash to send for [tripId], or null when the drawn line is not that route.
  String? drawnRouteHash(String tripId) => _drawnRouteTripId == tripId ? _drawnRouteHash : null;

  void clearDrawnRouteHash() {
    _drawnRouteHash = null;
    _drawnRouteTripId = null;
  }


  double sheetHeight = 0;
  void setSheetHeight(double height, bool notify){
    sheetHeight = height;
    if(notify){
      update();
      update([mapBuilderId]);
    }

  }

  void getPickupToDestinationPolyline({bool updateLiveLocation = false}) async {
    clearDrawnRouteHash();
    List<LatLng> polylineCoordinates = [];
    if(Get.find<RideController>().polyline != ''){
      List<PointLatLng> result = PolylinePoints.decodePolyline(Get.find<RideController>().polyline);
      if (kDebugMode) {
        if (result.isNotEmpty) {
          print('here is latlng initial==> ${result.length},${result[0].latitude}-/${result[result.length-1].latitude},/${result[result.length-1].longitude}');
        }
      }
      if (result.isNotEmpty) {
        for (var point in result) {
          polylineCoordinates.add(LatLng(point.latitude, point.longitude));
        }


        _initialPosition = LatLng(result[0].latitude, result[0].longitude);
        _destinationPosition = LatLng(result[result.length-1].latitude, result[result.length-1].longitude);
      }
      _addPolyLine(polylineCoordinates);

      polylineCoordinateList = polylineCoordinates;
      updateMarkerAndCircle(Get.find<LocationController>().initialPosition);

      setFromToMarker(_initialPosition, _destinationPosition, updateLiveLocation: updateLiveLocation, routePoints: polylineCoordinates);
    }
    update([mapBuilderId]);

  }

  bool isBound = true;

  List<LatLng> _driverRoutePoints = [];
  int _routeProgressIndex = 0;

  /// The driver's own phone position. After a fresh route from the server the car is drawn here,
  /// not at the route's first point (the driver's last saved location), so it does not jump back.
  LatLng? _driverGpsPosition;

  void setDriverGpsPosition(Position position) {
    _driverGpsPosition = LatLng(position.latitude, position.longitude);
  }

  /// [routeTripId]/[routeHash]: the trip and polyline_hash of a get-routes line, kept for the next
  /// get-routes call; a full draw without them (e.g. the accept route) forgets the previous hash.
  void getDriverToPickupOrDestinationPolyline(String? lines, {bool mapBound = false, bool isTrimmedRoute = false, String? routeTripId, String? routeHash}) async {

    if(lines != null && lines.isNotEmpty){
      List<LatLng> polylineCoordinates = [];
      List<PointLatLng> result = PolylinePoints.decodePolyline(lines);
      // Nothing to draw: keep the route that is already on the map.
      if(result.isEmpty) {
        return;
      }
      if (kDebugMode) {
        if (result.isNotEmpty) {
          print('here is latlng ==> ${result.length},${result[0].latitude}-/${result[result.length-1].latitude},/${result[result.length-1].longitude}');
        }
      }
      for (var point in result) {
        polylineCoordinates.add(LatLng(point.latitude, point.longitude));
      }
      if(!isTrimmedRoute) {
        final bool hasHash = routeTripId != null && routeHash != null && routeHash.isNotEmpty;
        _drawnRouteTripId = hasHash ? routeTripId : null;
        _drawnRouteHash = hasHash ? routeHash : null;
      }
      _applyRoute(polylineCoordinates, mapBound: mapBound, isTrimmedRoute: isTrimmedRoute);
    }else {
      update();
    }

  }

  static const List<RideState> _tripRouteStates = [RideState.accepted, RideState.outForPickup, RideState.ongoing];

  /// Set when the trip on the map moves on (a new trip or leg, a shared passenger dropped): the next
  /// route drawn fits the camera to the car and that route, whichever call draws it. A request not met
  /// within [_cameraFitRequestTtl] is dropped, so the camera never jumps long after the event.
  DateTime? _cameraFitRequestedAt;
  static const Duration _cameraFitRequestTtl = Duration(seconds: 30);

  bool get _isCameraFitRequested => _cameraFitRequestedAt != null
      && DateTime.now().difference(_cameraFitRequestedAt!) <= _cameraFitRequestTtl;

  void fitCameraOnNextRoute() {
    _cameraFitRequestedAt = DateTime.now();
  }

  /// Draws [polylineCoordinates] as the driver's route and rebuilds the map once.
  void _applyRoute(List<LatLng> polylineCoordinates, {bool mapBound = false, bool isTrimmedRoute = false}) {
    if (polylineCoordinates.isNotEmpty) {
      _initialPosition = polylineCoordinates.first;
      _destinationPosition = polylineCoordinates.last;
      if(!isTrimmedRoute) {
        _driverRoutePoints = polylineCoordinates;
        _routeProgressIndex = 0;
        // New route (e.g. pickup -> destination): drop the previous leg's heading.
        _driverBearing = null;
      }
    }
    _addPolyLine(polylineCoordinates);

    polylineCoordinateList = polylineCoordinates;
    if(polylineCoordinates.isNotEmpty) {
      final LatLng carPosition = !isTrimmedRoute && _driverGpsPosition != null ? _driverGpsPosition! : polylineCoordinates.first;
      if(_markerIconsLoaded) {
        _setDriverMarker(carPosition);
      }else {
        updateMarkerAndCircle(carPosition);
      }
    }

    final bool wasInside = _isInside;
    isInsideCircle(_initialPosition.latitude, _initialPosition.longitude, _destinationPosition.latitude, _destinationPosition.longitude, Get.find<SplashController>().config?.completionRadius ?? 0);
    if(mapBound || (!isTrimmedRoute && _isCameraFitRequested)){
      // The car and the route still to drive.
      if(mapController != null) {
        _cameraFitRequestedAt = null;
      }
      boundMapScreen(_initialPosition,_destinationPosition, routePoints: [
        ...polylineCoordinates,
        if(_driverGpsPosition != null) _driverGpsPosition!,
      ]);
    }

    update([mapBuilderId]);
    if(wasInside != _isInside) {
      update();
    }
  }


  /// Whether the last GPS fix was off the drawn route; cleared once a fix is back on a route.
  bool _isOffRoute = false;

  /// Hides the part of the route already driven. Returns true when this fix has just taken the
  /// driver off the route, so the caller can upload it now and get a re-route sooner.
  bool updateRouteWithDriverPosition(LatLng driverPosition) {
    if(_driverRoutePoints.length < 2) {
      return false;
    }

    int closestSegment = _routeProgressIndex;
    double minDistance = double.infinity;
    for(int i = _routeProgressIndex; i < _driverRoutePoints.length - 1; i++) {
      double distance = _squaredDistanceToSegment(driverPosition, _driverRoutePoints[i], _driverRoutePoints[i + 1]);
      if(distance < minDistance) {
        minDistance = distance;
        closestSegment = i;
      }
    }

    // Off-route: keep the current polyline (the next route refresh replaces it) instead of joining the driver to the route.
    if(math.sqrt(minDistance) * _metersPerDegree > AppConstants.routeDeviationThresholdInMeter) {
      updateMarkerAndCircle(driverPosition);
      final bool hasJustLeftRoute = !_isOffRoute;
      _isOffRoute = true;
      return hasJustLeftRoute;
    }
    _isOffRoute = false;
    _routeProgressIndex = closestSegment;

    List<LatLng> remainingRoute = [driverPosition, ..._driverRoutePoints.sublist(closestSegment + 1)];
    _applyRoute(remainingRoute, isTrimmedRoute: true);
    return false;
  }


  /// Meters per degree of latitude; the squared distances below are in latitude degrees (longitude is scaled by cos(lat)).
  static const double _metersPerDegree = 111320;

  double _squaredDistanceToSegment(LatLng point, LatLng start, LatLng end) {
    double lngScale = math.cos(_toRadians(point.latitude));
    double px = point.longitude * lngScale, py = point.latitude;
    double ax = start.longitude * lngScale, ay = start.latitude;
    double bx = end.longitude * lngScale, by = end.latitude;

    double dx = bx - ax, dy = by - ay;
    double lengthSquared = dx * dx + dy * dy;
    double t = lengthSquared == 0 ? 0 : (((px - ax) * dx + (py - ay) * dy) / lengthSquared).clamp(0.0, 1.0);

    double cx = ax + t * dx, cy = ay + t * dy;
    return (px - cx) * (px - cx) + (py - cy) * (py - cy);
  }

  void _addPolyLine(List<LatLng> polylineCoordinates) {
    Polyline polyline = Polyline(
      polylineId: const PolylineId('poly'),
      points: polylineCoordinates,
      width: 5,
      color: Theme.of(Get.context!).primaryColor,
    );
    polylines = UnmodifiableSetView(<Polyline>{polyline});
  }

  List<LatLng> decodeEncodedPolyline(String encoded) {
    List<LatLng> poly = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;
      LatLng p = LatLng((lat / 1E5).toDouble(), (lng / 1E5).toDouble());
      poly.add(p);
    }
    return poly;
  }


  /// Trip pin icons, decoded on first use instead of on every redraw of the pins.
  BitmapDescriptor? _pickupPinIcon;
  BitmapDescriptor? _destinationPinIcon;
  BitmapDescriptor? _stopPinIcon;

  void setFromToMarker(LatLng from, LatLng to, {bool updateLiveLocation = false, List<LatLng>? routePoints, bool fitCamera = true}) async{
    // The pins go into a new Set that replaces [markers] at the end.
    final Set<Marker> pins = HashSet<Marker>();
    final Map<String, MapInfoWindowData> infoWindows = {};
    List<LatLng> intermediateCoordinates = [];
    int markerId = 0;
    final BitmapDescriptor fromMarker = _pickupPinIcon ??= BitmapDescriptor.bytes(await convertAssetToUnit8List(Images.mapPickup, width: 48));
    final BitmapDescriptor toMarker = _destinationPinIcon ??= BitmapDescriptor.bytes(await convertAssetToUnit8List(Images.mapDestination, width: 48));
    final BitmapDescriptor intermediateIcon = _stopPinIcon ??= BitmapDescriptor.bytes(await convertAssetToUnit8List(Images.mapStop, width: 40));

    final tripDetail = Get.find<RideController>().tripDetail;
    final bool isShared = tripDetail?.type == AppConstants.sharedRequest && (tripDetail?.bookings?.isNotEmpty ?? false);
    // Pins of shared passengers already dropped or cancelled stay on the map but are left out of the camera fit.
    final List<LatLng> finishedPinPositions = [];
    bool hasFinishedBooking = false;
    if(isShared){
      for(int i = 0; i < tripDetail!.bookings!.length; i++){
        final booking = tripDetail.bookings![i];
        final bool isFinished = booking.currentStatus == AppConstants.completed || booking.currentStatus == AppConstants.cancelled;
        hasFinishedBooking = hasFinishedBooking || isFinished;
        final pickup = booking.pickupCoordinates?.coordinates;
        final destination = booking.destinationCoordinates?.coordinates;
        final LatLng? pickupPosition = _actualPickupPosition(booking)
            ?? (pickup != null && pickup.length >= 2 ? LatLng(pickup[1], pickup[0]) : null);

        if(pickupPosition != null){
          if(isFinished) finishedPinPositions.add(pickupPosition);
          pins.add(_tripPin(infoWindows,
            id: 'from_$i',
            position: pickupPosition,
            icon: fromMarker,
            title: '${'passenger'.tr} ${String.fromCharCode(65 + i)}',
            snippet: 'pick_up_location'.tr,
          ));
        }
        if(destination != null && destination.length >= 2){
          if(isFinished) finishedPinPositions.add(LatLng(destination[1], destination[0]));
          pins.add(_tripPin(infoWindows,
            id: 'to_$i',
            position: LatLng(destination[1], destination[0]),
            icon: toMarker,
            title: '${'passenger'.tr} ${String.fromCharCode(65 + i)}',
            snippet: 'drop_off_point'.tr,
          ));
        }
      }
    }else{
      pins.add(_tripPin(infoWindows,
        id: 'from',
        position: _actualPickupPosition(tripDetail?.bookings?.firstOrNull) ?? from,
        icon: fromMarker,
        title: tripDetail?.bookings?.firstOrNull?.pickupAddress ?? '',
        snippet: 'pick_up_location'.tr,
      ));

      pins.add(_tripPin(infoWindows,
        id: 'to',
        position: to,
        icon: toMarker,
        title: tripDetail?.bookings?.firstOrNull?.destinationAddress ?? '',
        snippet: 'destination'.tr,
      ));
    }

    final String? intermediateJson = Get.find<RideController>().tripDetail?.bookings?.firstOrNull?.intermediateCoordinates;
    if(!isShared && intermediateJson != null && intermediateJson.isNotEmpty){
      try {
        final dynamic parsedList = jsonDecode(intermediateJson);
        if(parsedList is List) {
          for(final dynamic item in parsedList) {
            final double? lat = item is List && item.length > 1 ? double.tryParse('${item[0]}') : null;
            final double? lng = item is List && item.length > 1 ? double.tryParse('${item[1]}') : null;
            if(lat != null && lng != null) intermediateCoordinates.add(LatLng(lat, lng));
          }
        }
      } catch (_) {
        // Malformed stops from the server: draw the trip without them.
      }
    }

    for (var coordinates in intermediateCoordinates) {
      pins.add(Marker(
        markerId: MarkerId((markerId++).toString()),
        position: coordinates,
        anchor: const Offset(0.4, 0.8),
        icon:  intermediateIcon,
      ));
    }


    if(fitCamera) {
      _fitCameraToPoints([
        // The ends of a shared trip's whole line can be a finished passenger's stops.
        if(!hasFinishedBooking) ...[from, to],
        ...?routePoints,
        ...pins.map((marker) => marker.position).where((position) => !finishedPinPositions.contains(position)),
        if(hasFinishedBooking && _driverGpsPosition != null) _driverGpsPosition!,
      ]);
    }

    // Redrawing the pins keeps the driver's car (its latest position), so it does not vanish until the next GPS fix.
    final Marker? driverMarker = _markers.where((marker) => marker.markerId.value == "home").firstOrNull;
    if(driverMarker != null && !pins.any((marker) => marker.markerId.value == "home")) {
      pins.add(driverMarker);
    }
    _markers = UnmodifiableSetView(pins);
    _infoWindows = infoWindows;
    // An open info window stays on its pin (which may have moved) or closes with it.
    if(selectedInfoWindow == null) {
      hideInfoWindow();
    }else{
      refreshInfoWindowPosition();
      update([infoWindowBuilderId]);
    }

    update([mapBuilderId]);
  }

  /// Once the passenger is picked up, the pickup pin shows where the ride actually started
  /// (start_coordinates, GeoJSON [lng, lat]) instead of the requested pickup. Null before that.
  LatLng? _actualPickupPosition(Bookings? booking) {
    final String? status = booking?.currentStatus;
    if(status != AppConstants.ongoing && status != AppConstants.completed) return null;
    final List<double>? coordinates = booking?.startCoordinates?.coordinates;
    if(coordinates == null || coordinates.length < 2) return null;
    return LatLng(coordinates[1], coordinates[0]);
  }

  void updateMarkerAndCircle(LatLng? latLong) async {
    await _markerIconsReady;
    _setDriverMarker(latLong);
    update([mapBuilderId]);
  }

  /// Last drawn driver fix and heading; the heading comes from consecutive fixes, not the route.
  LatLng? _lastDriverPosition;
  double? _driverBearing;
  Timer? _driverMarkerTween;
  /// 5 steps of 100 ms: the same 500 ms glide with half the map rebuilds per move.
  static const int _driverTweenSteps = 5;
  static const Duration _driverTweenStepDuration = Duration(milliseconds: 100);

  /// Places the driver ("home") marker without rebuilding; needs the cached marker icons.
  /// Moves of a few meters up to 1 km are tweened over 500 ms, rebuilding only [mapBuilderId].
  void _setDriverMarker(LatLng? latLong) {
    final BitmapDescriptor car;
    if(currentRideState.name == "initial"){
      car = _locationMarkerIcon;
    }else{
      car = Get.find<ProfileController>().profileInfo?.vehicle?.category?.type == 'car'? _carMarkerIcon : _bikeMarkerIcon;
    }

    final LatLng target = latLong ?? (polylineCoordinateList.isNotEmpty ? polylineCoordinateList.first : const LatLng(0.0, 0.0));
    final LatLng? from = _lastDriverPosition;
    final double moved = from == null ? 0 : Geolocator.distanceBetween(from.latitude, from.longitude, target.latitude, target.longitude);
    final bool isLocationPin = car == _locationMarkerIcon;

    // The location pin is never rotated, so GPS jitter there must not seed the heading.
    if(!isLocationPin) {
      if(from != null && moved > 3) {
        _driverBearing = _calculateBearing(from, target);
      }else {
        _driverBearing ??= _routeBearing();
      }
    }
    final double rotation = isLocationPin ? 0 : (_driverBearing ?? 0);

    _driverMarkerTween?.cancel();
    _lastDriverPosition = target;

    if(from == null || moved <= 3 || moved > 1000) {
      _placeDriverMarker(target, rotation, car);
      return;
    }

    _placeDriverMarker(from, rotation, car);
    int step = 0;
    _driverMarkerTween = Timer.periodic(_driverTweenStepDuration, (timer) {
      // Markers were reset (e.g. setFromToMarker/initializeData): don't re-add the driver marker.
      if(!markers.any((marker) => marker.markerId.value == "home")) {
        timer.cancel();
        return;
      }
      step++;
      final double t = step / _driverTweenSteps;
      _placeDriverMarker(LatLng(
        from.latitude + (target.latitude - from.latitude) * t,
        from.longitude + (target.longitude - from.longitude) * t,
      ), rotation, car);
      if(step >= _driverTweenSteps) {
        timer.cancel();
      }
      update([mapBuilderId]);
    });
  }

  /// Heading along the start of the current route, skipping near-duplicate leading points
  /// (a bearing between identical points is 0°, i.e. north).
  double? _routeBearing() {
    if(polylineCoordinateList.length < 2) {
      return null;
    }
    final LatLng start = polylineCoordinateList.first;
    for(int i = 1; i < polylineCoordinateList.length; i++) {
      final LatLng next = polylineCoordinateList[i];
      if(Geolocator.distanceBetween(start.latitude, start.longitude, next.latitude, next.longitude) > 1) {
        return _calculateBearing(start, next);
      }
    }
    return null;
  }

  void _resetDriverHeading() {
    _driverMarkerTween?.cancel();
    _lastDriverPosition = null;
    _driverBearing = null;
  }

  void _placeDriverMarker(LatLng position, double rotation, BitmapDescriptor icon) {
    _markers = UnmodifiableSetView(<Marker>{
      ..._markers.where((marker) => marker.markerId.value != "home"),
      Marker(
        markerId: const MarkerId("home"),
        position: position,
        rotation: rotation,
        draggable: false,
        zIndexInt: 2,
        flat: true,
        anchor: const Offset(0.5, 0.5),
        icon: icon,
      ),
    });
  }

  double _calculateBearing(LatLng startPoint, LatLng endPoint) {
    final double startLat = _toRadians(startPoint.latitude);
    final double startLng = _toRadians(startPoint.longitude);
    final double endLat = _toRadians(endPoint.latitude);
    final double endLng = _toRadians(endPoint.longitude);

    final double deltaLng = endLng - startLng;

    final double y = math.sin(deltaLng) * math.cos(endLat);
    final double x = math.cos(startLat) * math.sin(endLat) -
        math.sin(startLat) * math.cos(endLat) * math.cos(deltaLng);

    final double bearing = math.atan2(y, x);

    return (_toDegrees(bearing) + 360) % 360;
  }

  double _toRadians(double degrees) => degrees * (math.pi / 180.0);

  double _toDegrees(double radians) => radians * (180.0 / math.pi);


  Future<Uint8List> convertAssetToUnit8List(String imagePath, {int width = 50}) async {
    ByteData data = await rootBundle.load(imagePath);
    ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List(), targetWidth: width);
    ui.FrameInfo fi = await codec.getNextFrame();
    return (await fi.image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  }

  /// Fits the camera to the min/max lat/lng of [points] with a single animated move.
  Future<void> _fitCameraToPoints(List<LatLng> points) async {
    final GoogleMapController? controller = mapController;
    if(controller == null || points.isEmpty) return;

    double minLat = points.first.latitude, maxLat = points.first.latitude;
    double minLng = points.first.longitude, maxLng = points.first.longitude;
    for (final point in points) {
      minLat = math.min(minLat, point.latitude);
      maxLat = math.max(maxLat, point.latitude);
      minLng = math.min(minLng, point.longitude);
      maxLng = math.max(maxLng, point.longitude);
    }

    try {
      if(minLat == maxLat && minLng == maxLng) {
        await controller.animateCamera(CameraUpdate.newLatLngZoom(LatLng(minLat, minLng), 16));
      }else {
        await controller.animateCamera(CameraUpdate.newLatLngBounds(
          LatLngBounds(southwest: LatLng(minLat, minLng), northeast: LatLng(maxLat, maxLng)), 60,
        ));
      }
    }catch(e) {
      // The map may not be laid out yet (newLatLngBounds throws) or may already be disposed.
    }
  }


  void boundMapScreen(LatLng startingPoint , LatLng endingPoint, {List<LatLng>? routePoints}){
    _fitCameraToPoints([startingPoint, endingPoint, ...?routePoints]);
  }

  bool _isInside = false;
  bool get isInside => _isInside;

  void isInsideCircle(double lat, double lng, double latCenter, double lngCenter, double radius) {
    // Calculate the distance between two points using Haversine formula
    double distance = distanceBetween(lat, lng, latCenter, lngCenter);
    // Check if the distance is less than or equal to the radius
    _isInside = (distance <= radius) ? true : false;
  }

  double distanceBetween(double startLatitude, double startLongitude, double endLatitude, double endLongitude) {
    double distance = Geolocator.distanceBetween(startLatitude, startLongitude, endLatitude, endLongitude);
    return distance; // Distance in meters
  }

  void setMarkersInitialPosition({bool fitCamera = true}){
    if(Get.find<RideController>().polyline != ''){
      List<PointLatLng> result = PolylinePoints.decodePolyline(Get.find<RideController>().polyline);
      if(result.isEmpty) return;

        _initialPosition = LatLng(result[0].latitude, result[0].longitude);
        _destinationPosition = LatLng(result[result.length-1].latitude, result[result.length-1].longitude);

      setFromToMarker(_initialPosition, _destinationPosition, updateLiveLocation: false, fitCamera: fitCamera);
    }
  }

  void toggleTrafficView(){
    isTrafficEnable = !isTrafficEnable;
    update();
    update([mapBuilderId]);
  }


  void checkDriverReachedDestination(String lines) async {
    if(lines != ''){
      List<PointLatLng> result = PolylinePoints.decodePolyline(lines);
      if (result.isNotEmpty) {
        isInsideCircle(result[0].latitude, result[0].longitude, result[result.length-1].latitude, result[result.length-1].longitude, Get.find<SplashController>().config?.completionRadius ?? 0);
        update();
      }
    }
  }

}