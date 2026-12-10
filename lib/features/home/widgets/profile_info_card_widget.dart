import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:just_the_tooltip/just_the_tooltip.dart';
import 'package:ride_sharing_user_app/common_widgets/confirmation_bottomsheet_widget.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/home_screen_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/image_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/loader_widget.dart';
import 'package:ride_sharing_user_app/core/constants/app_assets.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';
import 'package:ride_sharing_user_app/core/widgets/app_availability_switch.dart';
import 'package:ride_sharing_user_app/core/widgets/app_card.dart';
import 'package:ride_sharing_user_app/core/widgets/app_icon.dart';
import 'package:ride_sharing_user_app/core/widgets/app_status_badge.dart';

class ProfileStatusCardWidget extends StatefulWidget {
  final ProfileController profileController;
  const ProfileStatusCardWidget({super.key, required this.profileController});

  @override
  State<ProfileStatusCardWidget> createState() => _ProfileStatusCardWidgetState();
}

class _ProfileStatusCardWidgetState extends State<ProfileStatusCardWidget> {
  JustTheController tooltipController = JustTheController();
  JustTheController faceTooltipController = JustTheController();
  @override
  void initState() {
    WidgetsFlutterBinding.ensureInitialized().addPostFrameCallback((_){
      if(widget.profileController.isCashInHandHoldAccount){
        tooltipController.showTooltip();
      }
      if(widget.profileController.profileInfo?.isVerified ?? false){
        faceTooltipController.showTooltip();
      }
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final profileInfo = widget.profileController.profileInfo;
    if (profileInfo == null || profileInfo.firstName == null) return const SizedBox();
    final bool isOnline = widget.profileController.isOnline == "1";
    final bool isVerified = profileInfo.isVerified ?? false;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
      child: AppCard(
        tone: AppCardTone.floating,
        padding: const EdgeInsets.all(Dimensions.paddingSize),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Stack(clipBehavior: Clip.none, children: [
              ClipOval(child: ImageWidget(width: 48, height: 48,
                image: '${Get.find<SplashController>().config!.imageBaseUrl!.profileImage}/${profileInfo.profileImage}',
              )),
              PositionedDirectional(end: -2, bottom: -2,
                child: AppAvailabilityIndicator(isOnline: isOnline, onlineLabel: '', offlineLabel: ''),
              ),
            ]),
            const SizedBox(width: Dimensions.paddingSize),

            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('greeting_hello'.tr, style: AppTypography.caption.copyWith(color: Theme.of(context).hintColor)),
              Row(children: [
                Flexible(
                  child: Text(
                    '${profileInfo.firstName ?? ''} ${profileInfo.lastName ?? ''}'.trim(),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: AppTypography.subtitle.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color),
                  ),
                ),
                const SizedBox(width: Dimensions.paddingSizeExtraSmall),

                if(widget.profileController.isCashInHandHoldAccount)...[
                  JustTheTooltip(
                    backgroundColor: AppColors.secondary,
                    controller: tooltipController,
                    preferredDirection: AxisDirection.down,
                    tailLength: 10,
                    tailBaseWidth: 20,
                    content: Container(
                      padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                      child: Text('on_hold'.tr, style: textRegular.copyWith(color: Colors.white, fontSize: Dimensions.fontSizeDefault)),
                    ),
                    child: Container(
                      decoration: BoxDecoration(shape: BoxShape.circle, color: Theme.of(context).colorScheme.error),
                      padding: const EdgeInsets.all(Dimensions.paddingSizeThree),
                      child: Icon(Icons.block, color: Theme.of(context).cardColor, size: Dimensions.paddingSizeSmall),
                    ),
                  ),
                  const SizedBox(width: Dimensions.paddingSizeExtraSmall)
                ],

                JustTheTooltip(
                  backgroundColor: AppColors.secondary,
                  controller: faceTooltipController,
                  preferredDirection: AxisDirection.down,
                  tailLength: 10,
                  tailBaseWidth: 20,
                  content: Container(
                    padding: const EdgeInsets.all(Dimensions.paddingSizeSmall),
                    child: Text(isVerified ? 'verified'.tr : 'unverified'.tr,
                      style: textRegular.copyWith(color: Colors.white, fontSize: Dimensions.fontSizeDefault),
                    ),
                  ),
                  child: AppIcon(isVerified ? AppIcons.shieldCheck : AppIcons.warning,
                    color: isVerified ? AppColors.success : AppColors.warning, dimension: 16,
                    semanticLabel: isVerified ? 'verified'.tr : 'unverified'.tr,
                  ),
                ),
              ]),

              if((Get.find<SplashController>().config!.levelStatus ?? false) && profileInfo.level?.name != null) ...[
                const SizedBox(height: Dimensions.paddingSizeExtraSmall),
                AppStatusBadge(label: profileInfo.level!.name!, status: AppStatus.brand, showDot: false),
              ],
            ])),
          ]),
          const SizedBox(height: Dimensions.paddingSize),

          // Availability: the most visible control of the home screen.
          AppAvailabilitySwitch(
            isOnline: isOnline,
            onChanged: _onToggle,
            onlineTitle: 'you_are_online'.tr,
            offlineTitle: 'you_are_offline'.tr,
            onlineSubtitle: 'online_receiving_trips_hint'.tr,
            offlineSubtitle: 'offline_go_online_hint'.tr,
          ),
        ]),
      ),
    );
  }

  Future<void> _onToggle(bool val) async {
    int ridingCount = Get.find<RideController>().ongoingRideList?.length ?? 0;
    int parcelCount = Get.find<RideController>().parcelListModel?.totalSize ?? 0;
    if((ridingCount + parcelCount) > 0){
      showCustomSnackBar('sorry_you_canot_go_offline'.tr);
    }else{
      if(widget.profileController.isOnline == "1"){
        Get.bottomSheet(ConfirmationBottomsheetWidget(
          iconColor: Theme.of(context).cardColor,
          title: 'do_you_want_to_turn_off_the_status'.tr,
          description: 'if_you_turn_off_the_status_you_wouldnot_get_any_trips'.tr,
          icon: Images.errorMessageIcon,
          onYesPressed: () async{
            Get.back();
            Get.dialog(const LoaderWidget(), barrierDismissible: false);
            await widget.profileController.profileOnlineOffline(val).then((value){
              widget.profileController.getDailyLog();
              if(value.statusCode == 200){
                Get.back();
              }
            });
          },
          onNoPressed: ()=> Get.back(),
        ));

      }else{
        Get.dialog(const LoaderWidget(), barrierDismissible: false);
        await widget.profileController.profileOnlineOffline(val).then((value){
          if(value.statusCode == 200){
            widget.profileController.getDailyLog();
            Get.back();
            if(widget.profileController.isOnline == "1"){
              widget.profileController.startLocationRecordIfNotRunning();
            }
            if((Get.find<SplashController>().config?.chooseVerificationWhenToTrigger == "before_going_online") && (Get.find<SplashController>().config?.verifyDriverIdentity ?? false)){
                HomeScreenHelper().faceVerificationSheet();
            }

          }
        });
      }
    }
  }
}
