import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart';

/// Sits in [GetMaterialApp.builder], above the Navigator.
///
/// GetMaterialApp is built on the legacy `flutter/material` MaterialApp, so the root only
/// provides legacy ancestors. This adds the material_ui ones our widgets look up:
/// - a [ScaffoldMessenger], so `ScaffoldMessenger.of(Get.context!)` finds one;
/// - a [Material], so InkWell/TextField inside `Get.bottomSheet`/`Get.dialog` routes
///   (which only provide a legacy Material) don't throw "No Material widget found";
/// - a legacy Material for legacy plugin widgets.
class MaterialBridgeWidget extends StatelessWidget {
  const MaterialBridgeWidget({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ScaffoldMessenger(
      child: legacy.Material(
        type: legacy.MaterialType.transparency,
        child: Material(
          type: MaterialType.transparency,
          child: child,
        ),
      ),
    );
  }
}
