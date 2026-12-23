import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models.dart';
import 'api_service.dart';

/// Connects to wss://posture-monitor.duckdns.org/ws/notifications/ and reconnects if dropped.
class WsService {
  final void Function(bool connected) onConnectionChanged;
  final void Function(PostureStatus status) onStatus;
  final void Function(LiveAlert alert) onAlert;
  final void Function(bool piConnected) onDeviceChanged;
  final void Function(CommandResult result) onCommandResult;
  final void Function(PostureSnapshot snapshot) onSnapshot;

  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  Timer? _reconnectTimer;
  bool _disposed = false;

  WsService({
    required this.onConnectionChanged,
    required this.onStatus,
    required this.onAlert,
    required this.onDeviceChanged,
    required this.onCommandResult,
    required this.onSnapshot,
  });

  Uri get _wsUri => Uri.parse('wss://${ApiService.baseHost}/ws/notifications/');

  void connect() {
    if (_disposed) return;
    _cleanupChannel();

    try {
      _channel = WebSocketChannel.connect(_wsUri);
      onConnectionChanged(true);

      _sub = _channel!.stream.listen(
        (rawMessage) {
          final map = jsonDecode(rawMessage as String) as Map<String, dynamic>;
          final type = map['type'] as String?;

          if (type == 'snapshot') {
            onSnapshot(PostureSnapshot.fromJson(map));
            return;
          }

          final data = map['data'] as Map<String, dynamic>?;
          if (data == null) return;

          if (type == 'status') {
            onStatus(PostureStatus.fromJson(data));
          } else if (type == 'alert') {
            onAlert(LiveAlert.fromJson(data));
          } else if (type == 'device') {
            onDeviceChanged(data['connected'] == true);
          } else if (type == 'command_result') {
            onCommandResult(CommandResult.fromJson(data));
          }
        },
        onError: (_) => _scheduleReconnect(),
        onDone: () => _scheduleReconnect(),
      );
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    onConnectionChanged(false);
    onDeviceChanged(false);
    _cleanupChannel();
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 3), connect);
  }

  void _cleanupChannel() {
    _sub?.cancel();
    _sub = null;
    _channel?.sink.close();
    _channel = null;
  }

  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _cleanupChannel();
  }
}