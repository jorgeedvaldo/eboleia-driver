

import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/features/home/widgets/activity_card_widget.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/common_widgets/title_widget.dart';

class MyActivityListViewWidget extends StatelessWidget {
  const MyActivityListViewWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const TitleWidget(title: 'my_activity'),

      GetBuilder<ProfileController>(builder: (profileController) {
        int activeSec = 0, offlineSec = 0, drivingSec = 0, idleSec = 0;
        if(profileController.timeTrack != null){
          activeSec = (profileController.timeTrack?.totalOnline ?? 0).floor();
          drivingSec = (profileController.timeTrack?.totalDriving ?? 0).floor();
          idleSec = (profileController.timeTrack?.totalIdle ?? 0).floor();
          offlineSec = (profileController.timeTrack?.totalOffline ?? 0).floor();
        }
        return profileController.profileInfo != null ?
        // No fixed height: the cards take the height their text needs at any font size (and the same
        // height as each other), so a large system font cannot overflow them.
        SingleChildScrollView(scrollDirection: Axis.horizontal,
            child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children:  [
              MyActivityCardWidget(title: 'active',icon: Images.activeHourIcon, index: 0,value: activeSec, color: Theme.of(Get.context!).colorScheme.tertiary),
              MyActivityCardWidget(title: 'on_driving',icon: Images.onDrivingHourIcon, index: 0,value: drivingSec, color: Theme.of(Get.context!).colorScheme.secondary),
              MyActivityCardWidget(title: 'idle_time',icon: Images.idleHourIcon, index: 0,value: idleSec, color: Theme.of(Get.context!).colorScheme.tertiaryContainer),
              MyActivityCardWidget(title: 'offline',icon: Images.offlineHourIcon, index: 0,value: offlineSec, color :Theme.of(Get.context!).colorScheme.secondaryContainer),
            ]))) :
        const SizedBox();
      }),
    ]);
  }
}
