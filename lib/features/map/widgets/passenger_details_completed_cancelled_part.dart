part of 'passenger_details_section_widget.dart';

class _CancelledPassengerDetailsSection extends StatelessWidget {
  final Bookings booking;
  const _CancelledPassengerDetailsSection({required this.booking});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
          color: Theme.of(context).hintColor.withValues(alpha: 0.1)
        ),
        child: Column(children: [
          Text(
            '${'your_trip'.tr} #${booking.refId ?? ''} ${'is'.tr} ${'cancelled'.tr}',
            textAlign: TextAlign.center,
            style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge),
          ),

          if(booking.tripCreatedAt != null) ...[
            const SizedBox(height: Dimensions.paddingSizeExtraSmall),
            Text(DateConverter.isoStringToTripDetailsDateTime(booking.tripCreatedAt!), style: textRegular.copyWith(
              fontSize: Dimensions.fontSizeSmall,
              color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
            )),
          ],
        ]),
      ),
      const SizedBox(height: Dimensions.paddingSizeDefault),

      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _TripSummaryItem(
          icon: Images.circularClockIcon,
          title: DateConverter.formatMinutesDuration(booking.actualTime),
          subTitle: 'time'.tr,
        ),
        _TripSummaryItem(
          icon: Images.twoPointerMapMarker,
          title: '${booking.actualDistance} km',
          subTitle: 'distance'.tr,
        ),
      ]),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      SectionHeaderRow(title: 'trip_details'.tr, showDetails: false),
      const SizedBox(height: Dimensions.paddingSizeSmall),

      SharedTripRouteWidget(pickupAddress: booking.pickupAddress ?? '', destinationAddress: booking.destinationAddress ?? ''),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      _PassengerContactCard(bookings: booking),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      _PaymentDetailsCard(booking: booking),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      if(booking.paymentStatus == AppConstants.unPaid && ((double.tryParse('${booking.paidFare}') ?? 0) > 0))...[
        ButtonWidget(
          buttonText: 'payment_received'.tr,
          radius: Dimensions.radiusExtraLarge,
          onPressed: () {
            Get.dialog(ConfirmationDialogWidget(
              icon: Images.paymentIcon,
              description: 'are_you_sure_you_got_cash_payment_from_customer'.tr,
              onYesPressed: (){
                Get.find<TripController>().paymentSubmit(
                    booking.tripId!, 'cash',
                    tripBookingId: booking.bookingId!,
                    fromParcel: false,
                    fromSharedRide: true
                ).then((response){
                  Get.find<RideController>().getRideDetails(booking.tripId!).then((_){
                    if(Get.find<RideController>().isAllSharedRidesCompleted()){
                      Get.offAll(() => const DashboardScreen());
                    }
                  });
                });
              },
            ));
          },
        ),
        const SizedBox(height: Dimensions.paddingSizeSmall),
      ]
    ]);
  }
}

class _CompletedPassengerDetailsSection extends StatelessWidget {
  final Bookings booking;
  const _CompletedPassengerDetailsSection({required this.booking});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      booking.paymentStatus == AppConstants.paid ?
      Container(
        width: Get.width,
        padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
        decoration: BoxDecoration(
          color: Theme.of(context).hintColor.withValues(alpha: 0.1)
        ),
        child: Text(
          '${'your_trip'.tr} #${booking.refId ?? ''} ${'is'.tr} ${'completed'.tr}',
          textAlign: TextAlign.center,
          style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge),
        ),
      ) :
      Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
          color: Theme.of(context).hintColor.withValues(alpha: 0.08),
        ),
        child: Column(children: [
          if(((booking.discountAmount ?? 0) + (booking.couponAmount ?? 0)) > 0)
            Container(
              margin: const EdgeInsets.all(Dimensions.paddingSizeSmall),
              padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
              ),
              child: IntrinsicHeight(
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  Column(children: [
                    Text('total_trip_cost'.tr, style: textRegular),
                    Text(
                      PriceConverter.convertPrice(context, ((booking.discountAmount ?? 0) + (booking.couponAmount ?? 0)) + (double.tryParse('${booking.paidFare}') ?? 0)),
                      style: textRobotoBold.copyWith(fontSize: Dimensions.fontSizeLarge),
                    ),
                  ]),

                  VerticalDivider(thickness: 1, color: Theme.of(context).hintColor.withValues(alpha: 0.5)),

                  Column(children: [
                    Text('admin_will_pay'.tr, style: textRegular),
                    Text(
                      PriceConverter.convertPrice(context, ((booking.discountAmount ?? 0) + (booking.couponAmount ?? 0))),
                      style: textRobotoBold.copyWith(fontSize: Dimensions.fontSizeLarge),
                    ),
                  ]),
                ]),
              ),
            ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeSmall),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(
                  ((booking.discountAmount ?? 0) + (booking.couponAmount ?? 0)) > 0 ?
                  'customer_will_pay'.tr : 'total_trip_cost'.tr, style: textBold.copyWith(fontSize: Dimensions.fontSizeLarge)
              ),
              Text(PriceConverter.convertPrice(context, double.tryParse('${booking.paidFare}') ?? 0),
                style: textRobotoBold.copyWith(color: Theme.of(context).primaryColor, fontSize: Dimensions.fontSizeOverLarge),
              ),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _TripSummaryItem(
          icon: Images.circularClockIcon,
          title: DateConverter.formatMinutesDuration(booking.actualTime),
          subTitle: 'time'.tr,
        ),
        _TripSummaryItem(
          icon: Images.twoPointerMapMarker,
          title: '${booking.actualDistance} km',
          subTitle: 'distance'.tr,
        ),
      ]),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      if(booking.rideStartTime != null || booking.rideCompleteTime != null)
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
            color: Theme.of(context).hintColor.withValues(alpha: 0.08),
          ),
          padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
          child: Column(spacing: Dimensions.paddingSizeExtraSmall, children: [
            if(booking.tripCreatedAt != null)
              Text(DateConverter.isoStringToLocalDateOnly(booking.tripCreatedAt!), style: textRegular.copyWith(
                fontSize: Dimensions.fontSizeSmall,
                color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
              )),

            IntrinsicHeight(
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                if(booking.rideStartTime != null) ...[
                  FareWidget(title: 'pickup_time'.tr, value: DateConverter.stringDateTimeToTimeOnly(booking.rideStartTime ?? '')),
                  if(booking.rideCompleteTime != null)
                    VerticalDivider(color: Theme.of(context).hintColor.withValues(alpha: 0.5)),
                ],

                if(booking.rideCompleteTime != null)
                  FareWidget(title: 'drop_off_time'.tr, value: DateConverter.stringDateTimeToTimeOnly(booking.rideCompleteTime ?? '')),
              ]),
            ),
          ]),
        ),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      SectionHeaderRow(title: 'trip_details'.tr, showDetails: false),
      const SizedBox(height: Dimensions.paddingSizeSmall),

      SharedTripRouteWidget(pickupAddress: booking.pickupAddress ?? '', destinationAddress: booking.destinationAddress ?? ''),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      _PassengerContactCard(bookings: booking),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      _PaymentDetailsCard(booking: booking),
      const SizedBox(height: Dimensions.paddingSizeLarge),

      if(booking.paymentStatus == AppConstants.unPaid && ((double.tryParse('${booking.paidFare}') ?? 0) > 0))...[
        ButtonWidget(
          buttonText: 'payment_received'.tr,
          radius: Dimensions.radiusExtraLarge,
          onPressed: () {
            Get.dialog(ConfirmationDialogWidget(
              icon: Images.paymentIcon,
              description: 'are_you_sure_you_got_cash_payment_from_customer'.tr,
              onYesPressed: (){
                Get.find<TripController>().paymentSubmit(
                    booking.tripId!, 'cash',
                    tripBookingId: booking.bookingId!,
                    fromParcel: false,
                    fromSharedRide: true
                ).then((response){
                  Get.find<RideController>().getRideDetails(booking.tripId!).then((_){
                    if(Get.find<RideController>().isAllSharedRidesCompleted()){
                      Get.offAll(() => const DashboardScreen());
                    }
                  });
                });
              },
            ));
          },
        ),
        const SizedBox(height: Dimensions.paddingSizeSmall),
      ]
    ]);
  }
}

class _TripSummaryItem extends StatelessWidget {
  final String icon;
  final String title;
  final String subTitle;
  const _TripSummaryItem({required this.icon, required this.title, required this.subTitle});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Image.asset(icon, height: Dimensions.iconSizeSmall, width: Dimensions.iconSizeSmall, color: Theme.of(context).primaryColor),
      const SizedBox(height: Dimensions.paddingSizeExtraSmall),

      Text(title, style: textBold),
      Text(subTitle, style: textRegular.copyWith(color: Theme.of(context).hintColor)),
    ]);
  }
}

class _PaymentDetailsCard extends StatelessWidget {
  final Bookings booking;
  const _PaymentDetailsCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        Dimensions.paddingSizeDefault, Dimensions.paddingSizeDefault, Dimensions.paddingSizeDefault, 0,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).hintColor.withValues(alpha: 0.2)),
        borderRadius: BorderRadius.circular(Dimensions.radiusLarge),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeDefault),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('payment_details'.tr, style: textSemiBold.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color)),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeExtraSmall),
              decoration: BoxDecoration(
                color: Theme.of(context).hintColor.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
              ),
              child: Text((booking.paymentMethod ?? '').tr, style: textRobotoMedium.copyWith(
                color: Get.isDarkMode ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color,
              )),
            ),
          ]),
        ),

        PaymentItemInfoWidget(icon: Images.farePrice, title: 'fare_price'.tr, amount: booking.distanceWiseFare?? 0),
        PaymentItemInfoWidget(icon: Images.idleHourIcon, title: 'idle_price'.tr, amount: booking.idleFee?? 0),
        PaymentItemInfoWidget(icon: Images.waitingPrice, title: 'delay_price'.tr, amount: booking.delayFee ?? 0),
        PaymentItemInfoWidget(icon: Images.idleHourIcon, title: 'cancellation_price'.tr, amount: booking.cancellationFee ?? 0),
        if((booking.discountAmount ?? 0) != 0)
          PaymentItemInfoWidget(icon: Images.coupon, title: 'discount_amount'.tr, amount: booking.discountAmount?? 0, discount: true),
        PaymentItemInfoWidget(icon: Images.coupon, title: 'coupon_amount'.tr, amount: booking.couponAmount?? 0, discount: true),
        PaymentItemInfoWidget(icon: Images.farePrice, title: 'tips'.tr, amount: booking.tips ?? 0),
        PaymentItemInfoWidget(icon: Images.farePrice, title: 'vat_tax'.tr, amount: booking.vatTax?? 0),

        Divider(color: Theme.of(context).hintColor.withValues(alpha: 0.2)),

        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('${'sub_total'.tr} (${'customer_will_pay'.tr})', style: textSemiBold.copyWith(color: Theme.of(context).primaryColor)),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall, vertical: Dimensions.paddingSizeExtraSmall),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(Dimensions.paddingSizeExtraSmall),
            ),
            child: Text(PriceConverter.convertPrice(context, double.tryParse('${booking.paidFare}') ?? 0), style: textRobotoBold.copyWith(
              color: Get.isDarkMode ? Colors.white : Theme.of(context).primaryColor,
            )),
          ),
        ]),

        Padding(
          padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeSmall),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('payment_status'.tr, style: textSemiBold.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color)),
            Text((booking.paymentStatus ?? '').tr, style: textSemiBold.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color)),
          ]),
        ),
      ]),
    );
  }
}
