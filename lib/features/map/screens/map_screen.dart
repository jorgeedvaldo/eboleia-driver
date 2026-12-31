import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/trip_data_freshness.dart';
import 'package:ride_sharing_user_app/features/trip/controllers/trip_controller.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:ride_sharing_user_app/common_widgets/expandable_bottom_sheet.dart';
import 'package:ride_sharing_user_app/features/map/widgets/verify_and_driver_near_by_toster_widget.dart';
import 'package:ride_sharing_user_app/features/profile/screens/profile_screen.dart';
import 'package:ride_sharing_user_app/features/safety_setup/controllers/safety_alert_controller.dart';
import 'package:ride_sharing_user_app/features/safety_setup/widgets/safety_alert_bottomsheet_widget.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/theme/theme_controller.dart';
import 'package:ride_sharing_user_app/helper/home_screen_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/location/controllers/location_controller.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/map/widgets/custom_icon_card_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/driver_header_info_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/expendale_bottom_sheet_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/map_info_window_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';

import '../widgets/share_location_bottom_sheet.dart';


class MapScreen extends StatefulWidget {
  final String fromScreen;
  const MapScreen({super.key,  this.fromScreen = 'home'});

  /// Whether a MapScreen is mounted anywhere in the navigation stack (see HomeScreenHelper.openMapScreen).
  static bool get isInStack => _MapScreenState._mountedCount > 0;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static int _mountedCount = 0;
  GoogleMapController? _mapController;
  GlobalKey<ExpandableBottomSheetState> key = GlobalKey<ExpandableBottomSheetState>();
  /// GPS fixes while the map is open, so the driver's pin follows them without the
  /// "my location" button (the web has no foreground service to move it).
  StreamSubscription<Position>? _positionSubscription;
  bool _centeredOnDriver = false;
  LatLng? _lastDriverFix;

  @override
  void initState() {
    super.initState();
    _mountedCount++;
    // Trip screen: Home reloads its trip lists the next time it is shown.
    TripDataFreshness.invalidate();
    // The map (re)opens: the next get-routes call fetches the full line.
    Get.find<RiderMapController>().clearDrawnRouteHash();
    Get.find<TripController>().loadCancellationReasonsIfNeeded();
    _findingCurrentRoute();
    _followDriverPosition();
  }

  /// Only when location is already allowed: opening the map never shows a permission prompt.
  Future<void> _followDriverPosition() async {
    try {
      final LocationPermission permission = await Geolocator.checkPermission();
      if(!mounted || (permission != LocationPermission.always && permission != LocationPermission.whileInUse)) return;
      _positionSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5),
      ).listen(_onDriverPosition, onError: (Object e) => debugPrint('Map position stream: $e'));
    } catch (e) {
      debugPrint('Map position stream unavailable: $e');
    }
  }

  Future<void> _onDriverPosition(Position position) async {
    final RiderMapController riderMapController = Get.find<RiderMapController>();
    // During a trip the pin follows the route returned after each location upload.
    if(riderMapController.currentRideState != RideState.initial) return;
    final LatLng latLng = LatLng(position.latitude, position.longitude);
    _lastDriverFix = latLng;
    riderMapController.updateMarkerAndCircle(latLng);

    final GoogleMapController? controller = _mapController;
    if(controller == null) return;
    try {
      if(!_centeredOnDriver) {
        // First fix: the camera starts on a default position until then.
        _centeredOnDriver = true;
        await controller.moveCamera(CameraUpdate.newLatLngZoom(latLng, 16));
      }else {
        // Keep the driver well inside the view (not behind the side buttons), without
        // pulling the map back on every fix while it is being explored.
        final LatLngBounds visible = await controller.getVisibleRegion();
        final double latMargin = (visible.northeast.latitude - visible.southwest.latitude) * 0.25;
        final double lngMargin = (visible.northeast.longitude - visible.southwest.longitude) * 0.25;
        final LatLngBounds inner = LatLngBounds(
          southwest: LatLng(visible.southwest.latitude + latMargin, visible.southwest.longitude + lngMargin),
          northeast: LatLng(visible.northeast.latitude - latMargin, visible.northeast.longitude - lngMargin),
        );
        if(!inner.contains(latLng)) {
          await controller.animateCamera(CameraUpdate.newLatLng(latLng));
        }
      }
    } catch (_) {
      // The map was disposed between two fixes.
    }
  }

  void _findingCurrentRoute(){
    Get.find<RideController>().updateRoute(false, notify: false);
    Get.find<RiderMapController>().setSheetHeight(Get.find<RiderMapController>().currentRideState == RideState.initial ? 300 : 270, false);
    Get.find<RideController>().getPendingRideRequestList(1);
    Get.find<RiderMapController>().setMarkersInitialPosition();
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _mountedCount--;
    TripDataFreshness.invalidate();
    Get.find<RiderMapController>().clearDrawnRouteHash();
    // App resume re-sync lives in RideController (app-level observer).
    Get.find<RiderMapController>().clearMapController(_mapController);
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: PopScope(
        canPop: Navigator.canPop(context),
        onPopInvokedWithResult: (res, val){
          if(res){
            Get.find<RideController>().getOngoingParcelList();
            Get.find<RideController>().ongoingTripList();
            Get.find<RideController>().updateRoute(true,notify: true);

          }else{
            Get.offAll(()=> const DashboardScreen());
          }

        },
        child: Scaffold(resizeToAvoidBottomInset: false,
          // The map layer is a cached widget instance, so these sheet-level builders never rebuild the GoogleMap;
          // the map refreshes only via its own GetBuilder(id: RiderMapController.mapBuilderId).
          body: GetBuilder<RiderMapController>(builder: (riderMapController) {
            return GetBuilder<RideController>(builder: (rideController) {
              return ExpandableBottomSheet(key: key,persistentContentHeight: riderMapController.sheetHeight,
                background: _mapLayer,
                overlayBuilder: _homeHandleOverlay,
                persistentHeader: ((rideController.pendingRideRequestModel?.totalSize ?? 0) > 0) ?SizedBox(height: 50, child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Center(child: GetBuilder<RideController>(builder: (rideController) {
                    return InkWell(onTap: () => HomeScreenHelper.openRideRequestScreen(),
                      child: Container(
                        decoration: BoxDecoration(color: Theme.of(context).primaryColor,
                          borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraLarge),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Dimensions.paddingSizeDefault,
                            vertical: Dimensions.paddingSizeSmall,
                          ),
                          child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(height: Dimensions.iconSizeSmall, child: Image.asset(Images.reqListIcon)),

                              const SizedBox(width: Dimensions.paddingSizeSmall),
                              Text(
                                '${rideController.pendingRideRequestModel?.totalSize??0} ${'more_request'.tr}',
                                style: textRegular.copyWith(color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  })),
                ],
                )) : const SizedBox(),
                expandableContent: Builder(builder: (context) {
                  return Column(mainAxisSize: MainAxisSize.min,children: [
                    RiderBottomSheetWidget(expandableKey: key),

                    SizedBox(height: MediaQuery.of(context).viewInsets.bottom),
                    ]);
                }),
              );
            });
          }),
        ),
      ),
    );
  }

  /// Map + overlays, cached so sheet rebuilds don't touch the GoogleMap (re-created only when the theme changes);
  /// the map and each overlay listen to their own small builders.
  Widget? _cachedMapLayer;
  ThemeData? _cachedMapLayerTheme;
  Widget get _mapLayer {
    final ThemeData theme = Theme.of(context);
    if(_cachedMapLayer == null || !identical(theme, _cachedMapLayerTheme)) {
      _cachedMapLayerTheme = theme;
      _cachedMapLayer = _buildMapLayer();
    }
    return _cachedMapLayer!;
  }

  /// Height of the Home edge handle (the tab artwork is 1:3).
  static const double _homeHandleHeight = Dimensions.iconSizeExtraLarge * 3;

  /// The Home edge handle, drawn above the bottom sheet and kept clear of it: centred on the left edge,
  /// moved up when the sheet's top comes higher (an expanded trip or request sheet), and only overlapping
  /// the sheet when there is no room left above it.
  Widget _homeHandleOverlay(double sheetTop, double areaHeight) {
    const double minTop = 130; // below the driver avatar in the top-left corner
    final double centredTop = (areaHeight - _homeHandleHeight) / 2;
    final double clearOfSheet = sheetTop - _homeHandleHeight - Dimensions.paddingSizeSmall;
    final double top = (clearOfSheet < centredTop ? clearOfSheet : centredTop).clamp(minTop, centredTop < minTop ? minTop : centredTop);
    return Stack(children: [
      Positioned(top: top, left: 0, child: Semantics(button: true, label: 'home'.tr, child: GestureDetector(
        // The whole 48 dp strip from the edge is tappable, not just the 30 dp tab: the edge sits in the
        // system back-gesture zone, so taps a little further in must work too.
        behavior: HitTestBehavior.opaque,
        onTap: (){
          Get.find<RideController>().updateRoute(true,notify: true);
          Get.off(()=> const DashboardScreen());
        },
        onHorizontalDragEnd: (DragEndDetails details){
          _onHorizontalDrag(details);
          Get.find<RideController>().updateRoute(true, notify: true);
          Get.off(()=> const DashboardScreen());
        },

        child: Builder(builder: (context) {
          return SizedBox(width: Dimensions.minTapTarget, child: Align(alignment: Alignment.centerLeft, heightFactor: 1, child: Stack(children: [
            SizedBox(width: Dimensions.iconSizeExtraLarge, child: Image.asset(
              Images.mapToHomeIcon, color: Theme.of(context).primaryColor,
            )),

            Positioned(top: 0, bottom: 0, left: 5, right: 5,
              child: SizedBox(width: 15,child: Image.asset(
                Images.homeSmallIcon, color: Theme.of(context).colorScheme.shadow,
              )),
            )
          ])));
        }),
      ))),
    ]);
  }

  Widget _buildMapLayer() => Stack(children: [
    GetBuilder<RiderMapController>(id: RiderMapController.mapBuilderId, builder: (riderMapController) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: riderMapController.sheetHeight -
              (riderMapController.currentRideState == RideState.initial ? 80 : 20),
        ),
        child: GoogleMap(
          style: Get.isDarkMode ? Get.find<ThemeController>().darkMap :
          Get.find<ThemeController>().lightMap,
          initialCameraPosition: _initialCameraPosition(),
          onMapCreated: (GoogleMapController controller) async {
            _mapController = controller;
            riderMapController.setMapController(controller);
            // A fix that arrived before the map was ready (a parked driver may send no other).
            final LatLng? fix = _lastDriverFix;
            if(!_centeredOnDriver && fix != null && riderMapController.currentRideState == RideState.initial) {
              _centeredOnDriver = true;
              controller.moveCamera(CameraUpdate.newLatLngZoom(fix, 16));
            }
            if(riderMapController.currentRideState.name != 'initial'){
              // During an active trip draw only the live route from get-routes (pins come from setMarkersInitialPosition).
              if(riderMapController.currentRideState == RideState.accepted
                  || riderMapController.currentRideState == RideState.outForPickup
                  || riderMapController.currentRideState == RideState.ongoing){
                final String? tripId = Get.find<RideController>().tripDetail?.id;
                if(tripId != null) {
                  Get.find<RideController>().remainingDistance(tripId, mapBound: true);
                }
              }else{
                riderMapController.getPickupToDestinationPolyline();}
            }
          },
          onCameraMove: (CameraPosition cameraPosition) {
            riderMapController.refreshInfoWindowPosition();
          },
          onCameraIdle: () {
            riderMapController.refreshInfoWindowPosition();
          },
          onTap: (_) => riderMapController.hideInfoWindow(),
          minMaxZoomPreference: const MinMaxZoomPreference(0, AppConstants.mapZoom),
          markers: riderMapController.markers,
          polylines: riderMapController.polylines,
          zoomControlsEnabled: false,
          compassEnabled: false,
          trafficEnabled: riderMapController.isTrafficEnable,
          indoorViewEnabled: true,
          mapToolbarEnabled: true,
        ),
      );
    }),

    const MapInfoWindowWidget(),

    VerifyAndDriverNearByToasterWidget(),

    InkWell(
      onTap: () => Get.to(const ProfileScreen()),
      child: const DriverHeaderInfoWidget(),
    ),

    PositionedDirectional(bottom: Get.width * 0.87,end: 5, child: Align(
      alignment: AlignmentDirectional.bottomEnd,
      child: GetBuilder<RiderMapController>(id: RiderMapController.mapBuilderId, builder: (riderMapController) {
        return CustomIconCardWidget(
          title: '',
          icon: riderMapController.isTrafficEnable ?
          Images.trafficOnlineIcon : Images.trafficOfflineIcon,
          iconColor: riderMapController.isTrafficEnable ?
          Theme.of(context).colorScheme.secondaryContainer : Theme.of(context).hintColor,
          onTap: () => riderMapController.toggleTrafficView(),
        );
      }),
    )),

    PositionedDirectional(bottom: Get.width * 0.73,end: 5, child: Align(
      alignment: AlignmentDirectional.bottomEnd,
      child: GetBuilder<LocationController>(builder: (locationController) {
        return CustomIconCardWidget(
          iconColor: Theme.of(context).primaryColor,
          title: '',icon: Images.currentLocation, semanticLabel: 'my_location'.tr,
          onTap: () async {
            await locationController.getCurrentLocation(mapController: _mapController,isAnimate: false, callZone: false);
          },
        );
      }),
    )),

    // Share-location and safety buttons depend on the trip and the ride state.
    GetBuilder<RiderMapController>(builder: (_) {
      return GetBuilder<RideController>(builder: (rideController) {
        return Stack(children: [
          if(_isLocationShareEnable())
          PositionedDirectional(bottom: Get.height * 0.476, end:5,
            child: Align(
                alignment: AlignmentDirectional.bottomEnd,
                child: CustomIconCardWidget(
                  icon: Images.shareLocation,
                  onTap: () {
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: Theme.of(context).cardColor,
                      isScrollControlled: true,
                      builder: (context) => const ShareLocationBottomSheet(),
                    );
                  },
                  title: '',
                )
            ),
          ),

          if(_isSafetyFeatureActive())
            PositionedDirectional(
              bottom: _isLocationShareEnable() ? Get.height * 0.54 : Get.height * 0.46, end:5,
              child: Align(
                alignment: AlignmentDirectional.bottomEnd,
                child: JustTheTooltip(
                  backgroundColor: Get.isDarkMode ?
                  Theme.of(context).primaryColor :
                  Theme.of(context).textTheme.bodyMedium!.color,
                  controller: rideController.justTheController,
                  preferredDirection: AxisDirection.right,
                  tailLength: 10,
                  tailBaseWidth: 20,
                  content: Container(width: 130,
                    padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                    child: Text(
                      'safety_alert_sent'.tr,
                      style: textRegular.copyWith(
                        color: Colors.white, fontSize: Dimensions.fontSizeSmall,
                      ),
                    ),
                  ),
                  child: GetBuilder<SafetyAlertController>(builder: (safetyAlertController){
                    return CustomIconCardWidget(
                      title: '',
                      icon: safetyAlertController.currentState == SafetyAlertState.afterSendAlert ?
                      Images.shieldCheckIcon :
                      Images.safelyShieldIcon2,
                      backGroundColor: safetyAlertController.currentState == SafetyAlertState.afterSendAlert ?
                      Colors.red : null,
                      onTap: (){
                        Get.bottomSheet(
                          isScrollControlled: true,
                          const SafetyAlertBottomSheetWidget(),
                          backgroundColor: Theme.of(context).cardColor,isDismissible: false,
                        );
                      },
                    );
                  }),
                ),
              ),
            ),
        ]);
      });
    }),

  ]);

  CameraPosition _initialCameraPosition() {
    final RideController rideController = Get.find<RideController>();
    final List<double>? pickup = rideController.tripDetail?.bookings?.firstOrNull?.pickupCoordinates?.coordinates;
    return CameraPosition(
      target: (pickup != null && pickup.length >= 2)
          ? LatLng(pickup[1], pickup[0])
          : Get.find<LocationController>().initialPosition,
      zoom: 16,
    );
  }

  void _onHorizontalDrag(DragEndDetails details) {
    if(details.primaryVelocity == 0) return; // user have just tapped on screen (no dragging)

    if (details.primaryVelocity!.compareTo(0) == -1) {

    } else {

    }
  }

  bool _isSafetyFeatureActive(){
    return (Get.find<SplashController>().config?.safetyFeatureStatus ?? false) &&
        (Get.find<RiderMapController>().currentRideState.name == AppConstants.ongoing) &&
        Get.find<RideController>().tripDetail?.type != AppConstants.parcel ? true : false;
  }

  bool _isLocationShareEnable(){
    return Get.find<RideController>().tripDetail?.currentStatus == AppConstants.ongoing &&
        (Get.find<SplashController>().config?.isRealTimeLocationShareEnable ?? false) &&
    Get.find<RideController>().tripDetail?.driverLocationUrl != null;
  }

}