/// 应用外壳：Miuix 主题 → MaterialApp → 三页签外壳。
///
/// 外观档位只有三档（跟随系统 / 浅色 / 深色）。验证版不做主题包、不做自定义
/// 配色：Miuix 的默认 HyperOS 配色就是这一版的对外形象。
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_miuix/miuix.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'shell.dart';

/// 用户可选的外观档。
enum AppearanceMode { system, light, dark }

/// 外观档的本地存储。挂在 [ValueNotifier] 上，改一下就整棵树重建。
class AppearanceStore {
  AppearanceStore._();

  static final AppearanceStore instance = AppearanceStore._();

  static const _key = 'miuix.appearance_mode';

  final ValueNotifier<AppearanceMode> mode = ValueNotifier<AppearanceMode>(
    AppearanceMode.system,
  );

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      mode.value = AppearanceMode.values.firstWhere(
        (value) => value.name == raw,
        orElse: () => AppearanceMode.system,
      );
    } catch (_) {
      // 读不到就是默认档，不值得挡住启动。
    }
  }

  Future<void> setMode(AppearanceMode next) async {
    mode.value = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, next.name);
    } catch (_) {
      // 落盘失败只影响下次启动的默认值。
    }
  }
}

class ShijinMiuixApp extends StatelessWidget {
  const ShijinMiuixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppearanceMode>(
      valueListenable: AppearanceStore.instance.mode,
      builder: (context, mode, _) => MiuixThemeController(
        colorSchemeMode: switch (mode) {
          AppearanceMode.system => MiuixColorSchemeMode.system,
          AppearanceMode.light => MiuixColorSchemeMode.light,
          AppearanceMode.dark => MiuixColorSchemeMode.dark,
        },
        child: const _MaterialHost(),
      ),
    );
  }
}

/// Miuix 主题要包在 MaterialApp 外面，MaterialApp 才能把明暗同步给系统
/// （状态栏图标、系统对话框）。
class _MaterialHost extends StatelessWidget {
  const _MaterialHost();

  @override
  Widget build(BuildContext context) {
    final theme = MiuixTheme.of(context);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '什锦铺',
      theme: ThemeData(
        useMaterial3: true,
        brightness: theme.brightness,
        scaffoldBackgroundColor: theme.colors.surface,
        colorScheme: ColorScheme.fromSeed(
          seedColor: theme.colors.primary,
          brightness: theme.brightness,
        ),
      ),
      home: const MiuixShell(),
    );
  }
}
