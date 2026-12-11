import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:ride_sharing_user_app/core/constants/app_assets.dart';
import 'package:ride_sharing_user_app/core/widgets/app_empty_state.dart';

/// Empty state used across the app's lists. Kept under its historical name
/// and API; renders the design-system [AppEmptyState] with the brand kit
/// illustration that matches the message key.
class NoDataWidget extends StatelessWidget {
  final String? title;
  final bool fromHome;
  const NoDataWidget({super.key, this.title, this.fromHome = false});

  static String illustrationFor(String? title, {bool fromHome = false}) {
    if (fromHome) return AppAssets.emptyTrip;
    switch (title) {
      case 'no_transaction_found':
        return AppAssets.emptyTransaction;
      case 'no_point_gain_yet':
      case 'no_review_found':
      case 'no_review_saved_yet':
        return AppAssets.emptyPoint;
      case 'no_trip_found':
        return AppAssets.emptyTrip;
      case 'no_notification_found':
        return AppAssets.emptyNotification;
      case 'no_message_found':
      case 'no_channel_found':
      case 'start_conversation':
        return AppAssets.emptyMessage;
      case 'no_address_found':
        return AppAssets.emptyLocation;
      default:
        return AppAssets.emptyData;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      illustration: illustrationFor(title, fromHome: fromHome),
      title: title != null ? title!.tr : 'no_data_found'.tr,
      illustrationSize: 112,
    );
  }
}
