import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/extension_helper.dart';
import 'package:ride_sharing_user_app/common_widgets/button_widget.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';
import 'package:shimmer/shimmer.dart';

/// Placeholder cards shown while a list has not loaded yet (instead of an "empty" state).
class ListShimmerWidget extends StatelessWidget {
  final int itemCount;
  final double itemHeight;
  const ListShimmerWidget({super.key, this.itemCount = 3, this.itemHeight = 180});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
      itemCount: itemCount,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault, vertical: Dimensions.paddingSizeExtraSmall),
        child: Shimmer.fromColors(
          baseColor: context.customThemeColors.shimmerBaseColor,
          highlightColor: context.customThemeColors.shimmerHighlightColor,
          child: Container(
            height: itemHeight,
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(Dimensions.paddingSizeDefault),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown when a list failed to load (instead of an "empty" state).
class ListLoadErrorWidget extends StatelessWidget {
  final VoidCallback onRetry;
  const ListLoadErrorWidget({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Dimensions.paddingSizeLarge),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
            'failed_to_load_data'.tr,
            style: textRegular.copyWith(color: Theme.of(context).hintColor, fontSize: Dimensions.fontSizeLarge),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Dimensions.paddingSizeDefault),

          ButtonWidget(width: 160, buttonText: 'retry'.tr, onPressed: onRetry),
        ]),
      ),
    );
  }
}
