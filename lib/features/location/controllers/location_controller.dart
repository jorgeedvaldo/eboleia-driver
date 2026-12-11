import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_sharing_user_app/features/location/domain/services/location_service_interface.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/features/auth/controllers/auth_controller.dart';
import 'package:ride_sharing_user_app/features/location/domain/models/zone_response.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/confirmation_dialog_widget.dart';



class LocationController extends GetxController implements GetxService {
  final LocationServiceInterface locationServiceInterface;
  LocationController({required this.locationServiceInterface});

  Position _position = Position(longitude: 0, latitude: 0, timestamp: DateTime.now(), accuracy: 1, altitude: 1, heading: 1, speed: 1, speedAccuracy: 1, altitudeAccuracy: 1, headingAccuracy: 1);
  String _address = '';
  bool _isLoading = false;
  GoogleMapController? _mapController;
  bool get isLoading => _isLoading;
  Position get position => _position;
  String get address => _address;
  GoogleMapController get mapController => _mapController!;
  LatLng _initialPosition = const LatLng(23.83721, 90.363715);
  LatLng get initialPosition => _initialPosition;



  Future<Position> getCurrentLocation({bool isAnimate = true, GoogleMapController? mapController, bool callZone = true}) async {
    bool isSuccess = await checkPermission(requireAlways: false);
    if(isSuccess) {
      try {
        var location = await Geolocator.getCurrentPosition(
            locationSettings: LocationSettings(accuracy: LocationAccuracy.high, timeLimit: const Duration(seconds: 5))
        );
        Get.find<RiderMapController>().updateMarkerAndCircle(LatLng(location.latitude, location.longitude));

        _position = location;
        _initialPosition = LatLng(_position.latitude, _position.longitude);

        if(callZone){
          final String storedZoneId = Get.find<AuthController>().getZoneId();
          if(Get.find<AuthController>().isLoggedIn() && storedZoneId.isNotEmpty){
            // Zone already known: store-live-location also returns (and saves) the current zone,
            // so skip the separate get-zone-id round trip.
            zoneID = storedZoneId;
            storeLastLocationApi(
              _position.latitude.toString(), _position.longitude.toString(),
              recordedAt: _position.timestamp.millisecondsSinceEpoch, heading: _position.heading, speed: _position.speed,
            );
          }else{
            getZone(_position.latitude.toString(), _position.longitude.toString(), false);
          }
          _geocodeIfMoved(_initialPosition);
        }

        if (mapController != null) {
          mapController.moveCamera(CameraUpdate.newCameraPosition(CameraPosition(
              bearing: 192.8334901395799,
              target: LatLng(location.latitude, location.longitude),
              tilt: 0,
              zoom: 16
          )));
        }

        if(isAnimate) {
          _mapController?.moveCamera(CameraUpdate.newCameraPosition(CameraPosition(target: _initialPosition, zoom: 16)));
        }
      }catch(e){
        if (kDebugMode) {
          print('');
        }
        _position = (await Geolocator.getLastKnownPosition()) ?? _position;
      }
    }
    return _position;
  }


  String zoneID = '';
  Future<ZoneResponseModel> getZone(String lat, String long, bool markerLoad) async {
    _isLoading = true;
    update();
    ZoneResponseModel responseModel;
    Response response = await locationServiceInterface.getZone(lat, long);
    if(response.statusCode == 200) {
      zoneID = response.body['data']['id'];
      if(Get.find<AuthController>().isLoggedIn()){
        storeLastLocationApi(lat, long);
      }
      responseModel = ZoneResponseModel(true, '',zoneID);
      if (kDebugMode) {
        print('Here is your zoneId==> $zoneID');
      }
      if(zoneID != ''){
        setUserZoneId(zoneID);
        Get.find<AuthController>().updateZoneId(zoneID);
      }
    }else {
      responseModel = ZoneResponseModel(false, response.statusText, '');
    }
    _isLoading = false;
    update();
    return responseModel;
  }

  Future <void> setUserZoneId(String zoneId) async{
    locationServiceInterface.saveUserZoneId(zoneId);
  }


  bool lastLocationLoading = false;
  /// Returns whether the server saved the location.
  Future<bool> storeLastLocationApi(String lat, String lng, {int? recordedAt, double? heading, double? speed}) async {
    lastLocationLoading = true;
    update();
    Response response = await locationServiceInterface.storeLastLocationApi(lat, lng, recordedAt: recordedAt, heading: heading, speed: speed);
    final bool isSaved = response.statusCode == 200;
    if(isSaved) {
      final dynamic data = response.body is Map ? response.body['data'] : null;
      final String zoneId = data is Map ? '${data['zone_id'] ?? ''}' : '';
      if(zoneId.isNotEmpty){
        zoneID = zoneId;
        setUserZoneId(zoneID);
      }

    }
    lastLocationLoading = false;
    update();
    return isSaved;
  }


  static const double _geocodeMinDistanceInMeter = 50;
  LatLng? _lastGeocodedPosition;

  /// The address only changes noticeably after the driver moved; skip the geocode call below 50 m.
  void _geocodeIfMoved(LatLng latLng) {
    final LatLng? last = _lastGeocodedPosition;
    if(last != null && _address.isNotEmpty && Geolocator.distanceBetween(
      last.latitude, last.longitude, latLng.latitude, latLng.longitude,
    ) < _geocodeMinDistanceInMeter) {
      return;
    }
    getAddressFromGeocode(latLng);
  }

  Future<String> getAddressFromGeocode(LatLng latLng) async {
    Response response = await locationServiceInterface.getAddressFromGeocode(latLng);
    if(response.statusCode == 200) {
      try {
        _address = response.body['data']['results'][0]['formatted_address'].toString();
        _lastGeocodedPosition = latLng;
      } catch (_) {
        // No result for this point: keep the previous address.
      }
    }
    return _address;
  }


  /// [requireAlways] = false is for one-shot fixes, where "While Using" is enough.
  Future<bool> checkPermission({bool requireAlways = true}) async {
    if(kIsWeb) {
      return _checkWebPermission();
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if(GetPlatform.isIOS) {
      // Use the request result, not the status read before the prompt.
      permission = await Geolocator.requestPermission();
    }

    if(permission == LocationPermission.always || (!requireAlways && permission == LocationPermission.whileInUse)){
      return true;
    }else{
      Get.dialog(
        ConfirmationDialogWidget(
          description: 'you_have_to_allow'.tr,
          fromOpenLocation: true,
          onYesPressed: () async {
            await Geolocator.openAppSettings();
            Get.back();
          }, icon: Images.logo,
        ),
        barrierDismissible: false,
      );
      return false;
    }
  }

  /// Browsers only grant "while using" (there is no "Allow all the time") and the app
  /// cannot open the phone's settings, so the web asks the browser and accepts "while using".
  Future<bool> _checkWebPermission() async {
    LocationPermission permission = LocationPermission.denied;
    try {
      permission = await Geolocator.checkPermission();
      if(permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
    } catch (e) {
      debugPrint('Browser location permission unavailable: $e');
    }
    if(permission == LocationPermission.always || permission == LocationPermission.whileInUse) {
      return true;
    }
    Get.dialog(
      ConfirmationDialogWidget(
        description: 'allow_location_in_browser'.tr,
        fromOpenLocation: true,
        actionButtonText: 'ok',
        onYesPressed: () => Get.back(),
        icon: Images.logo,
      ),
      barrierDismissible: false,
    );
    return false;
  }

  Future<LatLng?> getCurrentPosition() async {
    bool isSuccess = await checkPermission(requireAlways: false);
    LatLng? latLng;
    if(isSuccess) {
      try {
        Position newLocalData = await Geolocator.getCurrentPosition(locationSettings: LocationSettings(accuracy: LocationAccuracy.high));
        latLng = LatLng(newLocalData.latitude, newLocalData.longitude);
      }catch(e){
        if (kDebugMode) {
          print(e);
        }
      }
    }
    return latLng;
  }


}
