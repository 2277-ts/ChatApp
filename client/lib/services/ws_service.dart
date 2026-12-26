import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config.dart';
import '../models/message.dart';

class WsService {
  WebSocketChannel? _channel;
  bool _connected = false;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  final _controller = StreamController<MessageModel>.broadcast();

  /// 实时消息广播流（断线重连后依然有效）
  Stream<MessageModel> get messages => _controller.stream;

  bool get isConnected => _connected;

  /// 连接 WebSocket（失败后 3 秒自动重连）
  Future<void> connect() async {
    if (_connected) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) return;

    try {
      final channel = WebSocketChannel.connect(
        Uri.parse('${AppConfig.wsUrl}/ws?token=$token'),
      );
      _channel = channel;
      _connected = true;
      _startHeartbeat();
      channel.stream.listen(
        (data) {
          try {
            final json = jsonDecode(data as String);
            if (json is! Map) return;
            if (json['type'] == 'pong') return;
            _controller.add(MessageModel.fromJson(Map<String, dynamic>.from(json)));
          } catch (e) {
            print('WS 消息解析失败: $e');
          }
        },
        onDone: _handleDisconnected,
        onError: (_) => _handleDisconnected(),
        cancelOnError: true,
      );
    } catch (e) {
      print('WS 连接失败: $e');
      _handleDisconnected();
    }
  }

  void _handleDisconnected() {
    _connected = false;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _channel = null;
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 3), () {
      _reconnectTimer = null;
      connect();
    });
  }

  /// 断开连接
  void disconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _channel?.sink.close();
    _channel = null;
    _connected = false;
  }

  /// 发送消息（通过 WebSocket）
  void sendMessage(int receiverId, String content, {String type = 'text'}) {
    if (!_connected || _channel == null) return;
    _channel!.sink.add(jsonEncode({
      'receiver_id': receiverId,
      'content': content,
      'type': type,
    }));
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_connected && _channel != null) {
        _channel!.sink.add(jsonEncode({'type': 'ping'}));
      }
    });
  }
}
