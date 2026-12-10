import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

class MapInfoWindowData {
  final LatLng position;
  final String title;
  final String snippet;
  const MapInfoWindowData({required this.position, required this.title, required this.snippet});
}

/// Info window of the tapped trip pin, drawn above it in the app's text styles.
/// Placed in the map's Stack, right above the GoogleMap.
class MapInfoWindowWidget extends StatelessWidget {
  const MapInfoWindowWidget({super.key});

  /// Gap between the pin's anchor point and the window's pointer, clearing the pin icon.
  static const double _pinClearance = 30;
  static const double _pointerSize = 8;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<RiderMapController>(id: RiderMapController.infoWindowBuilderId, builder: (riderMapController) {
      final MapInfoWindowData? info = riderMapController.selectedInfoWindow;
      if(info == null) return const SizedBox();

      return ValueListenableBuilder<Offset?>(
        valueListenable: riderMapController.infoWindowOffset,
        builder: (context, offset, _) {
          if(offset == null) return const SizedBox();

          return Positioned(
            left: offset.dx,
            top: offset.dy - _pinClearance,
            child: FractionalTranslation(
              translation: const Offset(-0.5, -1),
              child: GestureDetector(
                onTap: riderMapController.hideInfoWindow,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    constraints: BoxConstraints(maxWidth: Get.width * 0.7),
                    padding: const EdgeInsets.symmetric(
                      horizontal: Dimensions.paddingSizeSmall,
                      vertical: Dimensions.paddingSizeExtraSmall,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
                      boxShadow: [BoxShadow(color: Theme.of(context).hintColor.withValues(alpha: 0.3), blurRadius: 5)],
                    ),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      if(info.title.isNotEmpty)
                        Text(
                          info.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: textMedium.copyWith(
                            fontSize: Dimensions.fontSizeDefault,
                            color: Theme.of(context).textTheme.bodyMedium?.color,
                          ),
                        ),

                      Text(
                        info.snippet,
                        textAlign: TextAlign.center,
                        style: textRegular.copyWith(
                          fontSize: Dimensions.fontSizeSmall,
                          color: Theme.of(context).hintColor,
                        ),
                      ),
                    ]),
                  ),

                  CustomPaint(
                    size: const Size(_pointerSize * 2, _pointerSize),
                    painter: _PointerPainter(Theme.of(context).cardColor),
                  ),
                ]),
              ),
            ),
          );
        },
      );
    });
  }
}

class _PointerPainter extends CustomPainter {
  final Color color;
  _PointerPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PointerPainter oldDelegate) => oldDelegate.color != color;
}
