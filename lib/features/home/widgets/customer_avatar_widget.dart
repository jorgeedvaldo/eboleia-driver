import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:ride_sharing_user_app/common_widgets/image_widget.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';

class CustomerAvatarWidget extends StatelessWidget {
  final String? profileImage;
  const CustomerAvatarWidget({super.key, this.profileImage});

  static const double _imageSize = 50;
  static const double _ringRadius = 28;

  @override
  Widget build(BuildContext context) {
    final bool isLtr = Get.find<LocalizationController>().isLtr;
    final String imageBaseUrl = Get.find<SplashController>().config!.imageBaseUrl!.profileImageCustomer ?? '';
    final String imageUrl = profileImage != null ? '$imageBaseUrl/$profileImage' : '';

    return Stack(children: [
      // Decorative progress ring, nudged so it sits around the avatar
      Transform.translate(
        offset: Offset(isLtr ? -3 : 3, -3),
        child: CircularPercentIndicator(
          radius: _ringRadius,
          percent: 0.75,
          lineWidth: 1,
          backgroundColor: Colors.transparent,
          progressColor: Theme.of(context).primaryColor,
        ),
      ),

      ClipRRect(
        borderRadius: BorderRadius.circular(100),
        child: ImageWidget(width: _imageSize, height: _imageSize, image: imageUrl),
      ),
    ]);
  }
}
