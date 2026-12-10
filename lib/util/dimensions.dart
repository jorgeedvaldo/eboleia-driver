import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/localization/localization_controller.dart';

/// Spacing, size and font tokens.
///
/// Aligned with the eBoleia Motorista design system (`lib/core/theme`):
/// spacing on a 4/8 grid, radii 8/12/16/24.
///
/// Width- and locale-dependent values are getters, so they follow the current
/// window size, locale and text scale instead of being frozen at first use.
///
/// Naming follows the rider app: `paddingSizeExtremeLarge` is 30 and
/// `paddingSizeOverLarge` is 50 (the driver app used to call these
/// `paddingSizeOverLarge` and `paddingSizeOver`).
class Dimensions {
  /// Wide (tablet/desktop) layouts get fonts 4 px larger.
  static bool get _isWideScreen => Get.width >= 1300;

  static double get fontSizeExtraSmall => _isWideScreen ? 14 : 10;
  static double get fontSizeSmall => _isWideScreen ? 16 : 12;
  static double get fontSizeDefault => _isWideScreen ? 18 : 14;
  static double get fontSizeLarge => _isWideScreen ? 20 : 16;
  static double get fontSizeExtraLarge => _isWideScreen ? 22 : 18;
  static double get fontSizeOverLarge => _isWideScreen ? 28 : 24;
  static const double fontSizeTwenty = 20;

  /// The text scale the app currently renders with (the system setting,
  /// clamped to 1.0-1.3 in `main.dart`). Does not register a rebuild dependency.
  static double get textScaleFactor {
    final BuildContext? context = Get.context;
    final MediaQuery? mediaQuery = context?.getInheritedWidgetOfExactType<MediaQuery>();
    if (mediaQuery == null) return 1;
    return mediaQuery.data.textScaler.scale(fontSizeDefault) / fontSizeDefault;
  }

  /// [height] grown with the text scale, for fixed-height boxes that hold text.
  static double scaled(double height) => height * (textScaleFactor < 1 ? 1 : textScaleFactor);

  @Deprecated('Use paddingSizeThree')
  static const double paddingSizeTiny = 4.0;
  static const double paddingSizeThree = 4.0;
  static const double paddingSizeExtraSmall = 4.0;
  static const double paddingSizeSeven = 8.0;
  static const double paddingSizeSmall = 8.0;
  static const double paddingSize = 12.0;
  static const double paddingSizeDefault = 16.0;
  static const double paddingSizeLarge = 20.0;
  static const double paddingSizeExtraLarge = 24.0;
  static const double paddingSizeSignUp = 36.0;
  static const double paddingSizeExtremeLarge = 32.0;
  static const double paddingSizeOverLarge = 48.0;
  @Deprecated('Use paddingSizeOverLarge')
  static const double paddingSizeOver = 48.0;
  static double get splashLogoWidth => Get.width <= 400 ? 120 : 150.0;

  static const double radiusSmall = 8.0;
  static const double radiusDefault = 12.0;
  static const double radiusLarge = 16.0;
  static const double radiusExtraLarge = 24.0;

  static const double webMaxWidth = 1170;
  static const double identityImageWidth = 130;
  static const double identityImageHeight = 80;
  static const double menuIconSize = 25;
  static const double appBarHeight = 250;
  static const double androidAppBarHeight = 200;

  static const double iconSizeSmall = 16;
  static const double iconSizeMedium = 20;
  static const double rewardImageSize = 70;
  static const double rewardImageSizeOfferPage = 150;
  static const double customerReactionSize = 100;
  static const double iconSizeLarge = 24;
  static const double iconSizeExtraLarge = 32;
  static const double iconSizeOnline = 100;
  static const double iconSizeOffline = 50;
  static const double iconSizeDoubleExtraLarge = 40;
  static const double iconSizeDialog = 60;
  static const double roadArrowHeight = 50;
  static const double weatherIconSize = 60;
  static const double dropDownWidth = 140;
  static const double compassPadding = 50;
  static const double topSpace = 100;
  static const double topBelowSpace = 40;


  static const double orderStatusIconHeight = 70;
  /// Height of the horizontal tab/chip bars; taller for Arabic glyphs and larger text.
  static double get headerCardHeight => scaled(Get.find<LocalizationController>().isLtr ? 45 : 53);

  /// Inner padding of content cards (trip, notification, review, income cards).
  static const EdgeInsets cardPadding = EdgeInsets.all(paddingSizeDefault);

  /// Outer padding of a row in a vertical list of cards (history, points, transactions).
  static const EdgeInsets listItemPadding = EdgeInsets.fromLTRB(paddingSizeDefault, 0, paddingSizeDefault, paddingSizeDefault);

  /// Minimum height of any tappable button (Material guideline).
  static const double minTapTarget = 48;

  /// Height of the primary driving-time actions (accept/decline, OTP, trip status).
  static const double driverActionButtonHeight = 56;

}
