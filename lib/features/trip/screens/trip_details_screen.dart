import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/custom_pop_scope_widget.dart';
import 'package:ride_sharing_user_app/features/safety_setup/controllers/safety_alert_controller.dart';
import 'package:ride_sharing_user_app/features/safety_setup/widgets/safety_alert_bottomsheet_widget.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/shared_trip_details_widget.dart';
import 'package:ride_sharing_user_app/features/trip/widgets/trip_details_content_widget.dart';
import 'package:ride_sharing_user_app/helper/date_converter.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/loader_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target_widget.dart';

class TripDetailsScreen extends StatefulWidget {
  final String tripId;
  const TripDetailsScreen({super.key, required this.tripId});

  @override
  State<TripDetailsScreen> createState() => _TripDetailsScreenState();
}

class _TripDetailsScreenState extends State<TripDetailsScreen> {


  @override
  void initState() {
    Get.find<RideController>().getRideDetails(widget.tripId);
    super.initState();
  }


  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: CustomPopScopeWidget(
        child: Scaffold(
          body: GetBuilder<RideController>(builder: (rideController) {
            return _hasTripLoaded(rideController) ?
            rideController.tripDetail?.type == AppConstants.sharedRequest ?
            SharedTripDetailsWidget(rideController: rideController, tripId: widget.tripId) :
            TripDetailsContentWidget(rideController: rideController, tripId: widget.tripId) :
            const LoaderWidget();
          }),
          floatingActionButton: GetBuilder<RideController>(builder: (rideController) {
            return _showSafetyFeature(rideController) ?
            IconTapTargetWidget(
              label: 'safety_alert'.tr,
              onTap: (){
                Get.find<SafetyAlertController>().updateSafetyAlertState(SafetyAlertState.initialState);
                Get.bottomSheet(
                  isScrollControlled: true,
                  const SafetyAlertBottomSheetWidget(fromTripDetailsScreen: true),
                  backgroundColor: Theme.of(context).cardColor,isDismissible: false,
                );
              },
              child: Image.asset(Images.safelyShieldIcon3,height: 40,width: 40),
            ) :
            const SizedBox();
          }),
        )
      ),
    );
  }

  /// Spinner only until this trip's details are there; background re-fetches of the same trip keep the content.
  bool _hasTripLoaded(RideController rideController) => rideController.tripDetail != null &&
      !(rideController.isDetailsLoading && rideController.tripDetail?.id != widget.tripId);

  bool _showSafetyFeature(RideController rideController){
    if(_hasTripLoaded(rideController) && rideController.tripDetail?.bookings?[0].rideCompleteTime != null){
      int time = DateTime.now().difference(DateConverter.dateTimeStringToDate(rideController.tripDetail!.bookings![0].rideCompleteTime!)).inSeconds;
      int activeTime = (Get.find<SplashController>().config?.afterTripCompleteSafetyFeatureSetTime ?? 0);

      return (Get.find<SplashController>().config?.afterTripCompleteSafetyFeatureActiveStatus ?? false) && rideController.tripDetail?.currentStatus ==  "completed" &&
          rideController.tripDetail?.type != "parcel" && activeTime > time && rideController.tripDetail?.bookings?[0].driverSafetyAlert == null ? true : false;
    }else{
      return false;
    }
  }

}

class SummeryItem extends StatelessWidget {
  final String title;
  final String subTitle;
  const SummeryItem({super.key, required this.title, required this.subTitle});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      const Icon(Icons.check_circle,size: Dimensions.iconSizeSmall, color: Colors.green),

      Padding(padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
        child: Text(title, style: textMedium.copyWith(color: Theme.of(context).primaryColor)),
      ),
      Text(subTitle, style: textRegular.copyWith(color: Theme.of(context).hintColor)),

    ]);
  }
}


