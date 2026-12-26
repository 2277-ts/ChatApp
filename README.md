# ChatApp

一个支持实时消息、好友和朋友圈的聊天应用：Flutter 客户端 + FastAPI 后端 + WebSocket 长连接。

- **网页版**：https://chat.twocreate.cn （演示账号 `alice / alice123`）
- **Android APK**：https://seen.twocreate.cn/downloads/chatapp.apk

## 功能

- **账号**：注册、登录、JWT 鉴权，密码 bcrypt 加密存储
- **好友**：搜索用户、发送好友申请、同意 / 拒绝
- **消息**：文字、图片、语音、视频四种消息类型，会话列表实时刷新
- **朋友圈**：动态发布、点赞、评论
- **资料**：个人资料编辑

## 技术栈

| 层 | 选型 |
| --- | --- |
| 客户端 | Flutter + Dart（Android / iOS / Web） |
| 状态管理 | Provider |
| 网络 | Dio + WebSocket |
| 服务端 | FastAPI + SQLAlchemy 2.0 |
| 数据库 | SQLite（默认）/ PostgreSQL |
| 鉴权 | JWT（HS256，7 天） |

## 目录

```
client/             Flutter 客户端（lib/ 下是业务代码）
backend/            FastAPI 后端（app/ 下是路由、模型、校验）
backend/seed.py     演示数据
railway.toml        Railway 部署配置
render.yaml         Render 部署配置
```

## 本地运行

```bash
# 后端
cd backend
pip install -r requirements.txt
python seed.py
python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000

# 客户端
cd client
flutter pub get
flutter run
```

客户端请求地址在 `client/lib/config.dart` 里改（模拟器用 `10.0.2.2:8000`，真机用电脑局域网 IP，线上环境改成后端域名）。

演示账号：`alice / alice123`、`bob / bob123`、`charlie / charlie123`

## 现在到哪一步

前后端功能打通，代码已整理开源；**尚未部署上线**。上线前要处理：文件存储（现在存本地）、消息持久化顺序、WebSocket 断线重连的可靠性。
