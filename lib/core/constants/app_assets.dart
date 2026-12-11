/// Paths of the eBoleia Motorista design-system assets.
///
/// Legacy screen assets stay in `lib/util/images.dart` (`Images`); new
/// components use these constants.
class AppAssets {
  AppAssets._();

  static const String logo = 'assets/brand/logo_motorista.webp';
  static const String appIcon = 'assets/brand/app_icon.png';
  static const String steeringWheel = 'assets/brand/steering_wheel.svg';

  // Illustrations (PNG, from the brand kit)
  static const String illustrationLogin = 'assets/illustrations/auth/login.png';
  static const String illustrationSignUp = 'assets/illustrations/auth/signup.png';
  static const String illustrationOtp = 'assets/illustrations/auth/otp.png';
  static const String illustrationForgotPassword = 'assets/illustrations/auth/forgot_password.png';
  static const String emptyData = 'assets/illustrations/empty/no_data.png';
  static const String emptyTrip = 'assets/illustrations/empty/no_trip.png';
  static const String emptyNotification = 'assets/illustrations/empty/no_notification.png';
  static const String emptyTransaction = 'assets/illustrations/empty/no_transaction.png';
  static const String emptyMessage = 'assets/illustrations/empty/no_message.png';
  static const String emptyLocation = 'assets/illustrations/empty/no_location.png';
  static const String emptyPoint = 'assets/illustrations/empty/no_point.png';
  static const String statusWarning = 'assets/illustrations/status/warning.png';
  static const String statusUpdate = 'assets/illustrations/status/update.png';
  static const String statusMaintenance = 'assets/illustrations/status/maintenance.png';
}

/// SVG icons from `eBoleia_Motorista_Icons.zip`.
///
/// Only the black variant is bundled: [AppIcon] tints it to the orange,
/// white or any semantic colour, which renders exactly like the kit's
/// orange/white files without shipping three copies of each icon.
class AppIcons {
  AppIcons._();

  static const String _base = 'assets/icons/black';

  // Navigation
  static const String home = '$_base/navigation/home.svg';
  static const String activity = '$_base/navigation/activity.svg';
  static const String notification = '$_base/navigation/notification.svg';
  static const String profile = '$_base/navigation/profile.svg';
  static const String settings = '$_base/navigation/settings.svg';
  static const String menu = '$_base/navigation/menu.svg';
  static const String back = '$_base/navigation/back.svg';
  static const String forward = '$_base/navigation/forward.svg';
  static const String chevronRight = '$_base/navigation/chevron_right.svg';
  static const String check = '$_base/navigation/check.svg';
  static const String close = '$_base/navigation/close.svg';
  static const String logout = '$_base/navigation/logout.svg';
  static const String refresh = '$_base/navigation/refresh.svg';
  static const String search = '$_base/navigation/search.svg';
  static const String filter = '$_base/navigation/filter.svg';

  // Money
  static const String wallet = '$_base/payment/wallet.svg';
  static const String earnings = '$_base/payment/earnings.svg';
  static const String cash = '$_base/payment/cash.svg';
  static const String card = '$_base/payment/card.svg';
  static const String transaction = '$_base/payment/transaction.svg';
  static const String bonus = '$_base/payment/bonus.svg';
  static const String payout = '$_base/driver/payout.svg';

  // Driver
  static const String online = '$_base/driver/online.svg';
  static const String offline = '$_base/driver/offline.svg';
  static const String steeringWheel = '$_base/driver/steering_wheel.svg';
  static const String acceptRide = '$_base/driver/accept_ride.svg';
  static const String rejectRide = '$_base/driver/reject_ride.svg';
  static const String rideRequest = '$_base/driver/ride_request.svg';
  static const String driverLicense = '$_base/driver/driver_license.svg';
  static const String driverEarnings = '$_base/driver/earnings.svg';

  // Mobility & location
  static const String car = '$_base/mobility/car.svg';
  static const String bike = '$_base/mobility/bike.svg';
  static const String parcel = '$_base/mobility/parcel.svg';
  static const String route = '$_base/mobility/route.svg';
  static const String clock = '$_base/mobility/clock.svg';
  static const String distance = '$_base/mobility/distance.svg';
  static const String fare = '$_base/mobility/fare.svg';
  static const String from = '$_base/location/from.svg';
  static const String destination = '$_base/location/destination.svg';
  static const String currentLocation = '$_base/location/current_location.svg';
  static const String location = '$_base/location/location.svg';
  static const String map = '$_base/location/map.svg';

  // Communication, account & safety
  static const String message = '$_base/communication/message.svg';
  static const String support = '$_base/communication/support.svg';
  static const String call = '$_base/auth/call.svg';
  static const String eye = '$_base/auth/eye.svg';
  static const String eyeOff = '$_base/auth/eye_off.svg';
  static const String lock = '$_base/auth/lock.svg';
  static const String upload = '$_base/auth/upload.svg';
  static const String identity = '$_base/auth/identity.svg';
  static const String email = '$_base/auth/email.svg';
  static const String person = '$_base/auth/person.svg';
  static const String info = '$_base/safety/info.svg';
  static const String warning = '$_base/safety/warning.svg';
  static const String success = '$_base/safety/success.svg';
  static const String failed = '$_base/safety/failed.svg';
  static const String shieldCheck = '$_base/safety/shield_check.svg';
  static const String review = '$_base/preferences/review.svg';
}
