/// 后端 API 地址
// 开发环境：用电脑 IP，手机连同一局域网就能访问
// 生产环境：改成你的服务器域名
class AppConfig {
  // 公网演示（面试用）
  static const String baseUrl = 'https://chat.twocreate.cn';

  static const String wsUrl = 'wss://chat.twocreate.cn';

  // 局域网真机测试：
  // static const String baseUrl = 'https://chat.twocreate.cn';
  // static const String wsUrl = 'wss://chat.twocreate.cn';
}


/// 安全显示名：昵称或用户名至少一个非空，否则返回 '?'
String displayName(String? nickname, String? username) {
  final n = (nickname ?? '').trim();
  if (n.isNotEmpty) return n;
  final u = (username ?? '').trim();
  return u.isNotEmpty ? u : '?';
}
