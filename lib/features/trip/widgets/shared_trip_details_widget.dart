import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:ride_sharing_user_app/common_widgets/app_bar_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/expandable_bottom_sheet.dart';
import 'package:ride_sharing_user_app/features/map/widgets/passenger_details_section_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/payment_summary_bottom_sheet_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/shared_ongoing_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/trip_details_bottom_sheet_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/trip_safety_sheet_details_widget.dart';
import 'package:ride_sharing_user_app/helper/home_screen_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target_widget.dart';

class SharedTripDetailsWidget extends StatefulWidget {
  final RideController rideController;
  final String tripId;
  const SharedTripDetailsWidget({super.key, required this.rideController, required this.tripId});

  @override
  State<SharedTripDetailsWidget> createState() => _SharedTripDetailsWidgetState();
}

class _SharedTripDetailsWidgetState extends State<SharedTripDetailsWidget> {
  final GlobalKey<ExpandableBottomSheetState> _expandableKey = GlobalKey<ExpandableBottomSheetState>();
  int _selectedTab = 0;
  JustTheController toolTipController = JustTheController();

  @override
  void initState() {
    if(Get.find<RideController>().tripDetail?.bookings?[0].driverSafetyAlert != null || Get.find<RideController>().tripDetail?.bookings?[1].driverSafetyAlert != null){
      showToolTips();
    }
    super.initState();
  }

  @override
  void dispose() {
    toolTipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rideController = widget.rideController;
    final bookings = rideController.tripDetail?.bookings ?? [];
    final selectedTab = _selectedTab > bookings.length ? 0 : _selectedTab;

    return Column(children: [
      AppBarWidget(title: 'trip_details'.tr),

      Expanded(child: SingleChildScrollView(
        padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SharedTripTabBar(
            tabLabels: [
              'overview'.tr,
              ...List.generate(bookings.length, (index) => '${'passenger'.tr} ${String.fromCharCode(65 + index)}'),
            ],
            selectedIndex: selectedTab,
            onChanged: (index) => setState(() => _selectedTab = index),
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),

          if(_selectedTab == 0)
            Stack(children: [
              _TripStatusBanner(
                refId: rideController.tripDetail?.refId ?? '',
                status: rideController.tripDetail?.currentStatus ?? '',
              ),

              if(Get.find<RideController>().tripDetail?.bookings?[0].driverSafetyAlert != null || Get.find<RideController>().tripDetail?.bookings?[1].driverSafetyAlert != null)
                Align(
                  alignment: AlignmentDirectional.topEnd,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: Dimensions.paddingSizeDefault, top: 10),
                    child: JustTheTooltip(
                      backgroundColor: Get.isDarkMode ?
                      Theme.of(context).primaryColor :
                      Theme.of(context).textTheme.bodyMedium!.color,
                      controller: toolTipController,
                      preferredDirection: AxisDirection.right,
                      tailLength: 10,
                      tailBaseWidth: 20,
                      content: Container(
                        padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                        child: Text(
                          'tap_to_see_safety_details'.tr,
                          style: textRegular.copyWith(
                            color: Colors.white, fontSize: Dimensions.fontSizeSmall,
                          ),
                        ),
                      ),
                      child: IconTapTargetWidget(
                        label: 'safety_alert'.tr,
                        onTap: ()=> Get.bottomSheet(
                          isScrollControlled: true,
                          TripSafetySheetDetailsWidget(tripDetails: Get.find<RideController>().tripDetail),
                          backgroundColor: Theme.of(context).cardColor,isDismissible: false,
                        ),
                        child: Image.asset(Images.safelyShieldIcon3,height: 30,width: 30),
                      ),
                    ),
                  ),
                )
            ]),
          const SizedBox(height: Dimensions.paddingSizeDefault),

          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: selectedTab == 0 ?
            _TripOverviewSection(
              key: const ValueKey('overview'),
              pickupAddress: rideController.tripDetail?.overview?.pickupAddress ?? '',
              destinationAddress: rideController.tripDetail?.overview?.destinationAddress ?? '',
              totalDistanceKm: rideController.tripDetail?.overview?.totalDistanceKm ?? 0,
              paymentSummary: rideController.tripDetail?.sharedRidePaymentMethods ?? '',
              totalFare: HomeScreenHelper.calculateTotalFare(rideController.tripDetail),
            ) :
            PassengerDetailsSection(
              key: ValueKey('passenger_$selectedTab'),
              bookings: bookings[selectedTab - 1],
              index: selectedTab - 1,
              expandableKey: _expandableKey,
            ),
          ),
        ]),
      )),
    ]);
  }

  void showToolTips(){
    WidgetsBinding.instance.addPostFrameCallback((_){
      Future.delayed(const Duration(milliseconds: 500)).then((_){
        toolTipController.showTooltip();
      });
    });
  }
}

class _TripStatusBanner extends StatelessWidget {
  final String refId;
  final String status;
  const _TripStatusBanner({required this.refId, required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeDefault, horizontal: Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: Theme.of(context).hintColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
      ),
      child: Text.rich(
        TextSpan(children: [
          TextSpan(text: '${'trip'.tr} # $refId ${'is'.tr} '),
          TextSpan(text: status.tr, style: textBold),
        ]),
        textAlign: TextAlign.center,
        style: textRegular.copyWith(fontSize: Dimensions.fontSizeLarge),
      ),
    );
  }
}

class _TripOverviewSection extends StatelessWidget {
  final String pickupAddress;
  final String destinationAddress;
  final double totalDistanceKm;
  final double totalFare;
  final String paymentSummary;
  const _TripOverviewSection({
    super.key,
    required this.pickupAddress,
    required this.destinationAddress,
    required this.totalDistanceKm,
    required this.totalFare,
    required this.paymentSummary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeaderRow(
        title: 'trip_details'.tr,
        onDetailsTap: () => Get.bottomSheet(const TripDetailsBottomSheetWidget(), isScrollControlled: true),
      ),
      const SizedBox(height: Dimensions.paddingSizeSmall),

      SharedTripRouteWidget(
        pickupAddress: pickupAddress,
        destinationAddress: destinationAddress,
        totalDistanceKm: totalDistanceKm,
      ),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      SectionHeaderRow(
        title: 'payment_summary'.tr,
        onDetailsTap: () => Get.bottomSheet(const PaymentSummaryBottomSheetWidget(), isScrollControlled: true),
      ),
      const SizedBox(height: Dimensions.paddingSizeSmall),

      PaymentSummaryCard(fare: totalFare, paymentMethod: paymentSummary),
    ]);
  }
}
