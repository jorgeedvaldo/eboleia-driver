import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:ride_sharing_user_app/helper/responsive_helper.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/core/constants/app_assets.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';
import 'package:ride_sharing_user_app/core/widgets/app_icon.dart';
import 'package:ride_sharing_user_app/common_widgets/icon_tap_target_widget.dart';

class AppBarWidget extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool showBackButton;
  final Function()? onBackPressed;
  final Function()? onTap;
  final bool regularAppbar;
  const AppBarWidget({super.key, required this.title, this.showBackButton = true, this.onBackPressed, this.onTap,  this.regularAppbar = false});

  /// Height of the (non-regular) app bar. The native heights include the phone's status bar;
  /// in a browser the status bar is outside the page (and GetPlatform.isIOS/isAndroid are
  /// still true on phones), so the web uses the real top inset instead.
  static double heightOf(BuildContext context) => kIsWeb
      ? MediaQuery.paddingOf(context).top + kToolbarHeight + 40
      : (GetPlatform.isAndroid ? 120 : 150);

  /// Top of the type chips that sit across the bottom edge of the app bar.
  static double floatingTabsTop(BuildContext context, {required double tabHeight}) => kIsWeb
      ? heightOf(context) - tabHeight * 0.7
      : Get.height * (GetPlatform.isIOS ? ResponsiveHelper.isTab ? 0.10 : 0.14 : 0.11);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: regularAppbar ? 100 : heightOf(context),
      color: Theme.of(context).cardColor,
      child: AppBar(
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTypography.subtitle.copyWith(
          color: Theme.of(context).textTheme.bodyMedium?.color,
        )),
        centerTitle: true,
        leading: showBackButton ? IconButton(tooltip: 'back'.tr,
          icon: const AppIcon(AppIcons.back),
          onPressed: () => onBackPressed != null ? onBackPressed!() : Navigator.canPop(context) ? Navigator.pop(context) :  Get.offAll(() => const DashboardScreen()),
        ) :
        SizedBox(
          width: Dimensions.iconSizeMedium,
          child: IconTapTargetWidget(
            label: 'menu'.tr,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
              child: AppIcon(AppIcons.menu, dimension: Dimensions.iconSizeMedium),
            ),
          ),
        ),
        backgroundColor: Theme.of(context).cardColor,
        elevation: 0,
      ),
    );
  }

  @override
  Size get preferredSize =>  Size(Dimensions.webMaxWidth, GetPlatform.isAndroid? Dimensions.androidAppBarHeight : Dimensions.appBarHeight);
}