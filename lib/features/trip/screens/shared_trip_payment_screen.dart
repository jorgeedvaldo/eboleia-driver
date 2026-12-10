import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/app_bar_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/confirmation_dialog_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/payment_item_info_widget.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/home/widgets/customer_avatar_widget.dart';
import 'package:ride_sharing_user_app/features/map/widgets/route_widget.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/features/trip/controllers/trip_controller.dart';
import 'package:ride_sharing_user_app/features/trip/screens/payment_received_screen.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/fare_widget.dart';
import 'package:ride_sharing_user_app/helper/date_converter.dart';
import 'package:ride_sharing_user_app/helper/price_converter.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';


class SharedTripPaymentScreen extends StatefulWidget {
  final TripDetail tripDetail;
  const SharedTripPaymentScreen({super.key, required this.tripDetail});

  @override
  State<SharedTripPaymentScreen> createState() => _SharedTripPaymentScreenState();
}

class _SharedTripPaymentScreenState extends State<SharedTripPaymentScreen> with SingleTickerProviderStateMixin {
  late final List<Bookings> _bookings;
  late final TabController _tabController;
  final Set<String> _paidBookingIds = {};

  @override
  void initState() {
    super.initState();
    _bookings = widget.tripDetail.bookings ?? [];
    for (final booking in _bookings) {
      if (booking.bookingId != null && _isBookingSettled(booking)) {
        _paidBookingIds.add(booking.bookingId!);
      }
    }
    _tabController = TabController(length: _bookings.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool _isBookingSettled(Bookings booking) {
    if (booking.paymentStatus == 'paid') return true;
    return booking.paymentStatus == 'unpaid' && double.tryParse('${booking.paidFare}') == 0;
  }

  void _onBookingPaid(String bookingId) {
    setState(() => _paidBookingIds.add(bookingId));

    final bool allPaid = _bookings.every((b) => _paidBookingIds.contains(b.bookingId));
    if (allPaid) {
      Get.offAll(() => const DashboardScreen());
    } else {
      final int next = _bookings.indexWhere((b) => !_paidBookingIds.contains(b.bookingId));
      if (next != -1) _tabController.animateTo(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            Future.delayed(const Duration(milliseconds: 50)).then((_) => Get.offAll(() => const DashboardScreen()));
          }
        },
        child: Scaffold(
          body: Column(children: [
            AppBarWidget(
              title: 'sub_total'.tr, showBackButton: true,
              onBackPressed: () => Get.offAll(() => const DashboardScreen()),
            ),

            AnimatedBuilder(
              animation: _tabController,
              builder: (context, _) {
                final Color primary = Theme.of(context).primaryColor;
                final double tabWidth = (Get.width - Dimensions.paddingSizeDefault * 2 - Dimensions.paddingSizeSmall) / 2;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeSmall,
                  ),
                  child: Row(spacing: Dimensions.paddingSizeSmall, children: [
                    for (int i = 0; i < _bookings.length; i++)
                      InkWell(
                        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                        onTap: () => _tabController.animateTo(i),
                        child: Container(
                          width: tabWidth,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(
                            horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeSmall,
                          ),
                          decoration: BoxDecoration(
                            color: _tabController.index == i ? primary : Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                            border: Border.all(
                              color: _tabController.index == i ? primary : Theme.of(context).hintColor.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            '${'passenger'.tr} ${String.fromCharCode(65 + i)}',
                            style: textMedium.copyWith(
                              color: _tabController.index == i ? Colors.white : Theme.of(context).hintColor,
                            ),
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                  ]),
                );
              },
            ),

            Expanded(child: TabBarView(
              controller: _tabController,
              children: [
                for (final booking in _bookings)
                  _BookingPaymentTab(
                    key: ValueKey(booking.bookingId),
                    tripId: widget.tripDetail.id!,
                    createdAt: widget.tripDetail.createdAt,
                    booking: booking,
                    isPaid: _paidBookingIds.contains(booking.bookingId),
                    onPaid: () => _onBookingPaid(booking.bookingId!),
                  ),
              ],
            )),
          ]),
        ),
      ),
    );
  }
}

class _BookingPaymentTab extends StatefulWidget {
  final String tripId;
  final String? createdAt;
  final Bookings booking;
  final bool isPaid;
  final VoidCallback onPaid;
  const _BookingPaymentTab({
    super.key, required this.tripId, this.createdAt, required this.booking, required this.isPaid, required this.onPaid,
  });

  @override
  State<_BookingPaymentTab> createState() => _BookingPaymentTabState();
}

class _BookingPaymentTabState extends State<_BookingPaymentTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final Bookings fare = widget.booking;

    String firstRoute = '';
    String secondRoute = '';
    if (fare.intermediateAddresses != null && fare.intermediateAddresses != '[[, ]]') {
      try {
        final dynamic decoded = jsonDecode(fare.intermediateAddresses!);
        final List<dynamic> extraRoute = decoded is List ? decoded : const [];
        if (extraRoute.isNotEmpty) firstRoute = '${extraRoute[0] ?? ''}';
        if (extraRoute.length > 1) secondRoute = '${extraRoute[1] ?? ''}';
      } catch (_) {
        // Malformed stops from the server: show the trip without them.
      }
    }

    final String? pickUpTime = fare.rideStartTime;
    final String? dropOffTime = fare.rideCompleteTime;
    final double paidFare = double.tryParse('${fare.paidFare}') ?? 0;
    final double adminPays = (fare.discountAmount ?? 0) + (fare.couponAmount ?? 0);
    final Color? bodyColor = Theme.of(context).textTheme.bodyMedium?.color;

    return Column(children: [
      Expanded(child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: Dimensions.paddingSizeDefault),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
          child: Container(
            width: Get.width,
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(Dimensions.paddingSizeDefault),
              border: Border.all(width: .5, color: Theme.of(context).hintColor.withValues(alpha: 0.2)),
            ),
            child: Column(children: [
              if (adminPays > 0)
                Container(
                  margin: const EdgeInsets.only(
                    top: Dimensions.paddingSizeSmall, left: Dimensions.paddingSizeSmall,
                    right: Dimensions.paddingSizeSmall,
                  ),
                  padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                  decoration: BoxDecoration(
                    color: Theme.of(context).hintColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                  ),
                  child: IntrinsicHeight(
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                      Column(children: [
                        Text('total_trip_cost'.tr, style: textRegular),
                        Text(PriceConverter.convertPrice(context, adminPays + paidFare),
                          style: textRobotoBold.copyWith(color: bodyColor, fontSize: Dimensions.fontSizeLarge),
                        ),
                      ]),

                      VerticalDivider(thickness: 1, color: Theme.of(context).hintColor.withValues(alpha: 0.5)),

                      Column(children: [
                        Text('admin_will_pay'.tr, style: textRegular),
                        Text(PriceConverter.convertPrice(context, adminPays),
                          style: textRobotoBold.copyWith(color: bodyColor, fontSize: Dimensions.fontSizeLarge),
                        ),
                      ]),
                    ]),
                  ),
                ),

              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Padding(
                  padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                  child: Text(
                    adminPays > 0 ? 'customer_will_pay'.tr : 'total_trip_cost'.tr,
                    style: textBold.copyWith(color: bodyColor, fontSize: Dimensions.fontSizeLarge),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                  child: Text(PriceConverter.convertPrice(context, paidFare),
                    style: textRobotoBold.copyWith(
                      color: Theme.of(context).primaryColor, fontSize: Dimensions.fontSizeOverLarge,
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: Dimensions.paddingSizeDefault),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeExtraLarge),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            SummeryItem(title: DateConverter.formatMinutesDuration(fare.actualTime), subTitle: 'time'),
            SizedBox(width: Get.width * 0.2),

            SummeryItem(title: '${fare.actualDistance} km', subTitle: 'distance'),
          ]),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeSmall),
          child: Text('trip_details'.tr, style: textRegular.copyWith(color: bodyColor)),
        ),

        if (pickUpTime != null || dropOffTime != null)
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
              color: Theme.of(context).hintColor.withValues(alpha: 0.08),
            ),
            padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
            margin: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall, horizontal: Dimensions.paddingSizeDefault),
            child: Column(spacing: Dimensions.paddingSizeExtraSmall, children: [
              if (widget.createdAt != null)
                Center(child: Text(
                  DateConverter.stringToLocalDateOnly(widget.createdAt!),
                  style: textRegular.copyWith(
                    fontSize: Dimensions.fontSizeSmall, color: bodyColor?.withValues(alpha: 0.7),
                  ),
                )),

              IntrinsicHeight(
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  if (pickUpTime != null)
                    FareWidget(title: 'pickup_time'.tr, value: DateConverter.stringDateTimeToTimeOnly(pickUpTime)),

                  if (dropOffTime != null) ...[
                    VerticalDivider(color: Theme.of(context).hintColor.withValues(alpha: 0.5)),

                    FareWidget(title: 'drop_off_time'.tr, value: DateConverter.stringDateTimeToTimeOnly(dropOffTime)),
                  ],
                ]),
              ),
            ]),
          ),
        const SizedBox(height: Dimensions.paddingSizeSmall),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
          child: RouteWidget(
            pickupAddress: '${fare.pickupAddress}',
            destinationAddress: '${fare.destinationAddress}',
            extraOne: firstRoute, extraTwo: secondRoute, entrance: fare.entrance ?? '',
          ),
        ),
        const SizedBox(height: Dimensions.paddingSizeLarge),

        _customerCard(context, widget.booking),

        Padding(
          padding: const EdgeInsets.all(Dimensions.paddingSizeDefault).copyWith(top: 0),
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              Dimensions.paddingSizeDefault, Dimensions.paddingSizeDefault, Dimensions.paddingSizeDefault, 0,
            ),
            decoration: BoxDecoration(
              border: Border.all(color: Theme.of(context).hintColor.withValues(alpha: 0.2), width: 1),
              borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeDefault),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('payment_details'.tr, style: textSemiBold.copyWith(color: bodyColor)),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeExtraSmall,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).hintColor.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
                    ),
                    child: Text(
                      '${widget.booking.paymentMethod?.tr}',
                      style: textRobotoMedium.copyWith(color: Get.isDarkMode ? Colors.white : bodyColor),
                    ),
                  ),
                ]),
              ),

              PaymentItemInfoWidget(icon: Images.farePrice, title: 'fare_price'.tr, amount: fare.distanceWiseFare ?? 0),

              if ((fare.cancellationFee ?? 0).toDouble() > 0)
                PaymentItemInfoWidget(icon: Images.idleHourIcon, title: 'cancellation_price'.tr, amount: fare.cancellationFee ?? 0),

              if ((fare.idleFee ?? 0).toDouble() > 0)
                PaymentItemInfoWidget(icon: Images.idleHourIcon, title: 'idle_price'.tr, amount: fare.idleFee ?? 0),

              if ((fare.delayFee ?? 0).toDouble() > 0)
                PaymentItemInfoWidget(icon: Images.waitingPrice, title: 'delay_price'.tr, amount: fare.delayFee ?? 0),

              if ((fare.couponAmount ?? 0).toDouble() > 0)
                PaymentItemInfoWidget(icon: Images.coupon, title: 'coupon_amount'.tr, amount: fare.couponAmount ?? 0,
                  discount: true, toolTipText: 'customer_applied_coupon_for_this_ride'.tr,
                  subTitle: 'later_admin_will_pay_you_this_amount',
                ),

              if ((fare.discountAmount ?? 0).toDouble() > 0)
                PaymentItemInfoWidget(icon: Images.discountIcon, title: 'discount_applied'.tr, amount: fare.discountAmount ?? 0,
                  discount: true, toolTipText: 'discount_applied_for_this_ride'.tr,
                  subTitle: 'later_admin_will_pay_you_this_amount',
                ),

              if ((fare.vatTax ?? 0).toDouble() > 0)
                PaymentItemInfoWidget(icon: Images.farePrice, title: 'vat_tax'.tr, amount: fare.vatTax ?? 0),

              Divider(color: Theme.of(context).hintColor.withValues(alpha: 0.2)),

              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('${'sub_total'.tr} (${'customer_will_pay'.tr})',
                  style: textSemiBold.copyWith(color: Theme.of(context).primaryColor),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeExtraSmall,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
                  ),
                  child: Text(PriceConverter.convertPrice(context, paidFare),
                    style: textRobotoBold.copyWith(
                      color: Get.isDarkMode ? Colors.white : Theme.of(context).primaryColor,
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: Dimensions.paddingSizeSmall),
            ]),
          ),
        ),
      ]))),

      GetBuilder<TripController>(builder: (tripController) {
        return Container(
          height: 90,
          padding: const EdgeInsets.fromLTRB(
            Dimensions.paddingSizeDefault, Dimensions.paddingSizeDefault,
            Dimensions.paddingSizeDefault, Dimensions.paddingSizeLarge,
          ),
          child: tripController.isLoading ?
          Center(child: SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0)) :
          ButtonWidget(
            buttonText: widget.isPaid ? 'paid'.tr : 'payment_received'.tr,
            height: Dimensions.driverActionButtonHeight,
            onPressed: widget.isPaid ? null : () {
              Get.dialog(ConfirmationDialogWidget(
                icon: Images.paymentIcon,
                description: 'are_you_sure_you_got_cash_payment_from_customer'.tr,
                onYesPressed: () {
                  tripController.paymentSubmit(
                    widget.tripId, 'cash', tripBookingId: widget.booking.bookingId!, fromSharedRide: true,
                  ).then((response) {
                    if (response.statusCode == 200) widget.onPaid();
                  });
                },
              ));
            },
          ),
        );
      }),
    ]);
  }

  Widget _customerCard(BuildContext context, Bookings booking) {
    final Customer? customer = booking.customer;
    return Container(
      width: Get.width,
      margin: const EdgeInsets.only(
        left: Dimensions.paddingSizeDefault, right: Dimensions.paddingSizeDefault,
        bottom: Dimensions.paddingSizeLarge,
      ),
      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall),
        border: Border.all(width: .75, color: Theme.of(context).hintColor.withValues(alpha: 0.25)),
      ),
      child: Row(children: [
        CustomerAvatarWidget(profileImage: customer?.profileImage),
        const SizedBox(width: Dimensions.paddingSizeSmall),

        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${customer?.firstName ?? ''} ${customer?.lastName ?? ''}'.trim()),

          Row(children: [
            Icon(Icons.star_rate_rounded, color: Theme.of(context).primaryColor, size: Dimensions.iconSizeMedium),

            Text(double.tryParse(booking.customerAvgRating ?? '0')?.toStringAsFixed(1) ?? '0.0', style: textRegular),
          ]),
        ]),
      ]),
    );
  }
}
