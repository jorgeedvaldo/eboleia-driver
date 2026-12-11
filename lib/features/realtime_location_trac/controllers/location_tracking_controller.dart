import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/realtime_location_trac/domain/model/track_details_model.dart';
import 'package:ride_sharing_user_app/features/realtime_location_trac/domain/service/location_tracking_service_interface.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/login_helper.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;


class LocationTrackingController extends GetxController implements GetxService{
  final LocationTrackingServiceInterface locationTrackingServiceInterface;
  LocationTrackingController({required this.locationTrackingServiceInterface});

  bool isLoading = false;
  RideTrackDetailsModel? rideTrackDetailsModel;
  LatLng? currentPosition;
  Set<Marker> markers = {};
  List<LatLng> _polylineCoordinateList = [];
  late Uint8List car;
  late Uint8List bike;
  late Uint8List destination;

  Set<Polyline> polylines = {};

  @override
  void onInit() async{
    car = await Get.find<RiderMapController>().convertAssetToUnit8List(Images.mapDriverCar, width: 44);
    bike = await Get.find<RiderMapController>().convertAssetToUnit8List(Images.mapDriverBike, width: 44);
    destination = await Get.find<RiderMapController>().convertAssetToUnit8List(Images.mapDestination, width: 48);
    super.onInit();
  }


  String? _polylineHash;
  String? _trackingId;

  /// Returns false when polling should stop: the link is invalid/expired or the trip has ended
  /// (409 trip_not_ongoing with a finished trip_status). A trip that has not started yet, or a
  /// network error, keeps polling.
  Future<bool> getTrackingDetails(String trackingId) async{
    if(_trackingId != trackingId) {
      _trackingId = trackingId;
      _polylineHash = null;
      _polylineCoordinateList = [];
    }
    bool isValid = true;
    Response? response = await locationTrackingServiceInterface.getRideTrackingDetails(trackingId, polylineHash: _polylineHash);
    if(response!.statusCode == 200){
      rideTrackDetailsModel = RideTrackDetailsModel.fromJson(response.body);
      final dynamic data = response.body is Map ? response.body['data'] : null;
      final bool isPolylineUnchanged = data is Map && data['polyline_changed'] == false && _polylineCoordinateList.isNotEmpty;
      if(!isPolylineUnchanged) {
        _polylineCoordinateList = Get.find<RiderMapController>().decodeEncodedPolyline(rideTrackDetailsModel?.data?.encodedPolyline ?? '');
      }
      _polylineHash = data is Map ? data['polyline_hash']?.toString() : null;
      updateDriverMarker(_polylineCoordinateList, rideTrackDetailsModel?.data?.vehicleType);
      _addPolyLine(_polylineCoordinateList);
      if(_polylineCoordinateList.isNotEmpty) {
        currentPosition = _polylineCoordinateList.first;
      }else {
        final double? lat = double.tryParse(rideTrackDetailsModel?.data?.latitude ?? '');
        final double? lng = double.tryParse(rideTrackDetailsModel?.data?.longitude ?? '');
        if(lat != null && lng != null) {
          currentPosition = LatLng(lat, lng);
        }
      }
    }else if(response.statusCode == 0 || response.statusCode == 1) {
      // No connection: try again on the next tick.
      return true;
    }else if(response.statusCode == 409 && !_isTripFinished(response.body)) {
      // trip_not_ongoing before the trip started: keep waiting.
      return true;
    }else{
      isValid = false;
      final bool isCompleted = response.statusCode == 409 && _tripStatus(response.body) == 'completed';
      showCustomSnackBar(isCompleted ? 'your_trip_is_completed'.tr : 'invalid_tracking_link'.tr,
          subMessage: 'the_tracking_link_is_invalid_expired'.tr);
      LoginHelper().checkLoginRoutes(null);
    }

    update();
    return isValid;
  }

  String _tripStatus(dynamic body) {
    final dynamic data = body is Map ? body['data'] : null;
    return data is Map ? '${data['trip_status'] ?? ''}' : '';
  }

  bool _isTripFinished(dynamic body) {
    final dynamic data = body is Map ? body['data'] : null;
    if(data is Map && data['is_finished'] is bool) return data['is_finished'] as bool;
    // Older servers: no trip_status means the link is no longer usable.
    return const ['', 'completed', 'cancelled', 'returned'].contains(_tripStatus(body));
  }

  void updateDriverMarker(List<LatLng> latLngList, String? vehicleCategoryType) async{
    markers = {};

    if(latLngList.isNotEmpty) {
      markers.add(Marker(
        markerId: const MarkerId('driverPosition'),
        position: latLngList.first,
        rotation: _calculateBearing(
          latLngList.first,
          latLngList.length > 1 ?  latLngList[1] : latLngList.last,
        ),
        draggable: false,
        zIndexInt: 2,
        flat: true,
        anchor: const Offset(0.5, 0.5),
        icon: BitmapDescriptor.bytes(vehicleCategoryType == 'car' ? car : bike),
      ));

      markers.add(Marker(
        markerId: const MarkerId('destination'),
        position: latLngList.last,
        draggable: false,
        zIndexInt: 2,
        flat: true,
        anchor: const Offset(0.5, 0.5),
        icon: BitmapDescriptor.bytes(destination),
      ));

      update();
    }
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

  void _addPolyLine(List<LatLng> polylineCoordinates) {
    polylines = {};

    PolylineId id = const PolylineId("poly");
    Polyline polyline = Polyline(
      polylineId: id,
      points: polylineCoordinates,
      width: 5,
      color: Theme.of(Get.context!).primaryColor,
    );

    polylines.add(polyline);

    update();
  }

}

