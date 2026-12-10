import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/common_widgets/custom_asset_image_widget.dart';
import 'package:ride_sharing_user_app/common_widgets/zoom_drawer_context_widget.dart';
import 'package:ride_sharing_user_app/features/profile/screens/profile_menu_screen.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/features/wallet/controllers/wallet_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/images.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:ride_sharing_user_app/features/dashboard/controllers/bottom_menu_controller.dart';
import 'package:ride_sharing_user_app/features/dashboard/domain/models/navigation_model.dart';
import 'package:ride_sharing_user_app/features/home/screens/home_screen.dart';
import 'package:ride_sharing_user_app/features/notification/screens/notification_screen.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/trip/screens/trip_screen.dart';
import 'package:ride_sharing_user_app/features/wallet/screens/wallet_screen.dart';



class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final PageStorageBucket bucket = PageStorageBucket();
  /// Tabs that have been opened at least once; they stay mounted (IndexedStack) so
  /// returning to them doesn't re-run their initState data loading.
  final Set<int> _loadedTabs = {};

  @override
  Widget build(BuildContext context) {
    Get.find<RideController>().updateRoute(true);
    final List<NavigationModel> item = [
      NavigationModel(name: 'home'.tr, activeIcon: Images.homeActive, inactiveIcon: Images.homeOutline, screen: const HomeScreen()),
      NavigationModel(name: 'activity'.tr, activeIcon: Images.activityActive, inactiveIcon: Images.activityOutline, screen: const TripHistoryScreen()),
      NavigationModel(name: 'notification'.tr, activeIcon: Images.notificationActive, inactiveIcon: Images.notificationOutline, screen: const NotificationScreen()),
      NavigationModel(name: 'wallet'.tr, activeIcon: Images.moneyActive, inactiveIcon: Images.moneyOutline, screen: const WalletScreen()),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (res, val) async {
        if (Get.find<BottomMenuController>().currentTab != 0) {
          if(Get.find<ProfileController>().toggle){
            Get.find<ProfileController>().toggleDrawer();
            Get.find<BottomMenuController>().setTabIndex(0);
          }else{
            if(Get.find<BottomMenuController>().currentTab == 3){
              if(Get.find<WalletController>().walletTypeIndex == 0){
                Get.find<BottomMenuController>().setTabIndex(0);
              }else{
                Get.find<WalletController>().moveToPreviousProfileType();
              }
            }else{
              Get.find<BottomMenuController>().setTabIndex(0);
            }
          }
          return;
        } else {
          if(Get.find<ProfileController>().toggle){
            Get.find<ProfileController>().toggleDrawer();
          }else{
            Get.find<BottomMenuController>().exitApp();
          }
          return;
        }
      },
      child: GetBuilder<BottomMenuController>(builder: (menuController) {
        _loadedTabs.add(menuController.currentTab);
        return SafeArea(
          top: false,
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            body: Stack(children: [
              PageStorage(bucket: bucket, child: GetBuilder<ProfileController>(
                // A single drawer around the tab stack, so the shared zoomDrawerController stays bound to the visible drawer.
                builder: (profileController) => ZoomDrawer(
                  controller: profileController.zoomDrawerController,
                  menuScreen: const ProfileMenuScreen(),
                  mainScreen: IndexedStack(
                    index: menuController.currentTab,
                    children: [
                      for(int index = 0; index < item.length; index++)
                        _loadedTabs.contains(index) ? item[index].screen : const SizedBox(),
                    ],
                  ),
                  borderRadius: 24.0,
                  isRtl: !Get.find<LocalizationController>().isLtr,
                  angle: -5.0,
                  menuBackgroundColor: Theme.of(context).primaryColor,
                  slideWidth: MediaQuery.of(context).size.width * 0.85,
                  mainScreenScale: .4,
                  mainScreenTapClose: true,
                ),
              )),
              Positioned(child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                  child: Container(height: 65,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: Theme.of(context).primaryColor,
                      boxShadow: [BoxShadow(offset: const Offset(0,4), blurRadius: 3, color: Colors.black.withValues(alpha: 0.3))],
                    ),
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: generateBottomNavigationItems(menuController, item)),
                  ),
                ),
              ))
            ]),
          ),
        );
      }),
    );
  }

  List<Widget> generateBottomNavigationItems(BottomMenuController menuController, List<NavigationModel> item) {
    List<Widget> items = [];
    for(int index = 0; index < item.length; index++) {
      items.add(Expanded(child: CustomMenuItem(
        isSelected: menuController.currentTab == index,
        name: item[index].name,
        activeIcon: item[index].activeIcon,
        inActiveIcon: item[index].inactiveIcon,
        onTap: () => menuController.setTabIndex(index),
      )));
    }
    return items;
  }
}

class CustomMenuItem extends StatelessWidget {
  final bool isSelected;
  final String name;
  final String activeIcon;
  final String inActiveIcon;
  final VoidCallback onTap;

  const CustomMenuItem({
    super.key, required this.isSelected,
    required this.name, required this.activeIcon,
    required this.inActiveIcon, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: SizedBox(
          width: isSelected ? 90 : 50,
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min, children: [
            CustomAssetImageWidget(
              isSelected ? activeIcon : inActiveIcon,
              width: Dimensions.menuIconSize, height: Dimensions.menuIconSize,
              color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.5),
            ),

            isSelected ?
            Text(
              name.tr, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: textRegular.copyWith(color: Colors.white, fontSize: Dimensions.fontSizeExtraSmall),
            ) :
            const SizedBox(),
          ]
          ),
        ),
      ),
    );
  }
}