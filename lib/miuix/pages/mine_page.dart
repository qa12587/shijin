/// 我的：外观档、后端运行状态、关于 —— 三张 Miuix 卡片。
///
/// 验证版刻意只留「真的能用」的开关：外观档会立刻改主题；接口自检会真的打
/// 一次后端；其余入口（阅读器、下载、同步、插件）都还没接进来，一个也不摆。
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_miuix/miuix.dart';

import '../../services/api_client.dart';
import '../../services/app_build_info.dart';
import '../../services/backend_service.dart';
import '../app.dart';
import '../shell.dart';

class MinePage extends StatefulWidget {
  const MinePage({
    super.key,
    required this.currentIndex,
    required this.onSelectTab,
  });

  final int currentIndex;
  final ValueChanged<int> onSelectTab;

  @override
  State<MinePage> createState() => _MinePageState();
}

class _MinePageState extends State<MinePage> {
  final MiuixSnackbarHostState _snackbar = MiuixSnackbarHostState();

  Timer? _heartbeat;
  String _healthLabel = '点一下真的打一次本地接口';
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    // 后端状态是会自己变化的（核心可能还在起、或已经挂），定时刷一下就够。
    _heartbeat = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _heartbeat?.cancel();
    super.dispose();
  }

  Future<void> _checkHealth() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _healthLabel = '正在自检…';
    });
    try {
      final ok = await ApiClient.instance.health();
      if (!mounted) return;
      setState(() {
        _checking = false;
        _healthLabel = ok ? '正常：本地接口有响应' : '接口返回了失败';
      });
      await _snackbar.showSnackbar(ok ? '接口自检通过' : '接口自检失败');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _healthLabel = '自检异常：$error';
      });
      await _snackbar.showSnackbar('接口自检异常');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = MiuixTheme.of(context);
    final backend = BackendService.instance;
    final running = backend.isRunning;
    final mode = AppearanceStore.instance.mode.value;

    return MiuixTabScaffold(
      currentIndex: widget.currentIndex,
      onSelectTab: widget.onSelectTab,
      snackbarHost: MiuixSnackbarHost(state: _snackbar),
      topBar: const MiuixSmallTopAppBar(title: '我的'),
      content: (padding) => Padding(
        padding: EdgeInsets.only(top: padding.top),
        child: ListView(
          padding: EdgeInsets.only(bottom: padding.bottom + 28),
          children: [
            const MiuixSmallTitle('外观'),
            _card(
              children: [
                for (final entry in const [
                  (
                    mode: AppearanceMode.system,
                    title: '跟随系统',
                    summary: '随系统深色开关切换',
                  ),
                  (mode: AppearanceMode.light, title: '浅色', summary: '始终用浅色配色'),
                  (mode: AppearanceMode.dark, title: '深色', summary: '始终用深色配色'),
                ])
                  MiuixRadioButtonPreference(
                    title: entry.title,
                    summary: entry.summary,
                    selected: mode == entry.mode,
                    onClick: () =>
                        unawaited(AppearanceStore.instance.setMode(entry.mode)),
                  ),
              ],
            ),
            const MiuixSmallTitle('运行状态'),
            _card(
              children: [
                MiuixBasicComponent(
                  title: '后端核心',
                  summary: running
                      ? (backend.isLocalCoreRunning ? '本机核心已就绪' : '走远端回退线路')
                      : '未运行（页面会退化成错误态）',
                  startAction: Icon(
                    running
                        ? LucideIcons.circle_check
                        : LucideIcons.circle_alert,
                    size: 20,
                    color: running ? theme.colors.primary : theme.colors.error,
                  ),
                ),
                MiuixBasicComponent(
                  title: '接口地址',
                  summary: backend.baseUrl,
                  startAction: const Icon(LucideIcons.server_cog, size: 20),
                ),
                MiuixArrowPreference(
                  title: '接口自检',
                  summary: _healthLabel,
                  onClick: _checking ? null : () => unawaited(_checkHealth()),
                ),
              ],
            ),
            const MiuixSmallTitle('关于'),
            _card(
              children: [
                MiuixArrowPreference(
                  title: '什锦铺 · Miuix 界面版',
                  summary: AppBuildInfo.label,
                  onClick: () => unawaited(
                    _snackbar.showSnackbar('界面层用 Miuix 重写；数据与解析全部复用上游 Rust 核心'),
                  ),
                ),
                MiuixArrowPreference(
                  title: '这一版有什么',
                  summary: '首页 / 书架 / 我的',
                  onClick: () => unawaited(
                    _snackbar.showSnackbar('阅读器、播放器、下载、同步、插件都还没接进来'),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 14, 28, 0),
              child: Text(
                '这是界面验证版：配色、圆角、控件全部按 Miuix（HyperOS）规范重画，'
                '数据接口仍是原来的那套。确认「味道」对了之后，再把其余页面铺满。',
                style: theme.textStyles.footnote1.copyWith(
                  color: theme.colors.onSurfaceVariantSummary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required List<Widget> children}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: MiuixCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}
