# Lukice POS 5.0 管理端

Flutter 管理端，对接本仓库 `server/` REST API。与商户 POS 账号不通。

```bash
cd admin_app
flutter pub get
flutter test
flutter run
```

功能目录见 `lib/nav/admin_catalog.dart`。Server 地址打包装进包内，登录不用填。

```bash
# 本机（默认 http://127.0.0.1:8090）
flutter run

# 上线包：换成 5.0 Server 公网/内网地址
flutter build apk --release --dart-define=ADMIN_BASE_URL=http://<5.0-server>:8090
flutter build linux --release --dart-define=ADMIN_BASE_URL=http://<5.0-server>:8090
```
