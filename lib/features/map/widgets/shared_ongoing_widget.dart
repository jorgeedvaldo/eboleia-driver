import 'package:material_ui/material_ui.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/date_converter.dart';
import 'package:ride_sharing_user_app/common_widgets/expandable_bottom_sheet.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/helper/extension_helper.dart';
import 'package:ride_sharing_user_app/common_widgets/divider_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/passenger_details_section_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/payment_summary_bottom_sheet_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/trip_details_bottom_sheet_widget.dart';
import 'package:ride_sharing_user_app/helper/home_screen_helper.dart';
import 'package:ride_sharing_user_app/helper/price_converter.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class SharedTripViewWidget extends StatefulWidget {
  final GlobalKey<ExpandableBottomSheetState> expandableKey;
  const SharedTripViewWidget({super.key, required this.expandableKey});

  @override
  State<SharedTripViewWidget> createState() => _SharedTripViewWidgetState();
}

class _SharedTripViewWidgetState extends State<SharedTripViewWidget> {
  int _selectedTab = 0;

  /// A passenger was just dropped or cancelled: leave that passenger's (finished) tab for the one
  /// still riding. The overview, or another active passenger's tab, is kept.
  void _switchToActivePassengerIfAsked(RideController rideController) {
    final String? bookingId = rideController.takeSharedBookingToFocus();
    final bookings = rideController.tripDetail?.bookings ?? [];
    if(bookingId == null || _selectedTab == 0 || _selectedTab > bookings.length) return;

    final String? selectedStatus = bookings[_selectedTab - 1].currentStatus;
    if(selectedStatus != AppConstants.completed && selectedStatus != AppConstants.cancelled) return;

    final int index = bookings.indexWhere((booking) => booking.bookingId == bookingId);
    if(index < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if(mounted) setState(() => _selectedTab = index + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RideController>(builder: (rideController){
      _switchToActivePassengerIfAsked(rideController);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault).copyWith(top: Dimensions.paddingSizeDefault),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SharedTripTabBar(
            tabLabels: ['overview'.tr, ...List.generate((rideController.tripDetail?.bookings ?? []).length, (index) => '${'passenger'.tr} ${String.fromCharCode(65 + index)}')],
            selectedIndex: _selectedTab,
            onChanged: (index) {
              if (index == _selectedTab) return;
              setState(() => _selectedTab = index);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                widget.expandableKey.currentState?.contractToFraction(0.5, duration: 1000);
              });
            },
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),

          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _selectedTab == 0 ?
            _TripOverviewSection(
              key: const ValueKey('overview'),
              nextStopLabel: rideController.matchedMode?.nextStop?.label ?? '',
              nextStopDistanceKm: rideController.matchedMode?.nextStop?.distanceText ?? '',
              nextStopEtaMinutes: rideController.matchedMode?.nextStop?.duration ?? '',
              pickupAddress: rideController.tripDetail?.overview?.pickupAddress ?? '',
              destinationAddress: rideController.tripDetail?.overview?.destinationAddress ?? '',
              totalDistanceKm: rideController.tripDetail?.overview?.totalDistanceKm ?? 0,
              paymentSummary: rideController.tripDetail?.sharedRidePaymentMethods ?? '',
              totalFare: HomeScreenHelper.calculateTotalFare(rideController.tripDetail),
            ) :
            PassengerDetailsSection(
              bookings: (rideController.tripDetail?.bookings ?? [])[_selectedTab - 1],
              index: _selectedTab - 1,
              expandableKey: widget.expandableKey,
            ),
          ),
        ]),
      );
    });
  }
}

class SharedTripTabBar extends StatelessWidget {
  final List<String> tabLabels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  const SharedTripTabBar({super.key, required this.tabLabels, required this.selectedIndex, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(children: List.generate(tabLabels.length, (index) {
      return Expanded(child: Padding(
        padding: EdgeInsetsDirectional.only(end: index == tabLabels.length - 1 ? 0 : Dimensions.paddingSizeSmall),
        child: SharedTabChip(
          label: tabLabels[index],
          selected: selectedIndex == index,
          onTap: () => onChanged(index),
        ),
      ));
    }));
  }
}

class SharedTabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const SharedTabChip({super.key, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? Theme.of(context).primaryColor : Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
            border: Border.all(
              color: selected ? Theme.of(context).primaryColor : Theme.of(context).hintColor.withValues(alpha: 0.3),
            ),
          ),
          child: Text(label,
            maxLines: 1, overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textSemiBold.copyWith(
              fontSize: Dimensions.fontSizeSmall,
              color: selected ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.8),
            ),
          ),
        ),
      ),
    );
  }
}

class SectionHeaderRow extends StatelessWidget {
  final String title;
  final bool showDetails;
  final VoidCallback? onDetailsTap;
  const SectionHeaderRow({super.key, required this.title, this.showDetails = true, this.onDetailsTap});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Flexible(child: Text(title, style: textBold.copyWith(fontSize: Dimensions.fontSizeDefault))),

      if(showDetails)
        InkWell(
          onTap: onDetailsTap,
          child: Row(children: [
            Text('details'.tr, style: textMedium.copyWith(
              color: context.customThemeColors.infoColor, fontSize: Dimensions.fontSizeSmall,
            )),
            Icon(Icons.chevron_right_rounded, size: Dimensions.iconSizeMedium, color: context.customThemeColors.infoColor),
          ]),
        ),
    ]);
  }
}

class _NextStopBanner extends StatelessWidget {
  final String label;
  final String etaMinutes;
  final String distanceKm;
  const _NextStopBanner({required this.label, required this.etaMinutes, required this.distanceKm});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: textSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall)),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(child: Row(mainAxisSize: MainAxisSize.min, children: [
            Image.asset(Images.circularClockIcon, height: 12, width: 12),
            const SizedBox(width: Dimensions.paddingSizeExtraSmall),
            Flexible(child: Text('${DateConverter.formatEtaFromMinutesText(etaMinutes)} ${'away'.tr}', style: textRegular.copyWith(fontSize: Dimensions.fontSizeSmall))),
          ])),
          const SizedBox(width: Dimensions.paddingSizeExtraSmall),

          Flexible(child: Text('${'distance'.tr} : $distanceKm', textAlign: TextAlign.end, style: textRegular.copyWith(
            fontSize: Dimensions.fontSizeSmall,
            color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
          ))),
        ]),
      ]),
    );
  }
}

class SharedTripRouteWidget extends StatelessWidget {
  final String pickupAddress;
  final String destinationAddress;
  final double? totalDistanceKm;
  const SharedTripRouteWidget({super.key, required this.pickupAddress, required this.destinationAddress, this.totalDistanceKm});

  @override
  Widget build(BuildContext context) {
    final iconColor = Theme.of(context).textTheme.bodyMedium?.color;

    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
        border: Border.all(color: Theme.of(context).hintColor.withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(top: Dimensions.paddingSizeThree, end: Dimensions.paddingSizeSmall),
            child: Column(children: [
              SizedBox(width: Dimensions.iconSizeSmall, child: Image.asset(Images.currentLocation, color: iconColor)),

              SizedBox(height: 28, width: 10, child: DividerWidget(
                height: 2, dashWidth: 1, axis: Axis.vertical,
                color: Theme.of(context).hintColor.withValues(alpha: 0.5),
              )),

              SizedBox(width: Dimensions.iconSizeSmall, child: Image.asset(Images.customerDestinationIcon, color: iconColor)),
            ]),
          ),

          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(pickupAddress, maxLines: 2, overflow: TextOverflow.ellipsis, style: textRegular.copyWith(
              fontSize: Dimensions.fontSizeSmall, color: iconColor?.withValues(alpha: 0.8),
            )),

            Padding(
              padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
              child: Text('to'.tr, style: textRegular.copyWith(
                fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).hintColor,
              )),
            ),

            Text(destinationAddress, maxLines: 2, overflow: TextOverflow.ellipsis, style: textRegular.copyWith(
              fontSize: Dimensions.fontSizeSmall, color: iconColor?.withValues(alpha: 0.8),
            )),
          ])),
        ]),

        if(totalDistanceKm != null) ...[
          const SizedBox(height: Dimensions.paddingSizeLarge),
          TotalDistanceRow(distanceKm: totalDistanceKm!),
        ],
      ]),
    );
  }
}

class TotalDistanceRow extends StatelessWidget {
  final double distanceKm;
  const TotalDistanceRow({super.key, required this.distanceKm});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Flexible(child: Row(children: [
        SizedBox(width: Dimensions.iconSizeMedium, child: Image.asset(
          Images.distanceCalculated, color: Theme.of(context).textTheme.bodyMedium?.color,
        )),
        const SizedBox(width: Dimensions.paddingSizeSmall),

        Flexible(child: Text('total_distance'.tr, style: textRegular.copyWith(
          color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
        ))),
      ])),
      const SizedBox(width: Dimensions.paddingSizeExtraSmall),

      Text('${distanceKm.toStringAsFixed(2)} ${'km'.tr}', style: textSemiBold.copyWith(fontSize: Dimensions.fontSizeSmall)),
    ]);
  }
}

class PaymentSummaryCard extends StatelessWidget {
  final double fare;
  final String paymentMethod;
  const PaymentSummaryCard({super.key, required this.fare, required this.paymentMethod});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
        border: Border.all(color: Theme.of(context).hintColor.withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(child: Row(children: [
            Flexible(child: Text('total_fare'.tr, style: textRegular.copyWith(fontSize: Dimensions.fontSizeDefault))),
            const SizedBox(width: Dimensions.paddingSizeExtraSmall),
            JustTheTooltip(
              backgroundColor: Get.isDarkMode ? Theme.of(context).primaryColor : Theme.of(context).textTheme.bodyMedium!.color,
              preferredDirection: AxisDirection.down,
              isModal: true,
              tailLength: 10,
              tailBaseWidth: 20,
              content: Container(
                padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                constraints: const BoxConstraints(maxWidth: 220),
                child: Text(
                  'total_fare_may_change_after_ride'.tr,
                  style: textRegular.copyWith(color: Colors.white, fontSize: Dimensions.fontSizeSmall),
                ),
              ),
              child: Icon(Icons.info_outline_rounded, size: Dimensions.iconSizeSmall, color: Theme.of(context).hintColor),
            ),
          ])),
          const SizedBox(width: Dimensions.paddingSizeExtraSmall),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeExtraSmall,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(Dimensions.radiusSmall),
            ),
            child: Text(
              PriceConverter.convertPrice(context, fare),
              style: textRobotoBold.copyWith(fontSize: Dimensions.fontSizeSmall, color: Theme.of(context).primaryColor),
            ),
          ),
        ]),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(child: Text('payment'.tr, style: textRegular.copyWith(fontSize: Dimensions.fontSizeDefault))),
          const SizedBox(width: Dimensions.paddingSizeExtraSmall),
          Flexible(child: Text(paymentMethod, textAlign: TextAlign.end, style: textMedium.copyWith(color: Theme.of(context).primaryColor))),
        ]),
      ]),
    );
  }
}

class _TripOverviewSection extends StatelessWidget {
  final String pickupAddress;
  final String destinationAddress;
  final double totalDistanceKm;
  final double totalFare;
  final String paymentSummary;
  final String nextStopEtaMinutes;
  final String nextStopDistanceKm;
  final String nextStopLabel;
  const _TripOverviewSection({
    super.key,
    required this.nextStopLabel,
    required this.destinationAddress,
    required this.nextStopDistanceKm,
    required this.nextStopEtaMinutes,
    required this.paymentSummary,
    required this.pickupAddress,
    required this.totalDistanceKm,
    required this.totalFare
  });

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeaderRow(
        title: 'trip_details'.tr,
        onDetailsTap: () => Get.bottomSheet(const TripDetailsBottomSheetWidget(), isScrollControlled: true),
      ),
      const SizedBox(height: Dimensions.paddingSizeSmall),

      if(nextStopLabel.isNotEmpty)...[
        _NextStopBanner(
          label: nextStopLabel,
          etaMinutes: nextStopEtaMinutes,
          distanceKm: nextStopDistanceKm,
        ),
        const SizedBox(height: Dimensions.paddingSizeDefault),
      ],

      SharedTripRouteWidget(
        pickupAddress: pickupAddress,
        destinationAddress: destinationAddress,
      ),
      const SizedBox(height: Dimensions.paddingSizeDefault),

      TotalDistanceRow(distanceKm: totalDistanceKm),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      SectionHeaderRow(
        title: 'payment_summary'.tr,
        onDetailsTap: () => Get.bottomSheet(const PaymentSummaryBottomSheetWidget(), isScrollControlled: true),
      ),
      const SizedBox(height: Dimensions.paddingSizeSmall),

      PaymentSummaryCard(fare: totalFare, paymentMethod: paymentSummary),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      // GetBuilder<RideController>(builder: (rideController){
      //   return ButtonWidget(
      //     buttonText: (rideController.tripDetail?.isPaused ?? false) ?
      //     'resume_trip_from_here'.tr : 'pause_trip_for_a_moment'.tr,
      //     transparent: true,
      //     showBorder: true,
      //     isLoading: rideController.isPauseLoading,
      //     icon: (rideController.tripDetail?.isPaused ?? false) ? Icons.play_arrow_rounded : Icons.pause,
      //     radius: Dimensions.radiusExtraLarge,
      //     textColor: Theme.of(context).primaryColor,
      //     borderColor: Theme.of(context).primaryColor,
      //     onPressed: () => Get.dialog(PauseTripDialogWidget(onYesPressed: () {
      //       rideController.waitingForCustomer(
      //         rideController.tripDetail!.id!,
      //         (rideController.tripDetail?.isPaused ?? false)? 'resume':'pause',
      //       ).then((value){
      //         if(value.statusCode == 200){
      //           rideController.getRideDetails(rideController.tripDetail!.id!);
      //         }
      //       });
      //     })),
      //   );
      // }),
      const SizedBox(height: Dimensions.paddingSizeSmall),
    ]);
  }
}
