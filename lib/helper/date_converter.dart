
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class DateConverter {

  static String formatDate(DateTime dateTime) {
    return DateFormat('yyyy-MM-dd hh:mm:ss a').format(dateTime);
  }

  static String dateToTimeOnly(DateTime dateTime) {
    return DateFormat(_timeFormatter()).format(dateTime);
  }

  static String dateToDateAndTime(DateTime dateTime) {
    return DateFormat('yyyy-MM-dd HH:mm').format(dateTime);
  }

  static String dateToDateAndTimeAm(DateTime dateTime) {
    return DateFormat('yyyy-MM-dd ${_timeFormatter()}').format(dateTime);
  }

  /// A date from the server in local time. `created_at`-style values are UTC ISO strings
  /// ("2026-10-21T21:08:19.000000Z") and are converted to local time; ride times
  /// ("2026-10-22 03:11:28") are already wall-clock times and are kept as they are.
  static DateTime parseServerDateTime(String dateTime) {
    final DateTime? parsed = DateTime.tryParse(dateTime.trim());
    if (parsed == null) return DateFormat('yyyy-MM-dd HH:mm:ss').parse(dateTime);
    return parsed.isUtc ? parsed.toLocal() : parsed;
  }

  /// The current app language for date formats, when intl has its date symbols (else English).
  static String get _dateLocale {
    final String code = Get.locale?.languageCode ?? 'en';
    try {
      return DateFormat.localeExists(code) ? code : 'en';
    } catch (_) {
      return 'en';
    }
  }

  static String _localized(String pattern, DateTime dateTime) {
    try {
      return DateFormat(pattern, _dateLocale).format(dateTime);
    } catch (_) {
      return DateFormat(pattern).format(dateTime);
    }
  }

  static String dateTimeStringToDateTime(String dateTime) {
    return DateFormat('dd MMM yyyy  ${_timeFormatter()}').format(parseServerDateTime(dateTime));
  }

  static String dateTimeStringToDateOnly(String dateTime) {
    return DateFormat('dd').format(parseServerDateTime(dateTime));
  }

  static String dateTimeStringToMonthAndYear(String dateTime) {
    return _localized('MMM, yyyy', parseServerDateTime(dateTime));
  }

  /// "22 Oct" in the app language, in local time.
  static String dateTimeStringToDayAndMonth(String dateTime) {
    return _localized('d MMM', parseServerDateTime(dateTime));
  }

  /// "2026" in local time.
  static String dateTimeStringToYear(String dateTime) {
    return _localized('yyyy', parseServerDateTime(dateTime));
  }

  static DateTime dateTimeStringToDate(String dateTime) {
    return parseServerDateTime(dateTime);
  }

  static DateTime isoStringToLocalDate(String dateTime) {
    return DateFormat('yyyy-MM-ddTHH:mm:ss.SSS').parse(dateTime,true).toLocal();
  }

  static String isoStringToLocalString(String dateTime) {
    return DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.parse(dateTime).toLocal());
  }

  static String isoStringToDateTimeString(String dateTime) {
    return DateFormat('dd MMM yyyy  ${_timeFormatter()}').format(isoStringToLocalDate(dateTime));
  }

  static String isoStringToLocalDateOnly(String dateTime) {
    return DateFormat('dd MMM yyyy').format(isoStringToLocalDate(dateTime));
  }

  static String stringToLocalDateOnly(String dateTime) {
    return _localized('dd MMM yyyy', parseServerDateTime(dateTime));
  }

  static String localDateToIsoString(DateTime dateTime) {
    return DateFormat('yyyy-MM-ddTHH:mm:ss.SSstringToLocalDateOnlyS').format(dateTime);
  }

  static String convertTimeToTime(String time) {
    return DateFormat(_timeFormatter()).format(DateFormat('HH:mm').parse(time));
  }

  static DateTime convertStringTimeToDate(String time) {
    return DateFormat('HH:mm').parse(time);
  }

  static String convertDateTimeToString(DateTime time) {
    return DateFormat('HH:mm').format(time);
  }


  static String isoDateTimeStringToLocalTime(String dateTime){
    return DateFormat(_timeFormatter()).format(isoStringToLocalDate(dateTime));
  }

  static String isoDateTimeStringToDifferentWithCurrentTime(String dateTime){
    DateTime messageTime = isoStringToLocalDate(dateTime);
    int minutes = DateTime.now().difference(messageTime).inMinutes;
    if(minutes <= 20){
      return '$minutes ${'min_ago'.tr}';
    }else if( minutes > 20 && minutes <= 1440){
      return DateFormat(_timeFormatter()).format(messageTime);
    }else if( minutes > 1440 && minutes <= 2880){
      return '${'yesterday'.tr}, ${DateFormat(_timeFormatter()).format(messageTime)}';
    }else{
      return isoStringToDateTimeString(dateTime);
    }
  }


  static String _timeFormatter() {
    return 'hh:mm a';
    // return Get.find<SplashController>().configModel.timeformat == '24' ? 'HH:mm' : 'hh:mm a';
  }

  static String convertFromMinute(int minMinute, {bool returnValue= false, bool returnType = false}) {
    int firstValue = minMinute;
    String type = 'min';
    if(minMinute >= 525600) {
      firstValue = (minMinute / 525600).floor();
      type = 'year';
    }else if(minMinute >= 43200) {
      firstValue = (minMinute / 43200).floor();
      type = 'month';
    }else if(minMinute >= 10080) {
      firstValue = (minMinute / 10080).floor();
      type = 'week';
    }else if(minMinute >= 1440) {
      firstValue = (minMinute / 1440).floor();
      type = 'day';
    }else if(minMinute >= 60) {
      firstValue = (minMinute / 60).floor();
      type = 'hour';
    }
    if(returnValue){
      return '$firstValue';
    }else if(returnType){
      return type.tr;
    }else{
      return '$firstValue ${type.tr}';
    }

  }

  static String localDateToIsoStringAMPM(DateTime dateTime) {
    return DateFormat('${_timeFormatter()} | d-MMM-yyyy ').format(dateTime.toLocal());
  }
  static String localToIsoString(DateTime dateTime) {
    return DateFormat('d MMMM, yyyy ').format(dateTime.toLocal());
  }

  static String isoDateTimeStringToDateOnly(String dateTime){
    return DateFormat('dd MMM yyyy').format(DateTime.parse(dateTime).toLocal());
  }

  static String isoStringToLocalDateAndMonthOnly(String dateTime) {
    return DateFormat('dd MMM yyyy').format(isoStringToLocalDate(dateTime));
  }

  static String localDateTimeToDateAndMonthOnly(DateTime dateTime) {
    return DateFormat('dd MMM yyyy').format(dateTime);
  }

  static String stringToLocalDateTime(String dateTime) {
    return DateFormat('dd/MM/yyyy - hh:mm a').format(parseServerDateTime(dateTime));
  }


  static String isoStringToTripDetailsDateTime(String dateTime) {
    return DateFormat('dd MMM yy, ${_timeFormatter()}').format(isoStringToLocalDate(dateTime));
  }

  static String stringDateTimeToTimeOnly(String dateTime) {
    return DateFormat(_timeFormatter()).format(parseServerDateTime(dateTime));
  }

  static String tripDetailsShowFormat(String dateTime) {
    return DateFormat('dd MMM yyyy, ${_timeFormatter()}').format(parseServerDateTime(dateTime));
  }

  /// A duration given in (fractional) minutes: "38 s", "4 min 38 s", "1 hr 05 min".
  static String formatMinutesDuration(double? minutes) {
    final int totalSeconds = ((minutes ?? 0) * 60).round();
    final int hours = totalSeconds ~/ 3600;
    final int mins = (totalSeconds % 3600) ~/ 60;
    final int secs = totalSeconds % 60;
    if (hours > 0) return '$hours ${'hr'.tr} ${mins.toString().padLeft(2, '0')} ${'min'.tr}';
    if (mins > 0) return secs > 0 ? '$mins ${'min'.tr} $secs ${'sec_short'.tr}' : '$mins ${'min'.tr}';
    return '$secs ${'sec_short'.tr}';
  }

  /// A time still to go (an ETA): "< 1 min", "4 min", "1 h 5 min".
  static String formatEta(int seconds) {
    if (seconds < 60) return '< 1 ${'min'.tr}';
    final int minutes = (seconds / 60).round();
    if (minutes < 60) return '$minutes ${'min'.tr}';
    final int rest = minutes % 60;
    return rest == 0 ? '${minutes ~/ 60} ${'hour_short'.tr}' : '${minutes ~/ 60} ${'hour_short'.tr} $rest ${'min'.tr}';
  }

  /// [formatEta] for a server duration text such as "12.34 min"; '' when it has no number.
  static String formatEtaFromMinutesText(String? text) {
    final double? minutes = double.tryParse((text ?? '').replaceAll(RegExp(r'[^0-9.]'), ''));
    return minutes == null ? '' : formatEta((minutes * 60).round());
  }

  /// Whole minutes of activity: "12 min" under an hour, "1h 07m" from an hour on.
  static String formatActivityMinutes(int minutes) {
    if (minutes < 60) return '$minutes ${'min'.tr}';
    return '${minutes ~/ 60}${'hour_short'.tr} ${(minutes % 60).toString().padLeft(2, '0')}${'minute_short'.tr}';
  }

  static int findTimeDifference(String dateTime){
    DateTime createTime = DateTime.parse(dateTime);

    return createTime.difference(DateTime.now()).inMinutes + 1;
  }

  static String getMinutesToDayHourMinutes(int value) {
    final duration = Duration(minutes: value);
    final days = duration.inDays;
    final hours = duration.inHours % 24;
    final minutes = duration.inMinutes % 60;

    return [
      if (days > 0) '$days ${'days'.tr}',
      if (hours > 0 || days > 0) '$hours ${'hours'.tr}',
      '$minutes ${'minute'.tr}'
    ].join(' ');
  }

}