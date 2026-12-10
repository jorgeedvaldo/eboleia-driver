import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/data/api_checker.dart';
import 'package:ride_sharing_user_app/features/out_of_zone/domain/models/zone_list_model.dart';
import 'package:ride_sharing_user_app/features/out_of_zone/domain/service/out_of_zone_service_interface.dart';
import 'package:ride_sharing_user_app/features/out_of_zone/widgets/out_of_zone_bottoms_sheet_widget.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/helper/map_helper.dart';

class OutOfZoneController extends GetxController implements GetxService {
  final OutOfZoneServiceInterface outOfZoneServiceInterface;
  OutOfZoneController({required this.outOfZoneServiceInterface});

  ZoneListModel? zoneListModel;
  late Position location;
  bool isDriverOutOfZone = false;
  List<List<LatLngPoint>> polygones = [];
  List<LatLngPoint> nearestZone = [];
  List<LatLngPoint> currentZone = [];
  Timer? _timer;
  bool _isShowDialog = true;

  void updateShowDialog(bool action){
    _isShowDialog = action;
  }

  void getZoneList() async {
    Response response = await outOfZoneServiceInterface.getZoneList();
    if (response.statusCode == 200) {
      polygones = [];
      zoneListModel = ZoneListModel.fromJson(response.body);
      for (var v in zoneListModel!.data!) {
        polygones.add(v.zoneCoordinates!.coordinatesPoint!);
      }
      findDriverCurrentZone();
    } else {
      ApiChecker.checkApi(response);
    }
  }

  /// Returns false when no position could be obtained (location disabled / timeout with no cached fix).
  Future<bool> getDriverCurrentPosition() async{
    // Reuse the driver's tracking stream position when it is running instead of waking the GPS again.
    final Position? lastKnownPosition = Get.find<ProfileController>().lastKnownPosition;
    if(lastKnownPosition != null) {
      location = lastKnownPosition;
      return true;
    }
    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(accuracy: LocationAccuracy.high, timeLimit: const Duration(seconds: 10)),
      );
    } catch (_) {
      try {
        position = await Geolocator.getLastKnownPosition();
      } catch (_) {}
    }
    if(position == null) return false;
    location = position;
    return true;
  }

  Future<void> findDriverCurrentZone() async {
    if(!await getDriverCurrentPosition()) return;
    for(int i=0 ; i<polygones.length ; i++){
      if(MapHelper.isPointInPolygon(LatLngPoint(location.latitude, location.longitude), polygones[i])){
        currentZone = polygones[i];
        isDriverOutOfZone = false;
        break;
      }else{
        isDriverOutOfZone = true;
      }
    }
    if(polygones.isNotEmpty){
      outOfZoneOnListener();
    }
  }


 void outOfZoneOnListener(){

    bool isBottomSheetOpen = false;
    if(polygones.isEmpty) return;
    nearestZone = MapHelper.findNearestPolygon(LatLngPoint(location.latitude, location.longitude), polygones);

   _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) async{
     try {
      // Fed only by the main tracking stream: no GPS request of its own (nothing while offline).
      final Position? streamPosition = Get.find<ProfileController>().lastKnownPosition;
      if(streamPosition == null || polygones.isEmpty) return;
      location = streamPosition;
      if(!MapHelper.isPointInPolygon(LatLngPoint(location.latitude, location.longitude), currentZone)){
        nearestZone = MapHelper.findNearestPolygon(LatLngPoint(location.latitude, location.longitude), polygones);
        if(MapHelper.isPointInPolygon(LatLngPoint(location.latitude, location.longitude), nearestZone)){
          currentZone = nearestZone;
          isDriverOutOfZone = false;
          if(Get.isBottomSheetOpen!  && isBottomSheetOpen){
            isBottomSheetOpen = false;
            if(Get.currentRoute != '/OutOfZoneMapView'){
              Get.back();
            }
            Get.back();
          }
        }else{
          isDriverOutOfZone = true;
          if(!Get.isBottomSheetOpen! && (Get.currentRoute != '/OutOfZoneMapView') && _isShowDialog){

            isBottomSheetOpen= true;
            await Get.bottomSheet(const OutOfZoneBottomSheetWidget());
            isBottomSheetOpen = false;
          }
        }
      }else{
        if(Get.isBottomSheetOpen! && isBottomSheetOpen){
          isBottomSheetOpen = false;
         Get.back();
        }
      }
     } catch (_) {}
    });
  }

  /// Restarts the zone watcher (e.g. when the driver goes back online) if the zones are loaded.
  void resumeListener() {
    if(polygones.isNotEmpty && _timer == null) {
      findDriverCurrentZone();
    }
  }

  /// Stops the zone watcher; called when location tracking stops (going offline / logout).
  void stopListener() {
    _timer?.cancel();
    _timer = null;
  }


}