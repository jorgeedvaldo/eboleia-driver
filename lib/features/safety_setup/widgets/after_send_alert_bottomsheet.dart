import 'package:material_ui/material_ui.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/image_widget.dart';
import 'package:ride_sharing_user_app/features/safety_setup/domain/models/customer_alert_details.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/safety_setup/controllers/safety_alert_controller.dart';
import 'package:ride_sharing_user_app/features/safety_setup/widgets/other_emergency_number_widget.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target_widget.dart';

class AfterSendAlertBottomSheet extends StatefulWidget {
  const AfterSendAlertBottomSheet({super.key});

  @override
  State<AfterSendAlertBottomSheet> createState() => _AfterSendAlertBottomSheetState();
}

class _AfterSendAlertBottomSheetState extends State<AfterSendAlertBottomSheet> {

  @override
  void initState() {
    Get.find<SafetyAlertController>().getSafetyAlertDetails(Get.find<RideController>().tripDetail?.id ?? Get.find<RideController>().ongoingTrip?[0].id ?? '');
    super.initState();
  }


  @override
  Widget build(BuildContext context) {
    final rideController = Get.find<RideController>();
    final bool isSharedRide = (rideController.tripDetail?.type ?? rideController.ongoingTrip?.firstOrNull?.type) == AppConstants.sharedRequest;

    return GetBuilder<SafetyAlertController>(builder: (safetyAlertController){

      return Flexible(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeSmall),
          child: Column(spacing: Dimensions.paddingSizeSmall,mainAxisSize: MainAxisSize.min, children: [
            Text(
              isSharedRide ? 'safety_alert_details'.tr : 'safety_alert_reason'.tr,
              style:textSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge),
            ),

            if(safetyAlertController.driverSafetyDetails?.data?.comment != null)
              Container(width: Get.width,
                padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
                decoration: BoxDecoration(
                    color: Theme.of(context).hintColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall)
                ),
                child: Text(
                  '${safetyAlertController.driverSafetyDetails?.data?.comment}',
                  style: textSemiBold.copyWith(fontSize: Dimensions.fontSizeLarge),textAlign: TextAlign.center,
                ),
              ),

            Flexible(
              child: ListView.separated(
                itemCount: safetyAlertController.driverSafetyDetails?.data?.reason?.length ?? 0,
                shrinkWrap: true,
                itemBuilder: (context,index){
                  return Container(
                    padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
                    decoration: BoxDecoration(
                        color: Theme.of(context).hintColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(Dimensions.paddingSizeSmall)
                    ),
                    child: Text('${safetyAlertController.driverSafetyDetails?.data?.reason?[index]}',
                      style: textMedium.copyWith(fontSize: Dimensions.fontSizeDefault),
                      textAlign: TextAlign.center,
                    ),
                  );
                },
                separatorBuilder: (context,index){
                  return const SizedBox(height: Dimensions.paddingSizeExtraSmall);
                },
              ),
            ),

            if(isSharedRide && (safetyAlertController.driverSafetyDetails?.data?.reportedAgainst?.isNotEmpty ?? false))
              _ReportedAgainstWidget(reportedAgainst: safetyAlertController.driverSafetyDetails!.data!.reportedAgainst!),

            Text(
              safetyAlertController.driverSafetyDetails?.data?.status != 'solved' ?
              'until_wow_you_cannot_your_safety'.tr :
              'your_safety_issue_solved'.tr,
              textAlign: TextAlign.center,
              style: textRegular.copyWith(
                  color: Theme.of(context).textTheme.bodyMedium!.color!.withValues(alpha: 0.7),
                  fontSize: Dimensions.fontSizeSmall
              ),
            ),

            if(safetyAlertController.driverSafetyDetails?.data?.status != 'solved')
              safetyAlertController.isLoading ?
              SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0) :
              ButtonWidget(
                buttonText: 'make_as_solved'.tr,
                onPressed: ()=> safetyAlertController.marAsSolveSafetyAlert(),
              ),

            if(safetyAlertController.driverSafetyDetails?.data?.status != 'solved')
              safetyAlertController.isStoring ?
              SpinKitCircle(color: Theme.of(context).primaryColor, size: 40.0) :
              ButtonWidget(
                buttonText: 'resend_alert'.tr,
                textColor: Theme.of(context).textTheme.bodyMedium!.color,
                onPressed: ()=> safetyAlertController.resendSafetyAlert(),
                backgroundColor: Theme.of(context).cardColor,
                borderColor: Theme.of(context).primaryColor,
                showBorder: true,
              ),

            if(Get.find<SplashController>().config?.safetyFeatureEmergencyGovtNumber != null)
              InkWell(
                onTap: ()=> launchUrl(Uri.parse("tel: ${Get.find<SplashController>().config?.safetyFeatureEmergencyGovtNumber}")),
                child: Row(mainAxisSize:MainAxisSize.min, spacing: Dimensions.paddingSizeExtraSmall, children: [
                  Image.asset(Images.customerCall,height: 18,width: 18,color: Theme.of(context).colorScheme.surfaceContainer),

                  Text(
                    '${'call'.tr} (${Get.find<SplashController>().config?.safetyFeatureEmergencyGovtNumber})',
                    style: textRegular.copyWith(
                      color: Theme.of(context).colorScheme.surfaceContainer,
                    ),
                  ),
                ]),
              ),

            GetBuilder<SafetyAlertController>(builder: (safetyAlertController){
              return safetyAlertController.otherEmergencyNumberModel?.data != null && (safetyAlertController.otherEmergencyNumberModel?.data?.isNotEmpty ?? false) ?
              InkWell(
                onTap:(){
                  Get.back();
                  Get.bottomSheet(
                    isScrollControlled: true,
                    Padding(
                      padding: EdgeInsets.all(Dimensions.paddingSizeSmall),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Align(
                          alignment: AlignmentDirectional.topEnd,
                          child: IconTapTargetWidget(
                            label: 'close'.tr,
                            onTap: () => Get.back(),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context).hintColor.withValues(alpha:0.2),
                                borderRadius: BorderRadius.circular(50),
                              ),
                              padding: const EdgeInsets.all(Dimensions.paddingSizeExtraSmall),
                              child: Image.asset(Images.crossIcon,height: 10,width: 10,color: Get.isDarkMode ? Colors.white : null),
                            ),
                          ),
                        ),

                        const  OtherEmergencyNumberWidget()
                      ]),
                    ),
                    backgroundColor: Theme.of(Get.context!).cardColor,isDismissible: false,
                  );
                },
                child: Text(
                  'other_emergency_numbers'.tr,
                  style: textRegular.copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: Theme.of(context).colorScheme.surfaceContainer,
                    color: Theme.of(context).colorScheme.surfaceContainer,
                  ),
                ),
              ) :
              const SizedBox();
            }),
          ]),
        ),
      );
    });
  }
}

class _ReportedAgainstWidget extends StatelessWidget {
  final List<ReportedAgainst> reportedAgainst;
  const _ReportedAgainstWidget({required this.reportedAgainst});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: Dimensions.paddingSizeSmall, children: [
      Text('against_to'.tr, style: textMedium.copyWith(
        fontSize: Dimensions.fontSizeDefault,
        color: Theme.of(context).textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
      )),

      Container(
        width: Get.width,
        padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
          border: Border.all(color: Theme.of(context).hintColor.withValues(alpha: 0.1)),
        ),
        child: Column(children: [
          for(int i = 0; i < reportedAgainst.length; i++)...[
            if(i != 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSize),
                child: Divider(height: 1, thickness: 1, color: Theme.of(context).hintColor.withValues(alpha: 0.1)),
              ),

            Row(spacing: Dimensions.paddingSizeSmall, children: [
              ImageWidget(
                width: 36, height: 36, radius: 19,
                image: reportedAgainst[i].profileImage != null ? '${reportedAgainst[i].profileImage}' : '',
              ),

              Expanded(child: Text(reportedAgainst[i].name ?? '',
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: textMedium.copyWith(fontSize: Dimensions.fontSizeLarge),
              )),

              Text((reportedAgainst[i].userType ?? 'passenger').tr,
                style: textRegular.copyWith(
                  fontSize: Dimensions.fontSizeSmall,
                  color: Theme.of(context).hintColor,
                ),
              ),
            ]),
          ],
        ]),
      ),
    ]);
  }
}
