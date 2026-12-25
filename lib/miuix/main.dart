/// 什锦铺 Miuix —— 界面层重建版。
///
/// 地基仍是上游那套闭源 Rust 核心 + 本地 `/api/v1/*` 接口（`lib/services/`、
/// `lib/models/`、`lib/src/rust/`），这里只把**界面**换成 Miuix（HyperOS 风格）
/// 从零写的一份：`lib/miuix/`。
///
/// 与 `lib/main.dart`（原始界面）并列存在，互不引用：
///
///     flutter build apk --release --target=lib/miuix/main.dart
///
/// 验证版只做三个页面：首页 / 书架 / 我的。
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/app_log.dart';
import '../services/backend_service.dart';
import '../services/home_feed_cache.dart';
import '../services/library_store.dart';
import '../services/shelf_store.dart';
import 'app.dart';

Future<void> main() async {
  await runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      AppLog.instance.install();
      unawaited(AppLog.instance.startPersistence());

      await _prepareLocalData();

      // Rust 核心在本进程内启动：数据接口全部经它转发，FFI 与本地 HTTP
      // 是它的两条出口。启动失败不挡界面，页面自己退化成错误态。
      unawaited(
        BackendService.instance.start().catchError((
          Object error,
          StackTrace stack,
        ) {
          AppLog.e('miuix', '后端核心启动失败', error: error, stack: stack);
        }),
      );

      runApp(const ProviderScope(child: ShijinMiuixApp()));
    },
    (Object error, StackTrace stack) {
      AppLog.e('zone', '未捕获异步异常', error: error, stack: stack);
    },
  );
}

/// 界面第一帧之前必须就绪的本地数据：书架与阅读历史是首页卡片点开后的落点，
/// 缺了就会「点了没反应」。其余可选数据（首页快照缓存等）不挡启动。
Future<void> _prepareLocalData() async {
  await Hive.initFlutter();
  await SharedPreferences.getInstance();
  await ShelfStore.instance.init();
  await LibraryStore.instance.init();
  await AppearanceStore.instance.load();

  // 首页 feed 的磁盘快照：读不到就退化成「先加载再显示」，不挡启动。
  unawaited(
    () async {
      HomeFeedCache.hiveReady = true;
      await HomeFeedCache.instance.warmUp();
    }().catchError((Object error, StackTrace stack) {
      AppLog.w('miuix', '首页快照缓存不可用，已跳过', error: error, stack: stack);
    }),
  );
}
