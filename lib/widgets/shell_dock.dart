import 'package:material_ui/material_ui.dart';

import '../services/shell_layout.dart';
import '../services/app_theme.dart';
import '../services/app_style_tokens.dart';
import '../services/frame_stats.dart';
import '../services/renderer_capabilities.dart';
import '../services/theme_package.dart';
import 'classic_shell_dock.dart';
import 'minimal_shell_dock.dart';
import 'miuix_shell_dock.dart';
import 'theme_package_dock.dart';
import 'wenku/src/performance_preferences.dart';

/// 主壳层底部导航的分派点。
///
/// 装了主题包 → `ThemePackageDock`（主题包自带导航形状）；
/// 极简 / 经典风格 → 各自的 dock；
/// 其余（档案、书斋）→ Miuix（HyperOS）底部导航栏 [MiuixShellDock]。
///
/// [staticMaterial] 仍由壳层传入（短剧视频流 / OLED 纯黑下不跑重特效），
/// 目前只被 `shellDockStaticMaterial` 的调用方用于页面侧判断。
class ShellDock extends StatelessWidget {
  const ShellDock({
    super.key,
    this.layout = const ShellLayout(),
    required this.selectedIndex,
    required this.onSelected,
    required this.overVideo,
    required this.staticMaterial,
    this.animating = false,
    this.showDrama = true,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// 短剧推荐频道背后是全屏视频流：dock 按深色外观绘制。
  final bool overVideo;

  /// 背后每帧都在变（视频流）或是 OLED 纯黑画布时，不跑实时折射/模糊，
  /// 改用上游轻量模式的同色底板。
  final bool staticMaterial;

  final bool animating;
  final bool showDrama;
  final ShellLayout layout;

  List<int> get _tabs => layout.visibleIds(showDrama);
  int get _displayIndex =>
      _tabs.indexOf(selectedIndex).clamp(0, _tabs.length - 1);
  void _selectDisplayIndex(int index) => onSelected(_tabs[index]);

  @override
  Widget build(BuildContext context) {
    // Record the dock build time for debug frame diagnostics.
    // release 下 enabled 恒假，连 Stopwatch 都不创建。
    if (!FrameStats.enabled) return _buildShell(context);
    final watch = Stopwatch()..start();
    final result = _buildShell(context);
    FrameStats.mark(
      'dock build ${watch.elapsedMicroseconds ~/ 1000}ms '
      'anim=$animating static=$staticMaterial overVideo=$overVideo',
    );
    return result;
  }

  Widget _buildShell(BuildContext context) {
    final presentation = Theme.of(context).extension<ThemePresentation>();
    final tokens = AppStyleTokens.of(context);
    final configured = presentation?.dock;
    final floating =
        layout.floating ?? configured?.floating ?? !tokens.isMinimal;
    final opaque =
        !PerformanceScope.of(context).blur ||
        MediaQuery.highContrastOf(context) ||
        oledActive() ||
        usesSoftwareGpuRendering;
    // Keep each built-in dock's native gestures whenever its shape supports
    // the requested appearance. A custom package owns its nav icons.
    if (!einkModeNotifier.value &&
        (presentation != null ||
            (layout.customDock && floating == tokens.isMinimal))) {
      return ThemePackageDock(
        layout: layout,
        spec: ThemeDockSpec(
          floating: floating,
          opacity: opaque
              ? 1
              : layout.opacity ??
                    configured?.opacity ??
                    (tokens.isMinimal
                        ? 1.0
                        : Theme.of(context).brightness == Brightness.dark
                        ? .72
                        : .82),
          bottomInset: layout.bottomInset ?? configured?.bottomInset ?? 0,
          position: configured?.position ?? 'center',
        ),
        navigation: presentation?.navigation ?? const ThemeNavigationSpec(),
        selectedIndex: selectedIndex,
        onSelected: onSelected,
        showDrama: showDrama,
        overVideo: overVideo,
      );
    }
    if (tokens.isMinimal) {
      return MinimalShellDock(
        tabs: _tabs,
        opacity: opaque ? 1 : layout.opacity,
        bottomInset: layout.bottomInset ?? 0,
        selectedIndex: _displayIndex,
        onSelected: _selectDisplayIndex,
        overVideo: overVideo,
        showDrama: showDrama,
      );
    }
    if (tokens.isClassic) {
      return ClassicShellDock(
        key: ValueKey(_tabs.join()),
        tabs: _tabs,
        opacity: opaque ? 1 : layout.opacity,
        bottomInset: layout.bottomInset ?? 0,
        selectedIndex: _displayIndex,
        onSelected: _selectDisplayIndex,
        overVideo: overVideo,
        showDrama: showDrama,
      );
    }
    // 档案风格（默认）且未装主题包：Miuix（HyperOS）底部导航栏。
    // 原先的胶囊式玻璃 dock 被它取代；短剧全屏视频流下的深色绘制由
    // MiuixShellDock 内部按 HomePalette 处理。
    return MiuixShellDock(
      key: ValueKey(_tabs.join()),
      tabs: _tabs,
      opacity: opaque ? 1 : layout.opacity,
      bottomInset: layout.bottomInset ?? 0,
      selectedIndex: _displayIndex,
      onSelected: _selectDisplayIndex,
      overVideo: overVideo,
      showDrama: showDrama,
      floating: floating,
    );
  }
}


/// OLED 纯黑只在深色外观下生效；无硬件 GPU（软件 GLES）也改用静态底板，
/// 避免把液态玻璃着色器与实时模糊交给 CPU 光栅化。
bool shellDockStaticMaterial({required bool overVideo}) =>
    overVideo || oledActive() || usesSoftwareGpuRendering;
