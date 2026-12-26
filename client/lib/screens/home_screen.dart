import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../providers/friend_provider.dart';
import 'chat_list_screen.dart';
import 'friends_screen.dart';
import 'moments_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  Timer? _pollTimer;
  int _lastShownIncomingId = -1;
  int _lastReqCount = 0;
  late ChatProvider _chat;
  late FriendProvider _friend;

  static const _pages = [
    ChatListScreen(),
    FriendsScreen(),
    MomentsScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _chat = context.read<ChatProvider>();
    _friend = context.read<FriendProvider>();
    _chat.addListener(_onChatChanged);
    _friend.addListener(_onFriendChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = context.read<AuthProvider>().user?.id ?? 0;
      _chat.setMyUserId(uid);
      _friend.loadFriendRequests();
      _friend.loadFriends();
      _chat.loadConversations();
      _chat.initWs();
    });

    // 定时刷新好友申请与会话列表（收到的请求/新消息会有角标和提示）
    _pollTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      _friend.loadFriendRequests();
      _chat.loadConversations();
    });
  }

  void _onChatChanged() {
    final msg = _chat.latestIncoming;
    if (msg != null && msg.id != _lastShownIncomingId) {
      _lastShownIncomingId = msg.id;
      final name = displayName(msg.senderName, '好友');
      _showSnack('$name 发来新消息：${msg.content ?? ''}');
    }
  }

  void _onFriendChanged() {
    final count = _friend.friendRequests.length;
    if (count > _lastReqCount) {
      _lastReqCount = count;
      _showSnack('收到新的好友申请');
    } else if (count < _lastReqCount) {
      _lastReqCount = count;
    }
  }

  void _showSnack(String text) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _chat.removeListener(_onChatChanged);
    _friend.removeListener(_onFriendChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<ChatProvider>().unreadCount;
    final pending = context.watch<FriendProvider>().friendRequests.length;

    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.chat),
            ),
            label: '消息',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pending > 0,
              label: Text('$pending'),
              child: const Icon(Icons.people_alt_outlined),
            ),
            label: '通讯录',
          ),
          const NavigationDestination(icon: Icon(Icons.explore), label: '动态'),
          const NavigationDestination(icon: Icon(Icons.person), label: '我的'),
        ],
      ),
    );
  }
}
