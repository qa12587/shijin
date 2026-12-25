/// Miuix（HyperOS 风格）底部导航栏。
///
/// 替代原先按主题风格分派的胶囊式 dock（[ClassicShellDock] / 玻璃 dock），
/// 用 `flutter_miuix` 的 `MiuixNavigationBar`：图标 + 文字的等分入口、选中
/// 状态由 Miuix 自己的弹簧动效驱动、分隔线走 `dividerLine`。
///
/// 三条既有约定保持不变：
/// * 底栏由 `Scaffold.bottomNavigationBar` 承载，`SafeArea(bottom: true)` 与
///   `bottomInset`（用户设的底栏抬高值）相加，不重复叠加系统手势条内边距
///   —— 所以给 Miuix 传 `defaultWindowInsetsPadding: false`；
/// * 短剧频道背后是全屏视频流时按深色绘制；
/// * 墨水屏 / OLED 继续由 [HomePalette] 的映射配色表达，不引入新的彩色。
library;

import 'package:flutter_miuix/miuix.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../services/app_theme.dart';
import 'home/home_design.dart';

/// Miuix 底部导航栏，构造函数与其它 dock 保持一致，便于 `ShellDock` 统一分派。
class MiuixShellDock extends StatelessWidget {
  const MiuixShellDock({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    this.overVideo = false,
    this.animating = false,
    this.showDrama = true,
    this.tabs,
    this.opacity,
    this.bottomInset = 0,
    this.floating = false,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// 短剧频道背后是全屏视频流：底栏按深色外观绘制。
  final bool overVideo;

  /// 保留参数以对齐其它 dock 的签名；Miuix 导航栏的选中动效自带动画。
  final bool animating;

  final bool showDrama;

  /// 可见 tab 的原始序号（`ShellTab` 的顺序），null 表示全部展示。
  final List<int>? tabs;

  /// 底栏不透明度；null 表示不透明。Miuix 规范是实底，只在用户显式调过
  /// 「底栏透明度」时才透出背后的内容。
  final double? opacity;

  /// 用户在「底栏」设置里额外抬高的间距（不含系统手势条内边距）。
  final double bottomInset;

  /// 悬浮形态：Miuix 悬浮导航栏自带 36dp 底部留白，和「底栏抬高」叠加会
  /// 撑高一大截，所以这里只保留参数语义，实际仍用等分实底导航栏。
  final bool floating;

  static const _allItems = [
    (LucideIcons.house, '首页'),
    (LucideIcons.clapperboard, '短剧'),
    (LucideIcons.library_big, '书架'),
    (LucideIcons.circle_user_round, '我的'),
  ];

  List<int> get _tabIds => tabs ?? [0, if (showDrama) 1, 2, 3];

  String _label(BuildContext context, String raw) {
    final l10n = AppLocalizations.of(context);
    return switch (raw) {
      '首页' => l10n.navHome,
      '短剧' => l10n.navDrama,
      '书架' => l10n.navBookshelf,
      '我的' => l10n.navMine,
      _ => raw,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = HomePalette.of(context);
    final eink = einkModeNotifier.value;
    final dark = palette.dark || overVideo;
    // 深色外观 / 视频流下用近黑面板；其余用页面卡面色。
    final background = eink
        ? Colors.white
        : dark
        ? const Color(0xFF161619)
        : palette.surface;
    final content = eink
        ? Colors.black
        : dark
        ? Colors.white
        : palette.ink;
    final divider = eink
        ? Colors.black
        : dark
        ? Colors.white.withValues(alpha: 0.12)
        : palette.line;
    final alpha = opacity ?? 1.0;
    final ids = _tabIds;

    // ★ 必须钳制底栏里的字号缩放。
    // Miuix 的 `MiuixNavigationBarItem` 把条目高度写死成 64dp（图标 26 + 上
    // 边距 8 + 标签 + 下边距 8），而标签是一个不设 maxLines 的普通 Text —— 系统
    // 字号放到 2x（本 App 的「界面缩放」还会再乘 1.2）时标签把 Column 顶爆，
    // 真机上是黄色溢出条、测试里直接抛 RenderFlex overflowed。
    // Material 的 NavigationBar 也有同样处理（`_kMaxLabelTextScaleFactor = 1.3`）；
    // 这里给 Miuix 更紧的预算，取 1.2（条目标签只剩约 22dp 高）。
    const maxLabelTextScale = 1.2;

    Widget buildItem(int displayIndex, int id) => MiuixNavigationBarItem(
      selected: displayIndex == selectedIndex,
      onPressed: () => onSelected(displayIndex),
      // 图标沿用 App 的 Lucide 图标集，形状与配色由 Miuix 导航栏给。
      icon: Icon(_allItems[id].$1),
      label: _label(context, _allItems[id].$2),
    );

    // 四个入口可以被用户隐藏到只剩一个（甚至一个不剩）：MiuixNavigationBar
    // 的条目数断言是 2–5，所以这里自己兜住退化形状，不让底栏把整页拖崩。
    if (ids.isEmpty) return const SizedBox.shrink();
    if (ids.length < 2) {
      return SafeArea(
        top: false,
        left: false,
        right: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: maxLabelTextScale,
            child: ColoredBox(
              color: alpha < 1
                  ? background.withValues(alpha: alpha)
                  : background,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MiuixHorizontalDivider(color: divider),
                  SizedBox(height: 64, child: buildItem(0, ids.first)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      left: false,
      right: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: maxLabelTextScale,
          child: MiuixNavigationBar(
            color: alpha < 1
                ? background.withValues(alpha: alpha)
                : background,
            // 底栏自身不叠加系统内边距，由上面的 SafeArea + bottomInset 统一管。
            defaultWindowInsetsPadding: false,
            // 半透明时不画分隔线，避免一条实线横在透出的内容上。
            showDivider: alpha >= 1,
            mode: MiuixNavigationBarDisplayMode.iconAndText,
            colors: MiuixNavigationBarColors(
              background: background,
              floatingBackground: background,
              content: content,
              divider: divider,
            ),
            children: [
              for (final (index, id) in ids.indexed) buildItem(index, id),
            ],
          ),
        ),
      ),
    );
  }
}
