import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models.dart';

/// Thin REST client pointing directly to the deployed backend.
class ApiService {
  static const String baseHost = 'posture-monitor.duckdns.org';

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.https(baseHost, path, query);

  /// GET /api/health/ -> returns true if backend responds with {"ok": true}
  Future<bool> checkHealth() async {
    try {
      final res = await http.get(_uri('/api/health/')).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return data['ok'] == true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// GET /api/device/ -> returns true if the Pi is currently connected to /ws/device/
  Future<bool> fetchDeviceConnected() async {
    final res = await http.get(_uri('/api/device/')).timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) return false;
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return data['connected'] == true;
  }

  /// POST /api/commands/ -> sends 'calibrate_camera' or 'calibrate_distance' to the Pi
  Future<void> sendCommand(String command) async {
    final res = await http
        .post(
          _uri('/api/commands/'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'command': command}),
        )
        .timeout(const Duration(seconds: 6));

    if (res.statusCode == 202) return;

    final body = res.body.isNotEmpty ? jsonDecode(res.body) : {};
    final detail = body is Map && body['detail'] != null
        ? body['detail'].toString()
        : 'Command failed (${res.statusCode})';
    throw Exception(detail);
  }

  /// GET /api/events/?limit=50&kind=...
  Future<List<AlertEvent>> fetchEvents({String? kind, int limit = 50}) async {
    final query = <String, String>{'limit': '$limit'};
    if (kind != null && kind.isNotEmpty) {
      query['kind'] = kind;
    }
    final res = await http.get(_uri('/api/events/', query)).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception('Failed to load events (${res.statusCode})');
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list.map((e) => AlertEvent.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /api/snapshots/?event_id=...
  Future<List<PostureSnapshot>> fetchSnapshots({String? eventId}) async {
    final query = <String, String>{};
    if (eventId != null && eventId.isNotEmpty) {
      query['event_id'] = eventId;
    }
    final res = await http
        .get(_uri('/api/snapshots/', query.isEmpty ? null : query))
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception('Failed to load snapshots (${res.statusCode})');
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list.map((e) => PostureSnapshot.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /api/summary/?granularity=hour|day
  Future<List<SummaryBucket>> fetchSummary({required String granularity}) async {
    final res = await http
        .get(_uri('/api/summary/', {'granularity': granularity}))
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception('Failed to load summary (${res.statusCode})');
    }
    final list = jsonDecode(res.body) as List<dynamic>;
    return list.map((e) => SummaryBucket.fromJson(e as Map<String, dynamic>)).toList();
  }
}