import 'package:ride_sharing_user_app/features/home/widgets/home_earnings_summary_widget.dart';
import 'package:ride_sharing_user_app/core/widgets/app_measure_size.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:ride_sharing_user_app/features/face_verification/controllers/face_verification_controller.dart';
import 'package:ride_sharing_user_app/features/face_verification/widgets/home_face_verification_warning_widget.dart';
import 'package:ride_sharing_user_app/features/home/widgets/account_paused_warning_widget.dart';
import 'package:ride_sharing_user_app/features/home/screens/ride_list_screen.dart';
import 'package:ride_sharing_user_app/features/home/widgets/home_referral_view_widget.dart';
import 'package:ride_sharing_user_app/features/home/widgets/out_of_zone_widget.dart';
import 'package:ride_sharing_user_app/features/home/widgets/refund_alert_bottomsheet.dart';
import 'package:ride_sharing_user_app/features/notification/widgets/notification_shimmer_widget.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/profile/screens/profile_screen.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/features/wallet/widgets/cash_in_hand_warning_widget.dart';
import 'package:ride_sharing_user_app/helper/home_screen_helper.dart';
import 'package:ride_sharing_user_app/helper/trip_data_freshness.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/features/home/widgets/add_vehicle_design_widget.dart';
import 'package:ride_sharing_user_app/features/home/widgets/my_activity_list_view_widget.dart';
import 'package:ride_sharing_user_app/features/home/screens/parcel_list_screen.dart';
import 'package:ride_sharing_user_app/features/home/widgets/ongoing_ride_card_widget.dart';
import 'package:ride_sharing_user_app/features/home/widgets/profile_info_card_widget.dart';
import 'package:ride_sharing_user_app/features/home/widgets/vehicle_pending_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/app_bar_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/sliver_delegate.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  /// Forgets when Home data was last loaded, so the next mount reloads it (call on logout / session end).
  static void resetLoadState() {
    _HomeScreenState._lastLoadedAt = null;
    TripDataFreshness.invalidate();
  }
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  /// Height of the floating profile/availability card, so the content starts below it.
  double _statusCardHeight = 0;

  /// When the Home data was last fully loaded. Static so it survives the
  /// HomeScreen re-mounts caused by Get.offAll(DashboardScreen).
  static DateTime? _lastLoadedAt;
  static const Duration _staleAfter = Duration(seconds: 30);
  JustTheController rideShareToolTip = JustTheController();
  JustTheController parcelDeliveryToolTip = JustTheController();



  @override
  void initState() {
    WidgetsBinding.instance.addObserver(this);
    loadData();

    super.initState();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if(state == AppLifecycleState.resumed && _isStale) {
      TripDataFreshness.invalidate();
      loadData();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    rideShareToolTip.dispose();
    parcelDeliveryToolTip.dispose();
    super.dispose();
  }


  bool get _isStale => _lastLoadedAt == null || DateTime.now().difference(_lastLoadedAt!) > _staleAfter;

  Future<void> loadData({bool forceRefresh = false}) async{
    final RideController rideController = Get.find<RideController>();
    final ProfileController profileController = Get.find<ProfileController>();

    if(forceRefresh || _isStale) {
      final bool isFirstLoad = _lastLoadedAt == null;
      _lastLoadedAt = DateTime.now();

      // Splash/login already fetched the profile right before opening the dashboard.
      if(!(isFirstLoad && profileController.profileInfo != null)) {
        profileController.getProfileInfo();
      }
      // Splash loaded the configuration at start; on later loads (refresh, resume) pick up limits
      // changed since then, so the "On Hold" state doesn't wait for a restart.
      if(!isFirstLoad) {
        profileController.refreshCashInHandState();
      }
      profileController.getDailyLog();
      profileController.getProfileLevelInfo();
    }

    // Trip lists are reused only if Home loaded them moments ago and nothing that can change a trip
    // has happened since (see TripDataFreshness); trip flows always invalidate them.
    final bool reloadTrips = forceRefresh || !TripDataFreshness.isFresh;
    final int tripLoadGeneration = TripDataFreshness.generation;
    final DateTime tripLoadStartedAt = DateTime.now();
    final Future<Response>? lastRideRequest = reloadTrips ? rideController.getLastRideDetail() : null;
    HomeScreenHelper().checkAndShowBottomSheets();
    final bool ongoingLoaded = await loadOngoingList(reload: reloadTrips);

    if(rideController.ongoingRideList != null){
      HomeScreenHelper().ongoingLastRidePusherImplementation();
    }

    if(rideController.parcelListModel?.data != null){
      HomeScreenHelper().ongoingParcelListPusherImplementation();
    }

    if(reloadTrips) {
      final Response pendingResponse = await rideController.getPendingRideRequestList(1);
      final Response? lastRideResponse = await lastRideRequest;
      if(ongoingLoaded && pendingResponse.statusCode == 200 && lastRideResponse?.statusCode == 200) {
        TripDataFreshness.markLoaded(tripLoadGeneration, tripLoadStartedAt);
      }
    }
    HomeScreenHelper().pendingListPusherImplementation();

    rideController.toggleShowDriverNearByTooltip(false);

    HomeScreenHelper().checkMaintanenceMode();
  }

  /// Returns whether both lists were fetched successfully (false when [reload] is false).
  Future<bool> loadOngoingList({bool reload = true}) async {
    final RideController rideController = Get.find<RideController>();
    final SplashController splashController = Get.find<SplashController>();

    bool isLoaded = false;
    if(reload) {
      final List<Response> responses = await Future.wait([rideController.getOngoingParcelList(), rideController.ongoingTripList()]);
      isLoaded = responses.every((response) => response.statusCode == 200);
    }
    Map<String, dynamic>? lastRefundData = splashController.getLastRefundData();

    bool isShowBottomSheet = ((rideController.ongoingRideList?.length ?? 0) == 0) && ((rideController.parcelListModel?.totalSize ?? 0) == 0 ) && lastRefundData != null;

    if(isShowBottomSheet) {
      await showModalBottomSheet(context: Get.context!, builder: (ctx)=> RefundAlertBottomSheet(
        title: lastRefundData['title'],
        description: lastRefundData['body'],
        tripId: lastRefundData['ride_request_id'],
      ));

      /// Removes the last refund data by setting it to null.
      splashController.addLastReFoundData(null);

    }
    return isLoaded;
  }


  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: Theme.of(context).primaryColor,
      onRefresh: () async{
        loadData(forceRefresh: true);
      },
      child: Scaffold(
          body: Stack(children: [
            CustomScrollView(
                slivers: [
                  SliverPersistentHeader(pinned: true, delegate: SliverDelegate(
                  height: GetPlatform.isIOS ? 150 : 120,
                  child: Column(children: [
                    AppBarWidget(
                      title: 'dashboard'.tr, showBackButton: false,
                      onTap: (){
                        Get.find<ProfileController>().toggleDrawer();
                      },
                    ),
                  ])
                  )),

                  SliverToBoxAdapter(child: GetBuilder<ProfileController>(builder: (profileController) {
                    return profileController.profileInfo != null ?
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      // The floating status card overlaps the header by 30 px; keep the content below it.
                      SizedBox(height: _statusCardHeight > 0 ? _statusCardHeight - 30 + Dimensions.paddingSizeDefault : 60.0),

                      if((profileController.profileInfo?.isPaused ?? false) && profileController.profileInfo?.pausedReason != 'face_verification' && profileController.profileInfo?.pausedReason != 'cash_in_hand_limit')...[
                        const AccountPausedWarningWidget(),
                        const SizedBox(height: Dimensions.paddingSizeDefault)
                      ],

                      if(profileController.profileInfo?.vehicle != null &&
                          profileController.profileInfo?.vehicle?.vehicleRequestStatus == 'approved'
                      )
                        GetBuilder<RideController>(builder: (rideController) {
                          return const OngoingRideCardWidget();
                        }),

                      if(profileController.profileInfo?.vehicle == null)
                        const AddYourVehicleWidget(),

                      OutOfZoneWidget(),

                      if(profileController.profileInfo?.vehicle != null &&
                          (profileController.profileInfo?.vehicle?.vehicleRequestStatus == 'pending' || profileController.profileInfo?.vehicle?.vehicleRequestStatus == 'denied')
                      )
                        VehiclePendingWidget(),

                      if(
                      (!(profileController.profileInfo?.isVerified ?? false) ||
                          ((profileController.profileInfo?.isPaused ?? false) && (profileController.profileInfo?.pausedReason == 'face_verification')) ||
                          (profileController.profileInfo?.needVerification ?? false)) && (Get.find<SplashController>().config?.verifyDriverIdentity ?? false)
                      )
                        Container(
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(Dimensions.paddingSizeDefault),
                              color: Theme.of(context).cardColor
                          ),
                          padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
                          margin: EdgeInsets.all(Dimensions.paddingSizeDefault).copyWith(bottom: 0),
                          child: Row(children: [
                            Image.asset(Images.nonVerificationIcon, height: 25, width: 25),
                            const SizedBox(width: Dimensions.paddingSizeSmall),

                            Expanded(child: Text('verify_your_id_to_become_a_driver'.tr, style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7)))),

                            InkWell(
                              onTap: ()=> Get.find<FaceVerificationController>().requestCameraPermission(),
                              child: Container(
                                decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
                                    color: Theme.of(context).primaryColor
                                ),
                                padding: EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall, horizontal: Dimensions.paddingSizeLarge),
                                child: Text('verify'.tr, style: textRegular.copyWith(color: Theme.of(context).cardColor)),
                              ),
                            )
                          ]),
                        ),


                      const SizedBox(height: Dimensions.paddingSizeDefault),
                      const HomeEarningsSummaryWidget(),

                      if(profileController.profileInfo?.vehicle != null)
                        const MyActivityListViewWidget(),
                      const SizedBox(height: Dimensions.paddingSizeDefault),

                      if(Get.find<SplashController>().config?.referralEarningStatus ?? false)
                        const HomeReferralViewWidget(),

                      const SizedBox(height: 100),
                    ]) :
                    const NotificationShimmerWidget();
                  }))
                ]
            ),

            GetBuilder<ProfileController>(builder: (profileController){
              return profileController.isCashInHandHoldAccount ?
              CashInHandWarningWidget() :
              ((profileController.profileInfo?.isPaused ?? false) && (profileController.profileInfo?.pausedReason == 'face_verification')) ?
              HomeFaceVerificationWarningWidget() : const SizedBox();
            }),

            Positioned(top: GetPlatform.isIOS ? 120 : 90, left: 0, right: 0,
              child: GetBuilder<ProfileController>(builder: (profileController) {
                return GestureDetector(
                    onTap: (){
                      Get.to(()=> const ProfileScreen());
                    },
                    child: AppMeasureSize(
                      onChange: (size) {
                        if (mounted && size.height != _statusCardHeight) setState(() => _statusCardHeight = size.height);
                      },
                      child: ProfileStatusCardWidget(profileController: profileController),
                    ));
              }),
            ),
          ]),

          floatingActionButton: GetBuilder<RideController>(builder: (rideController) {
            int ridingCount = rideController.ongoingRideList?.length ?? 0;
            int parcelCount = rideController.parcelListModel?.totalSize ?? 0;

            if(Get.find<SplashController>().isShowToolTips){
              showToolTips(ridingCount,parcelCount);
            }

            return Column(mainAxisSize: MainAxisSize.min, children: [
              parcelCount > 0 ?
              Padding(
                padding: EdgeInsets.only(bottom: (ridingCount == 0) ? Get.height * 0.08 : 0),
                child: JustTheTooltip(
                  backgroundColor: Get.isDarkMode ?
                  Theme.of(context).primaryColor :
                  Theme.of(context).textTheme.bodyMedium!.color,
                  controller: parcelDeliveryToolTip,
                  preferredDirection: AxisDirection.right,
                  tailLength: 10,
                  tailBaseWidth: 20,
                  content: Container(width: 150,
                    padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                    child: Text(
                      'parcel_delivery'.tr,
                      style: textRegular.copyWith(
                        color: Colors.white, fontSize: Dimensions.fontSizeDefault,
                      ),
                    ),
                  ),
                  child: InkWell(
                    onTap: ()=> Get.to(()=> const ParcelListScreen(title: 'ongoing_parcel_list')),
                    child: Stack(children: [
                      Container(height: 38,width: 38,
                        padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
                        margin: EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Theme.of(context).primaryColor
                        ),
                        child: Image.asset(Images.parcelDeliveryIcon),
                      ),

                      PositionedDirectional(end: 0,top: 0,
                        child: Container(height: 20,width: 20,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Theme.of(context).cardColor
                          ),

                          child: Center(
                            child: Container(height: 18,width: 18,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Theme.of(context).colorScheme.error
                              ),
                              child: Center(child: Text(
                                '${rideController.parcelListModel?.totalSize}',
                                style: textRegular.copyWith(color: Theme.of(context).cardColor,fontSize: Dimensions.fontSizeSmall),
                              )),
                            ),
                          ),
                        ),
                      )
                    ]),
                  ),
                ),
              ) :
              const SizedBox(),
              const SizedBox(height: Dimensions.paddingSizeSmall),

              ridingCount > 0 ?
              Padding(
                padding: EdgeInsets.only(bottom: Get.height * 0.08),
                child: JustTheTooltip(
                  backgroundColor: Get.isDarkMode ?
                  Theme.of(context).primaryColor :
                  Theme.of(context).textTheme.bodyMedium!.color,
                  controller: rideShareToolTip,
                  preferredDirection: AxisDirection.right,
                  tailLength: 10,
                  tailBaseWidth: 20,
                  content: Container(width: 100,
                    padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                    child: Text(
                      'ride_share'.tr,
                      style: textRegular.copyWith(
                        color: Colors.white, fontSize: Dimensions.fontSizeDefault,
                      ),
                    ),
                  ),
                  child: IconTapTargetWidget(
                    label: 'trip_request'.tr,
                    onTap: ()=> Get.to(()=> RideListScreen()),
                    child: Stack(children: [
                      Container(height: 38,width: 38,
                        padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
                        margin: EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Theme.of(context).primaryColor
                        ),
                        child: Image.asset(Images.rideShareIcon),
                      ),

                      PositionedDirectional(end: 0,top: 6,
                        child: Container(height: 12,width: 12,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Theme.of(context).cardColor
                          ),
                          child: Center(child: Container(
                            height: 10,width: 10,
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Theme.of(context).colorScheme.error
                            ),
                          )),
                        ),
                      )
                    ]),
                  ),
                ),
              ) :
              const SizedBox(),
            ]);

          })
      ),
    );
  }

  void showToolTips(int ridingCount, int parcelCount){
    WidgetsBinding.instance.addPostFrameCallback((_){
      Future.delayed(const Duration(seconds: 1)).then((_){
        if(ridingCount > 0){
          rideShareToolTip.showTooltip();
          Get.find<SplashController>().hideToolTips();
          Future.delayed(const Duration(seconds: 5)).then((_){
            rideShareToolTip.hideTooltip();
          });
        }

        if(parcelCount > 0){
          parcelDeliveryToolTip.showTooltip();
          Get.find<SplashController>().hideToolTips();
          Future.delayed(const Duration(seconds: 5)).then((_){
            parcelDeliveryToolTip.hideTooltip();
          });
        }

      });
    });
  }

}





