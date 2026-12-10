class DriverAlertDetails {
  String? responseCode;
  String? message;
  int? totalSize;
  int? limit;
  int? offset;
  Data? data;
  List<String>? errors;

  DriverAlertDetails(
      {this.responseCode,
        this.message,
        this.totalSize,
        this.limit,
        this.offset,
        this.data,
        this.errors});

  DriverAlertDetails.fromJson(Map<String, dynamic> json) {
    responseCode = json['response_code'];
    message = json['message'];
    totalSize = json['total_size'] != null ? int.tryParse(json['total_size'].toString()) : null;
    limit = json['limit'] != null ? int.tryParse(json['limit'].toString()) : null;
    offset = json['offset'] != null ? int.tryParse(json['offset'].toString()) : null;
    data = json['data'] != null ? Data.fromJson(json['data']) : null;
    errors = json['errors'].cast<String>();
  }
}

class Data {
  String? id;
  String? alertLocation;
  List<String>? reason;
  String? comment;
  String? status;
  String? tripRequestId;
  String? sentBy;
  String? resolvedLocation;
  int? numberOfAlert;
  String? resolvedBy;
  String? tripStatusWhenMakeAlert;
  List<ReportedAgainst>? reportedAgainst;

  Data(
      {this.id,
        this.alertLocation,
        this.reason,
        this.comment,
        this.status,
        this.tripRequestId,
        this.sentBy,
        this.resolvedLocation,
        this.numberOfAlert,
        this.resolvedBy,
        this.tripStatusWhenMakeAlert,
        this.reportedAgainst,
      });

  Data.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    alertLocation = json['alert_location'];
    reason = json['reason'].cast<String>();
    comment = json['comment'];
    status = json['status'];
    tripRequestId = json['trip_request_id'];
    sentBy = json['sent_by'];
    resolvedLocation = json['resolved_location'];
    numberOfAlert = json['number_of_alert'] != null ? int.tryParse(json['number_of_alert'].toString()) : null;
    resolvedBy = json['resolved_by'];
    tripStatusWhenMakeAlert = json['trip_status_when_make_alert'];
    if(json['reported_against'] != null) {
      reportedAgainst = <ReportedAgainst>[];
      json['reported_against'].forEach((v) {
        reportedAgainst!.add(ReportedAgainst.fromJson(v));
      });
    }
  }
}

class ReportedAgainst {
  String? userId;
  String? userType;
  String? name;
  String? phone;
  String? profileImage;

  ReportedAgainst(
      {this.userId, this.userType, this.name, this.phone, this.profileImage});

  ReportedAgainst.fromJson(Map<String, dynamic> json) {
    userId = json['user_id'];
    userType = json['user_type'];
    name = json['name'];
    phone = json['phone'];
    profileImage = json['profile_image'];
  }
}

