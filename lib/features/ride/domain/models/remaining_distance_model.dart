class RemainingDistanceModel {
  double? distance;
  String? distanceText;
  String? duration;
  int? durationSec;
  String? status;
  String? driveMode;
  String? encodedPolyline;
  bool? isPicked;
  bool? isDrop;
  String? durationInTraffic;
  int? durationInTrafficSec;
  List<BookingWiseDistance>? bookingWiseDistance;
  NextStop? nextStop;

  RemainingDistanceModel(
      {this.distance,
        this.distanceText,
        this.duration,
        this.durationSec,
        this.status,
        this.driveMode,
        this.encodedPolyline,
        this.isPicked,
        this.isDrop,
        this.durationInTrafficSec,
        this.durationInTraffic,
        this.bookingWiseDistance,
        this.nextStop
      });

  RemainingDistanceModel.fromJson(Map<String, dynamic> json) {
    distance = double.tryParse(json['distance'].toString());
    distanceText = json['distance_text'];
    duration = json['duration'];
    durationSec = _parseSeconds(json['duration_sec']);
    status = json['status'];
    driveMode = json['drive_mode'];
    encodedPolyline = json['encoded_polyline'];
    isPicked = json['is_picked'] != null ? (json['is_picked'].toString() == '1' || json['is_picked'].toString() == 'true') : null;
    isDrop = json['is_dropped'] != null ? (json['is_dropped'].toString() == '1' || json['is_dropped'].toString() == 'true') : null;
    durationInTraffic = json['duration_in_traffic'];
    durationInTrafficSec = _parseSeconds(json['duration_in_traffic_sec']);
    nextStop = json['next_stop'] != null ? NextStop.fromJson(json['next_stop']) : null;
    if (json['bookings'] != null) {
      bookingWiseDistance = <BookingWiseDistance>[];
      json['bookings'].forEach((v) {
        bookingWiseDistance!.add(BookingWiseDistance.fromJson(v));
      });
    }
  }

  /// The route of one passenger's booking, matched by id (the list order can differ from the trip's bookings).
  BookingWiseDistance? routeForBooking(String? bookingId) {
    if (bookingId == null || bookingId.isEmpty) return null;
    for (final BookingWiseDistance bookingRoute in bookingWiseDistance ?? []) {
      if (bookingRoute.bookingId == bookingId) return bookingRoute;
    }
    return null;
  }
}

/// Seconds can arrive as int, double or string; anything else becomes null instead of throwing.
int? _parseSeconds(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.round();
  return num.tryParse(value.toString())?.round();
}

class BookingWiseDistance {
  String? bookingId;
  String? currentStatus;
  double? distance;
  String? distanceText;
  String? duration;
  int? durationSec;
  String? durationInTraffic;
  int? durationInTrafficSec;
  String? status;
  String? driveMode;
  String? encodedPolyline;
  String? nextStopLabel;

  BookingWiseDistance(
      {this.bookingId,
        this.currentStatus,
        this.distance,
        this.distanceText,
        this.duration,
        this.durationSec,
        this.durationInTraffic,
        this.durationInTrafficSec,
        this.status,
        this.driveMode,
        this.encodedPolyline,
        this.nextStopLabel});

  BookingWiseDistance.fromJson(Map<String, dynamic> json) {
    bookingId = json['booking_id'];
    currentStatus = json['current_status'];
    distance = double.tryParse('${json['distance']}');
    distanceText = json['distance_text'];
    duration = json['duration'];
    durationSec = _parseSeconds(json['duration_sec']);
    durationInTraffic = json['duration_in_traffic'];
    durationInTrafficSec = _parseSeconds(json['duration_in_traffic_sec']);
    status = json['status'];
    driveMode = json['drive_mode'];
    encodedPolyline = json['encoded_polyline'];
    nextStopLabel = json['next_stop'] is Map ? json['next_stop']['label']?.toString() : null;
  }
}

class NextStop {
  String? label;
  double? distance;
  String? distanceText;
  String? duration;
  int? durationSec;
  String? durationInTraffic;
  int? durationInTrafficSec;

  NextStop({
    this.label,
    this.distance,
    this.distanceText,
    this.duration,
    this.durationSec,
    this.durationInTraffic,
    this.durationInTrafficSec
  });

  NextStop.fromJson(Map<String, dynamic> json) {
    label = json['label'];
    distance = double.tryParse('${json['distance']}');
    distanceText = json['distance_text'];
    duration = json['duration'];
    durationSec = _parseSeconds(json['duration_sec']);
    durationInTraffic = json['duration_in_traffic'];
    durationInTrafficSec = _parseSeconds(json['duration_in_traffic_sec']);
  }
}
