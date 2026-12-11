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

  @override
  Widget build(BuildContext context) {
    return Container(
      height: regularAppbar ? 100 : GetPlatform.isAndroid ? 120 : 150,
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