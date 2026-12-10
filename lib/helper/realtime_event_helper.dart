import 'dart:async';
import 'dart:collection';

import 'package:get/get.dart';
import 'package:ride_sharing_user_app/data/api_client.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';

/// Socket first, push as fallback (backend docs/realtime-contract.md).
///
/// The same server-side change (one `event_id`) can reach the app over two socket channels and
/// once more as a push. [markHandled] records the ids already handled (the last [_maxIds], at most
/// [_maxAge] old), so each change is handled once. Socket events are confirmed with [ack]: the
/// server then skips the fallback push. Acks are batched (~300 ms) and fire and forget.
class RealtimeEventHelper {
  RealtimeEventHelper._();

  static const int _maxIds = 200;
  static const Duration _maxAge = Duration(minutes: 10);
  static const Duration _ackDelay = Duration(milliseconds: 300);
  static const int _maxIdsPerAck = 50;

  /// Insertion-ordered: the first entry is the oldest.
  static final LinkedHashMap<String, DateTime> _handled = LinkedHashMap<String, DateTime>();
  static final List<String> _pendingAcks = [];
  static Timer? _ackTimer;

  /// The event id of a socket payload or push data, or '' when it has none (older backend).
  static String eventIdOf(Map<dynamic, dynamic> data) {
    final dynamic id = data['event_id'];
    return id == null ? '' : '$id'.trim();
  }

  static bool isHandled(String eventId) {
    if (eventId.isEmpty) return false;
    _evictOld();
    return _handled.containsKey(eventId);
  }

  /// Records [eventId] as handled. Returns false when it already was (a duplicate to skip).
  static bool markHandled(String eventId) {
    if (eventId.isEmpty) return true;
    _evictOld();
    if (_handled.containsKey(eventId)) return false;
    _handled[eventId] = DateTime.now();
    while (_handled.length > _maxIds) {
      _handled.remove(_handled.keys.first);
    }
    return true;
  }

  static void _evictOld() {
    final DateTime now = DateTime.now();
    while (_handled.isNotEmpty && now.difference(_handled.values.first) > _maxAge) {
      _handled.remove(_handled.keys.first);
    }
  }

  /// Queues an ack for a handled socket event; acks arriving within [_ackDelay] go in one call.
  static void ack(String eventId) {
    if (eventId.isEmpty || _pendingAcks.contains(eventId)) return;
    _pendingAcks.add(eventId);
    _ackTimer ??= Timer(_ackDelay, _flushAcks);
  }

  static void _flushAcks() {
    _ackTimer = null;
    if (_pendingAcks.isEmpty) return;
    final List<String> ids = List<String>.from(_pendingAcks);
    _pendingAcks.clear();

    if (!Get.isRegistered<ApiClient>()) return;
    final ApiClient apiClient = Get.find<ApiClient>();
    if ((apiClient.sharedPreferences.getString(AppConstants.token) ?? '').isEmpty) return;

    for (int start = 0; start < ids.length; start += _maxIdsPerAck) {
      final List<String> chunk = ids.sublist(start, (start + _maxIdsPerAck).clamp(0, ids.length));
      // Fire and forget: on failure (or an older backend's 404) the push simply arrives.
      unawaited(apiClient.postData(AppConstants.realtimeAckUri, {'event_ids': chunk}));
    }
  }
}
