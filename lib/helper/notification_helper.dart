import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:ride_sharing_user_app/helper/trip_data_freshness.dart';
import 'package:ride_sharing_user_app/helper/realtime_event_helper.dart';
import 'package:ride_sharing_user_app/features/chat/controllers/chat_controller.dart';
import 'package:ride_sharing_user_app/features/chat/screens/message_screen.dart';
import 'package:ride_sharing_user_app/features/dashboard/controllers/bottom_menu_controller.dart';
import 'package:ride_sharing_user_app/features/help_and_support/controllers/help_and_support_controller.dart';
import 'package:ride_sharing_user_app/features/home/screens/parcel_list_screen.dart';
import 'package:ride_sharing_user_app/features/home/screens/ride_list_screen.dart';
import 'package:ride_sharing_user_app/features/home/widgets/refund_alert_bottomsheet.dart';
import 'package:ride_sharing_user_app/features/home/widgets/trip_cancel_bottomsheet.dart';
import 'package:ride_sharing_user_app/features/html/domain/html_enum_types.dart';
import 'package:ride_sharing_user_app/features/html/screens/policy_viewer_screen.dart';
import 'package:ride_sharing_user_app/features/notification/widgets/receipt_confirmation_bottomsheet.dart';
import 'package:ride_sharing_user_app/features/profile/screens/edit_profile_screen.dart';
import 'package:ride_sharing_user_app/features/profile/screens/profile_screen.dart';
import 'package:ride_sharing_user_app/features/profile/widgets/level_congratulations_dialog_widget.dart';
import 'package:ride_sharing_user_app/features/refer_and_earn/controllers/refer_and_earn_controller.dart';
import 'package:ride_sharing_user_app/features/refer_and_earn/screens/refer_and_earn_screen.dart';
import 'package:ride_sharing_user_app/features/review/screens/review_screen.dart';
import 'package:ride_sharing_user_app/features/ride/screens/ride_request_list_screen.dart';
import 'package:ride_sharing_user_app/features/safety_setup/controllers/safety_alert_controller.dart';
import 'package:ride_sharing_user_app/features/trip/screens/trip_details_screen.dart';
import 'package:ride_sharing_user_app/features/wallet/controllers/wallet_controller.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/helper/home_screen_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:ride_sharing_user_app/features/dashboard/screens/dashboard_screen.dart';
import 'package:ride_sharing_user_app/features/map/controllers/map_controller.dart';
import 'package:ride_sharing_user_app/features/map/screens/map_screen.dart';
import 'package:ride_sharing_user_app/features/profile/controllers/profile_controller.dart';
import 'package:ride_sharing_user_app/features/ride/controllers/ride_controller.dart';
import 'package:ride_sharing_user_app/features/splash/controllers/splash_controller.dart';
import 'package:ride_sharing_user_app/features/trip/screens/payment_received_screen.dart';
import 'package:ride_sharing_user_app/features/trip/screens/review_this_customer_screen.dart';

class NotificationHelper {
  static Future<void> initialize(FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin) async {
    AndroidInitializationSettings androidInitialize = const AndroidInitializationSettings('notification_icon');
    var iOSInitialize = const DarwinInitializationSettings();
    var initializationsSettings = InitializationSettings(android: androidInitialize, iOS: iOSInitialize);
    await flutterLocalNotificationsPlugin.initialize(
      settings: initializationsSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        if (kDebugMode) {
          print('Notification response ==> ${response.payload.toString()}');
        }
        try {
          if (response.payload != null && response.payload!.isNotEmpty) {
            final dynamic data = jsonDecode(response.payload!);
            if (data is Map) {
              notificationToRoute(Map<String, dynamic>.from(data));
            }
          }
        } catch (e) {
          if (kDebugMode) {
            print('Notification response ==> ${response.payload.toString()}');
          }
        }
        return;
      },

      onDidReceiveBackgroundNotificationResponse: myBackgroundMessageReceiver,
    );

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      // Socket first, push as fallback: a push whose event_id was already handled (from the socket)
      // is a duplicate, so no banner and no second handling (RT3).
      final String eventId = RealtimeEventHelper.eventIdOf(message.data);
      if(RealtimeEventHelper.isHandled(eventId)) {
        if(kDebugMode){
          print('onMessage: skipped, event $eventId already handled');
        }
        return;
      }
      // Recorded only when this push runs the trip handlers (socket down). With the socket up the
      // trip events are handled from the socket, whose copy can still arrive after the push (e.g.
      // a server without the ack queue pushes at once) and must not be skipped then.
      final String? pusherStatus = Get.find<SplashController>().pusherConnectionStatus;
      if(pusherStatus == null || pusherStatus == 'Disconnected') {
        RealtimeEventHelper.markHandled(eventId);
      }

      // Any push may be about a trip, so Home must not reuse its trip lists.
      TripDataFreshness.invalidate();
      // Pushes that can put the driver on hold or lift it: follow the server's pause state.
      if(_pauseStateActions.contains(message.data['action'])) {
        Get.find<ProfileController>().refreshPauseState();
      }
      /// Show log for debug
      if(kDebugMode){
        print('onMessage: ${message.data}');
      }


      /// check maintenance mode
      if(!(Get.find<SplashController>().config!.maintenanceMode != null &&
          Get.find<SplashController>().config!.maintenanceMode!.maintenanceStatus == 1 &&
          Get.find<SplashController>().config!.maintenanceMode!.selectedMaintenanceSystem!.driverApp == 1) || Get.find<SplashController>().haveOngoingRides()){

        ///Check webSocket connection
        if (Get.find<SplashController>().pusherConnectionStatus == null || Get.find<SplashController>().pusherConnectionStatus == 'Disconnected') {
          if (message.data['action'] == "new_ride_request" || message.data['action'] == "new_parcel_request") {
            _whenNewRequestFound(message);

          } else if(message.data['action'] == "new_shared_ride_request"){
            unawaited(_whenNewSharedRequestFound(message));
          }else if(message.data['action'] == "new_message"){
            Get.find<ChatController>().getConversation(message.data['type'], 1);

          } else if (message.data['action'] == "trip_completed") {
           _whenRideComplete(message);

          } else if (message.data['action'] == "bid_accepted") {
            ///Bid Ride Accepted in this case....
            _whenCustomerBidAccept(message);

          } else if (message.data['action'] == "coupon_removed" || message.data['action'] == "coupon_applied") {
            Get.find<RideController>().getFinalFare(message.data['ride_request_id'], tripBookingId: Get.find<RideController>().tripDetail?.bookings?[0].bookingId ?? '');

          } else if (message.data['action'] == "payment_successful" && message.data['type'] == "ride_request") {
            _whenRidePaymentSuccess(message);

          } else if (message.data['action'] == "payment_successful" && message.data['type'] == "parcel") {
            Get.find<RideController>().getRideDetails(message.data['ride_request_id']).then((value) {
              if (value.statusCode == 200) {
                Get.find<RideController>().getOngoingParcelList();
                Get.offAll(()=> ParcelListScreen(title: 'ongoing_parcel_list'.tr));

              }
            });

          } else if (message.data['action'] == "customer_canceled_trip") {
            _whenCustomerCancelTrip(message);

          } else if(message.data['action'] == "another_driver_assigned"){
            if(message.data['is_single_booking'] == '1'){
              _whenCustomerCancelTrip(message);
            }else{
              if(Get.currentRoute == '/MapScreen' && Get.isBottomSheetOpen!){
                Get.back();
              }
            }

          }else if (checkContainsAction(message.data['action'])) {
            Get.find<ProfileController>().getProfileInfo().then((value) {
              if (value.statusCode == 200) {
                Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
                Get.offAll(() => const DashboardScreen());
              }
            });

          }else if(message.data['action'] == "customer_rejected_bid"){
            if((Get.find<RideController>().ongoingTrip ?? []).isEmpty){
              Get.offAll(() => const DashboardScreen());
            }else{
              if(Get.currentRoute == '/RideRequestScreen'){
                Get.back();
              }
            }

          }else if(message.data['action'] == 'identity_image_approved' || message.data['action'] == 'identity_image_rejected'){
            Get.find<ProfileController>().getProfileInfo();

          }else if(message.data['action'] == 'level_up'){
            _whenDriverLevelUp(message);

          }else if(message.data['action'] == "withdraw_request_rejected" || message.data['action'] == "withdraw_request_approved"){
            Get.find<ProfileController>().getProfileInfo();
            Get.find<WalletController>().getWithdrawPendingList(1);

          }else if(message.data['action'] == "withdraw_request_settled"){
            Get.find<ProfileController>().getProfileInfo();
            Get.find<WalletController>().getWithdrawSettledList(1);

          }else if(message.data['action'] == "admin_collected_cash"){
            Get.find<ProfileController>().getProfileInfo();
            Get.find<WalletController>().getPayableHistoryList(1);

          }else if(message.data['action'] == 'parcel_returned'){
            if(Get.isDialogOpen ?? false){
              Get.back();
            }
            Get.find<RideController>().getOngoingParcelList();
            Get.find<RideController>().getRideDetails(message.data['ride_request_id']);
            Get.bottomSheet(ReceiptConfirmationBottomsheet());

          }else if(message.data['action'] == 'parcel_canceled' || message.data['action'] == 'trip_canceled'){
            Get.offAll(const DashboardScreen());

          }else if(message.data['action'] == 'referral_reward_received'){
            Get.find<ReferAndEarnController>().getEarningHistoryList(1);
            Get.find<ProfileController>().getProfileInfo();

          }else if(message.data['action'] == 'admin_message'){
            Get.find<HelpAndSupportController>().getConversation(message.data['type'], 1);

          }else if(message.data['action'] == 'safety_problem_resolved'){
            Get.find<SafetyAlertController>().getSafetyAlertDetails(message.data['ride_request_id']);

          }else if(message.data['action'] == 'auto_arrival_notification_driver_message'){
            Get.find<RideController>().toggleShowDriverNearByTooltip(true);

          }else if(message.data['action'] == 'trip_canceled_for_driver_identity_mismatch'){
            Future.delayed(Duration(seconds: 1)).then((_){
              Get.bottomSheet(TripCancelBottomSheet(
                tripId: message.data['trip_readable_id'],
                cancelledAt: message.data['trip_cancellation_time'],
                reason: message.data['body'],
              ));
            });

          }else if(message.data['action'] == 'tips_from_customer'){
            Get.find<RideController>().getRideDetails(message.data['ride_request_id']);

          }else if(message.data['action'] == 'customer_canceled_shared_trip' ){
            if(message.data['is_single_booking'] == '1'){
              Get.offAll(() => const DashboardScreen());
            }else{
              Get.find<RideController>().getRideDetails(message.data['ride_request_id']).then((_){
                Get.find<RideController>().remainingDistance(message.data['ride_request_id']).then((_){
                  Get.find<RiderMapController>().setMarkersInitialPosition();
                });

                if(Get.find<RideController>().isAllSharedRidesCompleted()){
                  Get.offAll(() => const DashboardScreen());
                }
              });
            }

          }else if(message.data['action'] == 'shared_trip_completed'){
            if(message.data['is_single_booking'] == '1'){
              _whenRideComplete(message);
            }else{
              Get.find<RideController>().getRideDetails(message.data['ride_request_id']).then((_){
                if(Get.find<RideController>().isAllSharedRidesCompleted()){
                  Get.offAll(() => const DashboardScreen());
                }
              });
            }

          }else if(message.data['action'] == 'shared_trip_payment_successful'){
            Get.find<RideController>().getRideDetails(message.data['ride_request_id']).then((_){
              if(Get.find<RideController>().isAllSharedRidesCompleted()){
                Get.offAll(() => const DashboardScreen());
              }
            });

          }else if(message.data['action'] == 'shared_trip_route_update'){
            _whenSharedTripRouteUpdated(message);

          }


          ///If web socket Not connected
        } else {
          if (message.data['action'] == "bid_accepted") {
            ///Bid Ride Accepted in this case....
            _whenCustomerBidAccept(message);

          } else if (checkContainsAction(message.data['action'])) {
            Get.find<ProfileController>().getProfileInfo().then((value) {
              if (value.statusCode == 200) {
                Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
                Get.offAll(() => const DashboardScreen());
              }
            });

          }else if(message.data['action'] == "customer_rejected_bid"){
            if((Get.find<RideController>().ongoingTrip ?? []).isEmpty){
              Get.offAll(() => const DashboardScreen());
            }else{
              if(Get.currentRoute == '/RideRequestScreen'){
                Get.back();
              }
            }

          }else if(message.data['action'] == 'identity_image_approved' || message.data['action'] == 'identity_image_rejected'){
            Get.find<ProfileController>().getProfileInfo();

          }else if(message.data['action'] == 'level_up'){
            _whenDriverLevelUp(message);

          }else if(message.data['action'] == "withdraw_request_rejected" || message.data['action'] == "withdraw_request_approved"){
            Get.find<ProfileController>().getProfileInfo();
            Get.find<WalletController>().getWithdrawPendingList(1);

          }else if(message.data['action'] == "withdraw_request_settled"){
            Get.find<ProfileController>().getProfileInfo();
            Get.find<WalletController>().getWithdrawSettledList(1);

          }else if(message.data['action'] == "admin_collected_cash"){
            Get.find<ProfileController>().getProfileInfo();
            Get.find<WalletController>().getPayableHistoryList(1);

          }else if(message.data['action'] == 'parcel_returned'){
            if(Get.isDialogOpen ?? false){
              Get.back();
            }
            Get.find<RideController>().getOngoingParcelList();
            Get.find<RideController>().getRideDetails(message.data['ride_request_id']);
            Get.bottomSheet(ReceiptConfirmationBottomsheet());

          }else if(message.data['action'] == 'parcel_canceled' || message.data['action'] == 'trip_canceled'){
            Get.offAll(const DashboardScreen());

          }else if(message.data['action'] == 'referral_reward_received'){
            Get.find<ReferAndEarnController>().getEarningHistoryList(1);
            Get.find<ProfileController>().getProfileInfo();

          }else if(message.data['action'] == 'admin_message'){
            Get.find<HelpAndSupportController>().getConversation(message.data['type'], 1);

          }else if(message.data['action'] == 'safety_problem_resolved'){
            Get.find<SafetyAlertController>().getSafetyAlertDetails(message.data['ride_request_id']);

          }else if(message.data['action'] == 'auto_arrival_notification_driver_message'){
            Get.find<RideController>().toggleShowDriverNearByTooltip(true);

          }else if(message.data['action'] == 'trip_canceled_for_driver_identity_mismatch'){
            Future.delayed(Duration(seconds: 1)).then((_){
              Get.bottomSheet(TripCancelBottomSheet(
                tripId: message.data['trip_readable_id'],
                cancelledAt: message.data['trip_cancellation_time'],
                reason: message.data['body'],
              ));
            });

          }else if(message.data['action'] == 'shared_trip_route_update'){
            _whenSharedTripRouteUpdated(message);

          }

        }

        ///checking which notification are not shown.
        if(!(message.data['action'] == "customer_canceled_trip" || message.data['action'] == "another_driver_assigned" || message.data['type'] == 'maintenance_mode_on' || message.data['type'] == 'maintenance_mode_off')){
          if(message.data['status'] == '1'){
            NotificationHelper.showNotification(message, flutterLocalNotificationsPlugin, true);
          }

        }
      }

      if(message.data['type'] == 'maintenance_mode_on' || message.data['type'] == 'maintenance_mode_off'){
        Get.find<SplashController>().getConfigData(reload: false);
      }

      if(message.data['action'] == 'parcel_amount_deducted') {
       _whenParcelAmountDeducted(message);

      }

    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      customPrint('onOpenApp: ${message.data}');
      notificationToRoute(message.data);

    });
  }

  static Future<void> showNotification(RemoteMessage message, FlutterLocalNotificationsPlugin fln, bool data) async {
    String title = message.data['title'];
    String body = message.data['body'];
    String? orderID = message.data['order_id'];
    String? image = (message.data['image'] != null && message.data['image'].isNotEmpty) ?
    message.data['image'].startsWith('http') ?
    message.data['image'] :
    '${AppConstants.baseUrl}/storage/app/public/notification/${message.data['image']}' :
    null;

    try {
      await showBigPictureNotificationHiddenLargeIcon(title, body, orderID, image, fln, payload: jsonEncode(message.data));
    } catch (e) {
      await showBigPictureNotificationHiddenLargeIcon(title, body, orderID, null, fln, payload: jsonEncode(message.data));
      customPrint('Failed to show notification: ${e.toString()}');
    }
  }

  static int _lastNotificationId = 0;

  /// A new id per notification, so a new push no longer replaces the one before it (it was always 0).
  /// Kept above 10000 so it never matches the location service's notification (1001).
  static int _nextNotificationId() {
    int id = DateTime.now().millisecondsSinceEpoch.remainder(0x7FFFFFFF);
    if(id <= _lastNotificationId) {
      id = _lastNotificationId + 1;
    }
    if(id <= 10000 || id >= 0x7FFFFFFF) {
      id = 10001;
    }
    _lastNotificationId = id;
    return id;
  }

  static Future<void> showTextNotification(String title, String body, String orderID, String action, FlutterLocalNotificationsPlugin fln) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'hexaride', // channel id: kept, it is referenced by AndroidManifest and existing installs
      'eBoleia Motorista',
      playSound: true,
      importance: Importance.max,
      priority: Priority.max,
      sound: RawResourceAndroidNotificationSound('notification'),
    );
    const NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);
    await fln.show(id: _nextNotificationId(), title: title, body: body, notificationDetails: platformChannelSpecifics, payload: action);
  }

  static Future<void> showBigTextNotification(String title, String body, String orderID, String action, FlutterLocalNotificationsPlugin fln) async {
    BigTextStyleInformation bigTextStyleInformation = BigTextStyleInformation(
      body,
      htmlFormatBigText: true,
      contentTitle: title,
      htmlFormatContentTitle: true,
    );
    AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'hexaride', // channel id: kept, it is referenced by AndroidManifest and existing installs
      'eBoleia Motorista',
      importance: Importance.max,
      styleInformation: bigTextStyleInformation,
      priority: Priority.max,
      playSound: true,
      sound: const RawResourceAndroidNotificationSound('notification'),
    );
    NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);
    await fln.show(id: _nextNotificationId(), title: title, body: body, notificationDetails: platformChannelSpecifics, payload: action);
  }

  static Future<void> showBigPictureNotificationHiddenLargeIcon(String title, String body, String? orderID, String? image, FlutterLocalNotificationsPlugin fln, {String? payload}) async {
    String? largeIconPath;
    String? bigPicturePath;
    BigPictureStyleInformation? bigPictureStyleInformation;
    BigTextStyleInformation? bigTextStyleInformation;
    if (image != null && !GetPlatform.isWeb) {
      largeIconPath = await _downloadAndSaveFile(image, 'largeIcon');
      bigPicturePath = largeIconPath;
      bigPictureStyleInformation = BigPictureStyleInformation(
        FilePathAndroidBitmap(bigPicturePath),
        hideExpandedLargeIcon: true,
        contentTitle: title,
        htmlFormatContentTitle: true,
        summaryText: body,
        htmlFormatSummaryText: true,
      );

    }
    else {
      bigTextStyleInformation = BigTextStyleInformation(
        body,
        htmlFormatBigText: true,
        contentTitle: title,
        htmlFormatContentTitle: true,
      );

    }
    final AndroidNotificationDetails androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'hexaride', // channel id: kept, it is referenced by AndroidManifest and existing installs
      'eBoleia Motorista',
      priority: Priority.max,
      importance: Importance.max,
      playSound: true,
      largeIcon: largeIconPath != null ? FilePathAndroidBitmap(largeIconPath) : null,
      styleInformation: largeIconPath != null ? bigPictureStyleInformation : bigTextStyleInformation,
      sound: const RawResourceAndroidNotificationSound('notification'),
    );
    final NotificationDetails platformChannelSpecifics = NotificationDetails(android: androidPlatformChannelSpecifics);
    await fln.show(id: _nextNotificationId(), title: title, body: body, notificationDetails: platformChannelSpecifics, payload: payload ?? orderID);
  }

  static Future<String> _downloadAndSaveFile(String url, String fileName) async {
    final Directory directory = await getApplicationDocumentsDirectory();
    final String filePath = '${directory.path}/$fileName';
    final http.Response response = await http.get(Uri.parse(url));
    final File file = File(filePath);
    await file.writeAsBytes(response.bodyBytes);
    return filePath;
  }

  static Future<void> notificationToRoute(Map<String,dynamic> data, {bool formSplash = false, String? userName}) async {
    TripDataFreshness.invalidate();
    if (data['action'] == "new_message") {
      Get.find<ChatController>().getConversation(data['type'], 1);
      _toRoute(formSplash, MessageScreen(channelId: data['type'], tripId: data['ride_request_id'], userName: userName ?? data['user_name'], bookingId: data['booking_id']));

    }
    else if (data['action'] == "new_ride_request" || data['action'] == "new_parcel_request") {

      Get.find<RideController>().ongoingTripList().then((value){
        if((Get.find<RideController>().ongoingTrip ?? []).isEmpty){
          Get.find<RideController>().getRideDetailBeforeAccept(data['ride_request_id']).then((value) {
            if (value.statusCode == 200) {
              Get.find<RideController>().getPendingRideRequestList(1);
              Get.find<RideController>().setRideId(data['ride_request_id']);
              Get.find<RiderMapController>().getPickupToDestinationPolyline();
              Get.find<RiderMapController>().setRideCurrentState(RideState.pending);
              Get.find<RideController>().updateRoute(false, notify: true);
              if(formSplash && data['type'] == "parcel"){
                Get.find<RideController>().getOngoingParcelList();
              }
              _toMapScreen(formSplash);

            }else if(formSplash){
              _toDashboardFromSplash();
            }
          });

        }else{
          if(Get.currentRoute != '/RideRequestScreen'){
            _toRideRequestScreen(formSplash);
          }else{
            Get.find<RideController>().getPendingRideRequestList(1);
          }

        }
      });
      

    }
    else if(data['action'] == "new_shared_ride_request"){
      final RideController rideController = Get.find<RideController>();
      final String tripId = '${data['ride_request_id'] ?? ''}';
      AudioPlayer audio = AudioPlayer();
      audio.play(AssetSource('notification.wav'));
      rideController.getPendingRideRequestList(1);
      // Decide from the ongoing list loaded now, not the one cached before the tap.
      await rideController.ongoingTripList();

      if((rideController.ongoingTrip ?? []).isEmpty){
        rideController.setRideId(data['ride_request_id']);
        rideController.getRideDetailBeforeAccept(data['ride_request_id']).then((value) {
          if (value.statusCode == 200) {
            Get.find<RiderMapController>().getPickupToDestinationPolyline();
            Get.find<RiderMapController>().setRideCurrentState(RideState.pending);
            rideController.updateRoute(false, notify: true);
            _toMapScreen(formSplash);
          }else if(formSplash){
            _toDashboardFromSplash();
          }
        });

      }else if(tripId.isNotEmpty && (HomeScreenHelper.ongoingSharedTrip != null || Get.currentRoute == '/MapScreen')){
        final bool shown = await HomeScreenHelper.showSharedRideRequest(tripId, fromSplash: formSplash);
        if(!shown && Get.currentRoute != '/MapScreen'){
          _toRideRequestScreen(formSplash);
        }
      }else{
        _toRideRequestScreen(formSplash);
      }

    }
    else if (data['action'] == "bid_accepted") {
      ///Bid Ride Accepted in this case....
      Get.find<RideController>().getRideDetails(data['ride_request_id']).then((value) {
        if (value.statusCode == 200) {
          Get.find<RideController>().enterTripState(RideState.outForPickup);
          Get.find<RideController>().updateRoute(false, notify: true);
          _toMapScreen(formSplash);
        }else if(formSplash){
          _toDashboardFromSplash();
        }
      });
    }
    else if (data['action'] == "payment_successful" && data['type'] == "ride_request") {
      Get.offAll(() => const DashboardScreen());
      Get.find<BottomMenuController>().setTabIndex(3);

    }
    else if (data['action'] == "payment_successful" && data['type'] == "parcel") {
      Get.offAll(() => const DashboardScreen());
      Get.find<BottomMenuController>().setTabIndex(3);

    }
    else if (data['action'] == "customer_canceled_trip"){
      Get.find<RideController>().getPendingRideRequestList(1).then((value) {
        // Navigate first, then clear the trip, so the outgoing MapScreen never rebuilds with a null trip.
        if (value.statusCode == 200) {
          Get.offAll(() => const DashboardScreen());
          Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
          Get.find<RideController>().clearTripDetailAfterNavigation();
        }else if(formSplash){
          _toDashboardFromSplash();
          Get.find<RideController>().clearTripDetailAfterNavigation();
        }
      });

    }
    else if(data['action'] == "another_driver_assigned"){
      if(data['is_single_booking'] == '1'){
        Get.find<RideController>().getPendingRideRequestList(1).then((value) {
          if (value.statusCode == 200) {
            Get.offAll(() => const DashboardScreen());
            Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
            Get.find<RideController>().clearTripDetailAfterNavigation();
          }else if(formSplash){
            _toDashboardFromSplash();
            Get.find<RideController>().clearTripDetailAfterNavigation();
          }
        });
      }else{
        if(formSplash){
          _toDashboardFromSplash();
        }else if(Get.currentRoute == '/MapScreen' && Get.isBottomSheetOpen!){
          Get.back();
        }
      }

    }
    else if (checkContainsAction(data['action'])) {
      Get.find<ProfileController>().getProfileInfo().then((value) {
        if (value.statusCode == 200) {
          Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
          Get.find<ProfileController>().setProfileTypeIndex(2,isUpdate: true);
          _toRoute(formSplash, const ProfileScreen());

        }else if(formSplash){
          _toDashboardFromSplash();
        }
      });

    }
    else if(data['action'] == "withdraw_request_rejected" ||
        data['action'] == "withdraw_request_approved" ||
        data['action'] == "admin_collected_cash" || data['action'] == "withdraw_request_reversed") {
      Get.offAll(() => const DashboardScreen());
      Get.find<BottomMenuController>().setTabIndex(3);

    }
    else if(data['action'] == "withdraw_request_settled") {
      Get.offAll(() => const DashboardScreen());
      Get.find<BottomMenuController>().setTabIndex(3);
      Get.find<WalletController>().setSelectedHistoryIndex(1, true);

    }
    else if(data['action'] == "customer_rejected_bid"){
      Get.offAll(() => const DashboardScreen());

    }
    else if(data['action'] == "review_from_customer"){
      _toRoute(formSplash, const ReviewScreen());

    }
    else if(data['action'] == 'identity_image_approved' || data['action'] == 'identity_image_rejected'){
      Get.find<ProfileController>().getProfileInfo().then((value) {
        final profileInfo = Get.find<ProfileController>().profileInfo;
        if(value.statusCode == 200 && profileInfo != null) {
          _toRoute(formSplash, ProfileEditScreen(profileInfo: profileInfo));
        }else if(formSplash) {
          _toDashboardFromSplash();
        }
      });

    }
    else if(data['action'] == 'level_up'){

      Get.find<ProfileController>().getProfileLevelInfo();

      if(formSplash) {
        _toRoute(formSplash, const DashboardScreen());
      }

      showDialog(
        context: Get.context!,
        barrierDismissible: false,
        builder: (_) => LevelCongratulationsDialogWidget(
          levelName: data['next_level'],
          rewardType: data['reward_type'],
          reward: data['reward_amount'],
        ),
      );

    }
    else if(data['action'] == 'privacy_policy_updated'){
      Get.find<SplashController>().getConfigData().then((value){
        _toRoute(formSplash, PolicyViewerScreen(
          htmlType: HtmlType.privacyPolicy,
          image: Get.find<SplashController>().config?.privacyPolicy?.image??'',
        ));
      });

    }
    else if(data['action'] == 'legal_updated'){
      Get.find<SplashController>().getConfigData().then((value){
        _toRoute(formSplash, PolicyViewerScreen(
            htmlType: HtmlType.legal,
            image: Get.find<SplashController>().config?.legal?.image??''
        ));
      });

    }
    else if(data['action'] == 'terms_and_conditions_updated'){
      Get.find<SplashController>().getConfigData().then((value){
        _toRoute(formSplash, PolicyViewerScreen(htmlType: HtmlType.termsAndConditions,
            image: Get.find<SplashController>().config?.termsAndConditions?.image??''
        ));
      });

    }
    else if(data['action'] == 'referral_reward_received'){
      _toRoute(formSplash, const ReferAndEarnScreen());
    }
    else if(data['action'] == 'parcel_amount_deducted'){
      _toRoute(formSplash, TripDetailsScreen(tripId: data['ride_request_id']));
    }
    else if(data['action'] == 'refund_accepted'){
      _toRoute(formSplash, TripDetailsScreen(tripId: data['ride_request_id']));
    }
    else if(data['action'] == 'refund_denied'){
      _toRoute(formSplash, TripDetailsScreen(tripId: data['ride_request_id']));
    }
    else if(data['action'] == 'parcel_amount_debited'){
      Get.offAll(() => const DashboardScreen());
      Get.find<BottomMenuController>().setTabIndex(3);
    }
    else if(data['action'] == 'tips_from_customer'){
      _toRoute(formSplash, TripDetailsScreen(tripId: data['ride_request_id']));
    }
    else if(data['action'] == 'admin_message'){
      Get.find<HelpAndSupportController>().getPredefineFaqList();
      Get.find<HelpAndSupportController>().createChannel(fromSplash: formSplash);

    }
    else if(data['action'] == 'safety_problem_resolved' && data['type'] == 'safety_alert'){
      Get.find<RideController>().getRideDetails(data['ride_request_id']).then((value) {
        if (value.statusCode == 200) {
          if(Get.find<RideController>().tripDetail?.currentStatus == 'ongoing'){
            if(Get.currentRoute != '/MapScreen') {
              Get.find<RideController>().enterTripState(RideState.ongoing);
              _toMapScreen(formSplash);
            }
          }else{
            if(Get.currentRoute != '/TripDetails') {
              _toRoute(formSplash, TripDetailsScreen(tripId: data['ride_request_id']));
            }
          }
        }else if(formSplash){
          _toDashboardFromSplash();
        }
      });

    }
    else if(data['action'] == 'parcel_return_penalty'){
      _toRoute(formSplash, TripDetailsScreen(tripId: data['ride_request_id']));
    }
    else {
      Get.offAll(() => const DashboardScreen());
    }

  }

  /// A cold start from a notification must never stay on the splash: when the
  /// notification's target cannot be opened, fall back to the dashboard.
  static void _toDashboardFromSplash() => Get.offAll(() => const DashboardScreen());

  /// From splash the stack is rebuilt; otherwise reuse the open MapScreen instead of stacking another.
  static void _toMapScreen(bool formSplash) {
    if(formSplash) {
      Get.offAll(() => const MapScreen());
    }else {
      HomeScreenHelper.openMapScreen();
    }
  }

  static void _toRideRequestScreen(bool formSplash) {
    if(formSplash) {
      Get.offAll(() => const RideRequestScreen());
    }else {
      HomeScreenHelper.openRideRequestScreen();
    }
  }

  static Future _toRoute(bool formSplash, Widget page) async {
    if(formSplash) {
      await Get.offAll(() => page);

    }else {
      await Get.to(() => page);
    }
  }

}

Future<dynamic> myBackgroundMessageHandler(RemoteMessage remoteMessage) async {
  customPrint('onBackground: ${remoteMessage.data}');
  // var androidInitialize = new AndroidInitializationSettings('notification_icon');
  // var iOSInitialize = new IOSInitializationSettings();
  // var initializationsSettings = new InitializationSettings(android: androidInitialize, iOS: iOSInitialize);
  // FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  // flutterLocalNotificationsPlugin.initialize(initializationsSettings);
  // NotificationHelper.showNotification(message, flutterLocalNotificationsPlugin, true);
}

Future<dynamic> myBackgroundMessageReceiver(NotificationResponse response) async {
  customPrint('onBackgroundClicked: ${response.payload}');
}


 /// Push actions after which the driver's pause / on-hold state may have changed.
const List<String> _pauseStateActions = ['cash_in_hand_limit_exceeds', 'admin_collected_cash', 'account_resumed', 'driver_resumed', 'account_paused'];

bool checkContainsAction(String action){
  List<String> actions = ['vehicle_request_approved','vehicle_update_denied','vehicle_update_approved','vehicle_request_denied'];
  if(actions.contains(action)){
    return true;
  }else{
    return false;
  }
 }

/// A second passenger joined the shared trip: reload the trip and draw the new merged route.
void _whenSharedTripRouteUpdated(RemoteMessage message){
  final String tripId = '${message.data['ride_request_id'] ?? ''}';
  if(tripId.isEmpty) return;
  Get.find<RideController>().refreshSharedTripRoute(tripId);
}

final AudioPlayer _requestSoundPlayer = AudioPlayer();

/// Plays the sound and shows the request right away, deciding from the ongoing-trip list already
/// loaded; the list is refreshed in the background instead of before the sound and the details.
void _whenNewRequestFound(RemoteMessage message){
  final RideController rideController = Get.find<RideController>();
  final String tripId = '${message.data['ride_request_id'] ?? ''}';
  final bool hasOngoingTrip = (rideController.ongoingTrip ?? []).isNotEmpty;
  unawaited(rideController.ongoingTripList());

  if(!hasOngoingTrip){
    _requestSoundPlayer.play(AssetSource('notification.wav'));
    rideController.getPendingRideRequestList(1);
    if(tripId.isEmpty) return;
    rideController.setRideId(tripId);
    rideController.getRideDetailBeforeAccept(tripId).then((value) {
      if (value.statusCode == 200) {
        // getRideDetailBeforeAccept already drew the request's route.
        Get.find<RiderMapController>().setRideCurrentState(RideState.pending);
        rideController.updateRoute(false, notify: true);
        HomeScreenHelper.openMapScreen();
      }
    });
  }else if(Get.currentRoute == '/MapScreen'){
    rideController.getPendingRideRequestList(1);
  }else{
    HomeScreenHelper.openRideRequestScreen();
  }
}

/// Decides from the ongoing-trip list loaded now (not the one cached before the push): on an
/// ongoing shared trip the join card is shown on its map, opening the map first when needed.
Future<void> _whenNewSharedRequestFound(RemoteMessage message) async {
  final RideController rideController = Get.find<RideController>();
  final String tripId = '${message.data['ride_request_id'] ?? ''}';
  _requestSoundPlayer.play(AssetSource('notification.wav'));
  rideController.getPendingRideRequestList(1);
  if(tripId.isEmpty) return;

  await rideController.ongoingTripList();
  final bool hasOngoingTrip = (rideController.ongoingTrip ?? []).isNotEmpty;

  if(!hasOngoingTrip){
    rideController.setRideId(tripId);
    rideController.getRideDetailBeforeAccept(tripId).then((value) {
      if (value.statusCode == 200) {
        Get.find<RiderMapController>().setRideCurrentState(RideState.pending);
        rideController.updateRoute(false, notify: true);
        HomeScreenHelper.openMapScreen();
      }
    });
  }else if(HomeScreenHelper.ongoingSharedTrip != null || Get.currentRoute == '/MapScreen'){
    final bool shown = await HomeScreenHelper.showSharedRideRequest(tripId);
    if(!shown && Get.currentRoute != '/MapScreen'){
      HomeScreenHelper.openRideRequestScreen();
    }
  }else{
    HomeScreenHelper.openRideRequestScreen();
  }
}

 void _whenRideComplete(RemoteMessage message){
   Get.find<SafetyAlertController>().cancelDriverNeedSafetyStream();
   Get.find<RideController>().getRideDetails(message.data['ride_request_id']).then((value) {
     if (value.statusCode == 200) {
       Get.find<RideController>().getFinalFare(message.data['ride_request_id'], tripBookingId: Get.find<RideController>().tripDetail!.bookings![0].bookingId!).then((value) {
         if (value.statusCode == 200) {
           Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
           Get.to(() => const PaymentReceivedScreen());
         }
       });
     }
   });
 }

 void _whenCustomerBidAccept(RemoteMessage message){
   Get.find<RideController>().ongoingTripList().then((value){
     if((Get.find<RideController>().ongoingTrip ?? []).length <= 1){
       Get.find<RideController>().getRideDetails(message.data['ride_request_id']).then((value) {
         if (value.statusCode == 200) {
           Get.find<RideController>().enterTripState(RideState.outForPickup);
           Get.find<RideController>().updateRoute(false, notify: true);
           HomeScreenHelper.openMapScreen();
         }
       });

     }else{
       if(Get.currentRoute == '/RideRequestScreen'){
         Get.back();
       }
     }
   });
 }

 void _whenRidePaymentSuccess(RemoteMessage message){
   Get.find<RideController>().ongoingTripList().then((value){
     if((Get.find<RideController>().ongoingTrip ?? []).isEmpty){
       Get.find<RideController>().getRideDetails(message.data['ride_request_id']).then((value) {
         if (value.statusCode == 200) {
           if (Get.find<SplashController>().config!.reviewStatus!) {
             Get.offAll(() => ReviewThisCustomerScreen(tripId: message.data['ride_request_id'], tripBookingId: Get.find<RideController>().tripDetail!.bookings![0].bookingId!));
           } else {
             Get.offAll(() => const DashboardScreen());
           }
         }
       });

     }else{
       Get.offAll(()=> const RideListScreen());
     }
   });
 }

 void _whenCustomerCancelTrip(RemoteMessage message){
   if(Get.find<RideController>().tripDetail?.id == message.data['ride_request_id']){
     Get.find<SafetyAlertController>().cancelDriverNeedSafetyStream();
     Get.find<RideController>().getPendingRideRequestList(1).then((value) {
       // Navigate first, then clear the trip, so the outgoing MapScreen never rebuilds with a null trip.
       if (value.statusCode == 200) {
         Get.offAll(() => const DashboardScreen());
         Get.find<RiderMapController>().setRideCurrentState(RideState.initial);
         Get.find<RideController>().clearTripDetailAfterNavigation();
       }
     });

   }else{
     Get.find<RideController>().ongoingTripList();
     Get.find<RideController>().getPendingRideRequestList(1);
   }
 }

 void _whenDriverLevelUp(RemoteMessage message){
   Get.find<ProfileController>().getProfileLevelInfo();
   showDialog(
     context: Get.context!,
     barrierDismissible: false,
     builder: (_) => LevelCongratulationsDialogWidget(
       levelName: message.data['next_level'],
       rewardType: message.data['reward_type'],
       reward: message.data['reward_amount'],
     ),
   );
 }

void _whenParcelAmountDeducted(RemoteMessage message){
  final RideController rideController = Get.find<RideController>();
  bool isShowBottomSheet = ((rideController.ongoingRideList?.length ?? 0) == 0) && ((rideController.parcelListModel?.totalSize ?? 0) == 0 );

  if(isShowBottomSheet) {
    showModalBottomSheet(context: Get.context!, builder: (ctx)=> RefundAlertBottomSheet(
      title: message.data['title'],
      description: message.data['body'],
      tripId: message.data['ride_request_id'],
    ));
  }else {
    /// Add the refund data to show dialog after complete ongoing ride
    Get.find<SplashController>().addLastReFoundData(message.data);
  }
}