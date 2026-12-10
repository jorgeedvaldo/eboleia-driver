import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/helper/date_converter.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/remaining_distance_model.dart';
import 'package:ride_sharing_user_app/features/ride/domain/models/trip_details_model.dart';
import 'package:ride_sharing_user_app/helper/pickup_estimate_helper.dart';
import 'package:ride_sharing_user_app/util/dimensions.dart';
import 'package:ride_sharing_user_app/util/styles.dart';

/// "N min away · X km" from the driver to the pickup of the pending request [trip].
///
/// * List cards ([useServerPreview] false): an on-device estimate (straight line × road factor at an
///   average urban speed, see [PickupEstimateHelper]), no API call.
/// * The request sheet of an offered trip ([useServerPreview] true): the server's route preview
///   ([RideController.loadPickupPreview], at most once per 3 min per trip and only after the driver
///   moved). A small loader shows until it arrives; without a preview the estimate is shown.
class PickupEtaWidget extends StatefulWidget {
  final TripDetail trip;
  final bool useServerPreview;
  const PickupEtaWidget({super.key, required this.trip, this.useServerPreview = false});

  @override
  State<PickupEtaWidget> createState() => _PickupEtaWidgetState();
}

class _PickupEtaWidgetState extends State<PickupEtaWidget> {
  Timer? _refreshTimer;

  String get _tripId => widget.trip.id ?? '';

  @override
  void initState() {
    super.initState();
    _load();
    // The driver keeps moving while the card is open: re-check now and then (the controller decides
    // whether a new preview is due; the estimate is just recomputed).
    _refreshTimer = Timer.periodic(const Duration(seconds: 65), (_) => _load(rebuild: true));
  }

  @override
  void didUpdateWidget(covariant PickupEtaWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if(oldWidget.trip.id != widget.trip.id || oldWidget.useServerPreview != widget.useServerPreview) {
      _load();
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _load({bool rebuild = false}) {
    if(widget.useServerPreview) {
      Get.find<RideController>().loadPickupPreview(_tripId);
    }else if(rebuild && mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    if(!widget.useServerPreview) {
      final PickupEstimate? estimate = PickupEstimateHelper.estimate(widget.trip);
      return estimate == null ? const SizedBox() : _EtaRow(minutes: estimate.minutes, distanceText: estimate.distanceText);
    }

    return GetBuilder<RideController>(builder: (rideController) {
      final RemainingDistanceModel? preview = rideController.pickupPreview(_tripId);
      final int? minutes = preview == null ? null : _minutes(preview);

      if(minutes == null) {
        if(rideController.isPickupPreviewLoading(_tripId)) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: Dimensions.paddingSizeExtraSmall),
            child: SizedBox(height: 14, width: 14, child: CircularProgressIndicator(
              strokeWidth: 2, color: Theme.of(context).primaryColor,
            )),
          );
        }
        final PickupEstimate? estimate = PickupEstimateHelper.estimate(widget.trip);
        return estimate == null ? const SizedBox() : _EtaRow(minutes: estimate.minutes, distanceText: estimate.distanceText);
      }

      return _EtaRow(minutes: minutes, distanceText: preview?.distanceText ?? '');
    });
  }

  /// Whole minutes to the pickup, from the seconds (or the "12.34 min" text when they are missing).
  static int? _minutes(RemainingDistanceModel preview) {
    final int? seconds = preview.durationInTrafficSec ?? preview.durationSec;
    if(seconds != null) return (seconds / 60).ceil();
    final double? minutes = double.tryParse((preview.duration ?? '').replaceAll(RegExp(r'[^0-9.]'), ''));
    return minutes?.ceil();
  }
}

class _EtaRow extends StatelessWidget {
  final int minutes;
  final String distanceText;
  const _EtaRow({required this.minutes, required this.distanceText});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(Icons.arrow_forward_outlined, color: Theme.of(context).primaryColor, size: Dimensions.iconSizeMedium),
      const SizedBox(width: Dimensions.paddingSizeSmall),

      Flexible(child: Text('${DateConverter.formatEta(minutes * 60)} ${'away'.tr}', style: textRegular.copyWith(color: Theme.of(context).primaryColor), maxLines: 1, overflow: TextOverflow.ellipsis)),

      if(distanceText.isNotEmpty)
        Flexible(child: Text(' · $distanceText', style: textRegular.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color), maxLines: 1, overflow: TextOverflow.ellipsis)),
    ]);
  }
}
