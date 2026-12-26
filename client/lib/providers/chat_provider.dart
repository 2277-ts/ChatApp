import 'dart:async';

import 'package:flutter/material.dart';

import '../models/message.dart';
import '../services/api_service.dart';
import '../services/ws_service.dart';

class ChatProvider extends ChangeNotifier {
  final ApiService _api = ApiService();
  final WsService _ws = WsService();

  List<MessageModel> _messages = [];
  List<Map<String, dynamic>> _conversations = [];
  bool _loading = false;
  StreamSubscription? _wsSubscription;
  int _myUserId = 0;
  int? _currentChatUserId;
  int _unreadCount = 0;
  MessageModel? _latestIncoming;

  List<MessageModel> get messages => _messages;
  List<Map<String, dynamic>> get conversations => _conversations;
  bool get loading => _loading;
  WsService get ws => _ws;
  int get unreadCount => _unreadCount;
  MessageModel? get latestIncoming => _latestIncoming;

  void setMyUserId(int id) {
    _myUserId = id;
  }

  /// 初始化 WebSocket（可重复调用，不会重复订阅）
  Future<void> initWs() async {
    _wsSubscription ??= _ws.messages.listen(_onWsMessage);
    await _ws.connect();
  }

  void _onWsMessage(MessageModel msg) {
    final inCurrentChat = _currentChatUserId != null &&
        (msg.senderId == _currentChatUserId ||
            msg.receiverId == _currentChatUserId);

    if (inCurrentChat) {
      if (!_messages.any((m) => m.id == msg.id)) {
        _messages.add(msg);
      }
      notifyListeners();
    }

    if (msg.senderId != _myUserId) {
      _latestIncoming = msg;
      if (!inCurrentChat) {
        _unreadCount += 1;
        notifyListeners();
      }
    }

    loadConversations();
  }

  void setCurrentChat(int? userId) {
    _currentChatUserId = userId;
    if (userId != null && _unreadCount != 0) {
      _unreadCount = 0;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _wsSubscription?.cancel();
    _ws.disconnect();
    super.dispose();
  }

  /// 加载会话列表
  Future<void> loadConversations() async {
    try {
      final raw = await _api.getConversations();
      _conversations = raw.cast<Map<String, dynamic>>();
      notifyListeners();
    } catch (e) {
      print('加载会话失败: $e');
    }
  }

  /// 加载聊天历史
  Future<void> loadMessages(int userId) async {
    _loading = true;
    _currentChatUserId = userId;
    _unreadCount = 0;
    notifyListeners();

    try {
      _messages = await _api.getMessageHistory(userId);
    } catch (e) {
      print('加载消息失败: $e');
    }

    _loading = false;
    notifyListeners();
  }

  /// 通过 REST API 发送消息
  Future<void> sendMessage(int receiverId, String content,
      {String type = 'text'}) async {
    try {
      final msg = await _api.sendMessage(receiverId, content, type);
      if (!_messages.any((m) => m.id == msg.id)) {
        _messages.add(msg);
        notifyListeners();
      }
    } catch (e) {
      print('发送消息失败: $e');
    }
  }

  /// 发送消息：WS 在线走长连接，断线时退化为 REST 接口，避免消息发不出去
  Future<void> sendMessageWs(int receiverId, String content,
      {String type = 'text'}) async {
    if (_ws.isConnected) {
      _ws.sendMessage(receiverId, content, type: type);
    } else {
      await sendMessage(receiverId, content, type: type);
    }
    loadConversations();
  }

  /// 上传文件并发送
  Future<void> sendFile(int receiverId, String filePath,
      {String type = 'image'}) async {
    try {
      final url = await _api.uploadFile(filePath);
      await sendMessageWs(receiverId, url, type: type);
    } catch (e) {
      print('上传文件失败: $e');
    }
  }
}
