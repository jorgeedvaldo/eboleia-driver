import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/constants/app_assets.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/widgets/app_card.dart';
import 'package:ride_sharing_user_app/features/dashboard/controllers/bottom_menu_controller.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/helper/price_converter.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';

/// Home summary of the driver's money, built only from the profile data the
/// backend already returns (wallet balance, total earnings, rating). Values
/// are formatted with the app's currency settings (`PriceConverter`).
class HomeEarningsSummaryWidget extends StatelessWidget {
  const HomeEarningsSummaryWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ProfileController>(builder: (profileController) {
      final profileInfo = profileController.profileInfo;
      if (profileInfo == null) return const SizedBox();
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
        child: Column(children: [
          AppBalanceCard(
            icon: AppIcons.wallet,
            title: 'wallet_balance'.tr,
            amount: PriceConverter.convertPrice(context, profileInfo.wallet?.walletBalance ?? 0),
            action: IconButton(
              tooltip: 'wallet'.tr,
              onPressed: () => Get.find<BottomMenuController>().setTabIndex(3),
              icon: const Icon(Icons.chevron_right_rounded, color: AppColors.white),
            ),
          ),
          const SizedBox(height: Dimensions.paddingSizeSmall),
          IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
                child: AppStatCard(
              icon: AppIcons.earnings,
              label: 'total_earning'.tr,
              value: PriceConverter.convertPrice(context, profileInfo.totalEarning ?? 0),
            )),
            const SizedBox(width: Dimensions.paddingSizeSmall),
            Expanded(
                child: AppStatCard(
              icon: AppIcons.review,
              accent: AppColors.warning,
              label: '${'avg_rating'.tr} · ${profileInfo.reviewCount ?? 0} ${'review'.tr}',
              value: (profileInfo.avgRatting ?? 0).toStringAsFixed(1),
            )),
          ])),
        ]),
      );
    });
  }
}
