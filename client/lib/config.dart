/// 后端 API 地址
// 开发环境：用电脑 IP，手机连同一局域网就能访问
// 生产环境：改成你的服务器域名
class AppConfig {
  // 线上环境
  static const String baseUrl = 'https://chat.twocreate.cn';

  static const String wsUrl = 'wss://chat.twocreate.cn';

  // 局域网真机测试：
  // static const String baseUrl = 'http://10.200.65.152:8000';
  // static const String wsUrl = 'ws://10.200.65.152:8000';
}
