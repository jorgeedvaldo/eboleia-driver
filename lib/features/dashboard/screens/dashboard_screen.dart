import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/core/constants/app_assets.dart';
import 'package:ride_sharing_user_app/core/widgets/app_bottom_navigation.dart';
import 'package:ride_sharing_user_app/common_widgets/zoom_drawer_context_widget.dart';
import 'package:ride_sharing_user_app/features/profile/screens/profile_menu_screen.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';
import 'package:ride_sharing_user_app/features/wallet/controllers/wallet_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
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
      NavigationModel(name: 'home'.tr, activeIcon: AppIcons.home, inactiveIcon: AppIcons.home, screen: const HomeScreen()),
      NavigationModel(name: 'activity'.tr, activeIcon: AppIcons.activity, inactiveIcon: AppIcons.activity, screen: const TripHistoryScreen()),
      NavigationModel(name: 'notification'.tr, activeIcon: AppIcons.notification, inactiveIcon: AppIcons.notification, screen: const NotificationScreen()),
      NavigationModel(name: 'wallet'.tr, activeIcon: AppIcons.wallet, inactiveIcon: AppIcons.wallet, screen: const WalletScreen()),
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
                  menuBackgroundColor: Get.isDarkMode ? AppColors.darkSurface : AppColors.secondary,
                  slideWidth: MediaQuery.of(context).size.width * 0.85,
                  mainScreenScale: .4,
                  mainScreenTapClose: true,
                ),
              )),
              Positioned(child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
                  child: AppBottomNavigation(
                    currentIndex: menuController.currentTab,
                    onTap: menuController.setTabIndex,
                    items: [
                      for (final NavigationModel navigation in item)
                        AppBottomNavigationItem(label: navigation.name, icon: navigation.activeIcon),
                    ],
                  ),
                ),
              ))
            ]),
          ),
        );
      }),
    );
  }
}
