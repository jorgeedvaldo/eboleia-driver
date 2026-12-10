import 'package:get/get.dart';
import 'package:ride_sharing_user_app/features/home/screens/home_screen.dart';
import 'package:ride_sharing_user_app/features/out_of_zone/controllers/out_of_zone_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/login_helper.dart';
import 'error_response.dart';

class ApiChecker {
  static void checkApi(Response response) {
    if(response.statusCode == 401) {
      Get.find<SplashController>().removeSharedData();
      Get.find<OutOfZoneController>().stopListener();
      HomeScreen.resetLoadState();
      //showCustomSnackBar(response.body['message']);
      LoginHelper.checkLoginMedium();

    }else if(response.body is! Map){
      // Network failure / timeout (statusCode 1 or 0, null body) or a non-JSON (e.g. HTML 5xx) body.
      showCustomSnackBar(response.statusText ?? 'connection_to_api_server_failed'.tr);

    }else if(response.statusCode == 500){
      showCustomSnackBar(response.statusText ?? 'connection_to_api_server_failed'.tr);

    }else {
      ErrorResponse errorResponse;
      errorResponse = ErrorResponse.fromJson(response.body);
      if(errorResponse.errors != null && errorResponse.errors!.isNotEmpty && errorResponse.errors![0].message != null){
        showCustomSnackBar(errorResponse.errors![0].message!);
      }else{
        showCustomSnackBar(response.body['message']?.toString() ?? response.statusText ?? 'connection_to_api_server_failed'.tr);
      }
    }
  }

  /// `errors[0]` of an error body; null for a network failure, a non-JSON (e.g. HTML) body or another shape.
  static Map? firstError(Response response) {
    final dynamic body = response.body;
    final dynamic errors = body is Map ? body['errors'] : null;
    return errors is List && errors.isNotEmpty && errors.first is Map ? errors.first as Map : null;
  }

  /// A top-level field of the body (e.g. `message`, `response_code`); null when the body is not JSON.
  static String? bodyField(Response response, String key) {
    final dynamic body = response.body;
    return body is Map ? body[key]?.toString() : null;
  }
}
