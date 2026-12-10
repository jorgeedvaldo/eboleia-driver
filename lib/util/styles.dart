import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/core/theme/app_shadows.dart';

// Text styles are kept under their historical names so every screen picks up
// Montserrat from here; the full type scale lives in `core/theme/app_typography.dart`.

const sfProLight = TextStyle(
  fontFamily: 'Montserrat',
  fontWeight: FontWeight.w400,
);

const textRegular = TextStyle(
  fontFamily: 'Montserrat',
  fontWeight: FontWeight.w400,
);

const textMedium = TextStyle(
  fontFamily: 'Montserrat',
  fontWeight: FontWeight.w500,
);

const textSemiBold = TextStyle(
  fontFamily: 'Montserrat',
  fontWeight: FontWeight.w600,
);

const textBold = TextStyle(
  fontFamily: 'Montserrat',
  fontWeight: FontWeight.w700,
);

const textHeavy = TextStyle(
  fontFamily: 'Montserrat',
  fontWeight: FontWeight.w700,
);

const textRobotoRegular = TextStyle(
  fontFamily: 'Montserrat',
  fontWeight: FontWeight.w400,
);

const textRobotoMedium = TextStyle(
  fontFamily: 'Montserrat',
  fontWeight: FontWeight.w500,
);

const textRobotoBold = TextStyle(
  fontFamily: 'Montserrat',
  fontWeight: FontWeight.w700,
);

const textRobotoBlack = TextStyle(
  fontFamily: 'Montserrat',
  fontWeight: FontWeight.w900,
);

// Getters, not variables: a top-level variable is evaluated once, so the
// shadows would keep the theme that was active at first use.
List<BoxShadow>? get searchBoxShadow => Get.isDarkMode ? null : AppShadows.card;


List<BoxShadow>? get cardShadow => Get.isDarkMode ? null : AppShadows.card;


List<BoxShadow>? get shadow => Get.isDarkMode ? [BoxShadow(
    offset: const Offset(0,3),
    color: Colors.black.withValues(alpha: 0.3), blurRadius: 1, spreadRadius: 2)] : AppShadows.card;
