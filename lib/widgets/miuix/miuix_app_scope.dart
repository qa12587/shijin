/// 应用根部的 Miuix 接线。
///
/// 在 `MaterialApp.builder` 里包一层，作用是：
/// 1. 按 App 当前配色（[HomePalette]，含主题包 / 墨水屏 / OLED / 字体选择）
///    生成 Miuix 主题，让页面里的 Miuix 组件和既有组件是同一套颜色与字体；
/// 2. 装上根级弹层宿主（对话框 / 底部抽屉 / 下拉菜单按注册表渲染）与提示条
///    宿主，这样任何页面（哪怕是纯 Material `Scaffold` 的页面）都能直接弹
///    Miuix 弹层，不需要每个页面各接一次。
library;

import 'package:flutter_miuix/miuix.dart';
import 'package:material_ui/material_ui.dart';

import 'miuix_theme_bridge.dart';

/// 承载全局 Miuix 主题、弹层宿主与提示条宿主的作用域。
class MiuixAppScope extends StatefulWidget {
  const MiuixAppScope({super.key, required this.child});

  final Widget child;

  /// 当前页面的 Miuix 配色（等价于 `MiuixTheme.of(context).colors`）。
  static MiuixColors colorsOf(BuildContext context) =>
      MiuixTheme.of(context).colors;

  /// 全局提示条宿主状态；未接线时返回 `null`。
  static MiuixSnackbarHostState? snackbarOf(BuildContext context) => context
      .findAncestorStateOfType<_MiuixAppScopeState>()
      ?._snackbar;

  /// 弹一条 Miuix 提示条，返回结果 Future；未接线时返回 `null`。
  ///
  /// 页面级提示条（贴着底部导航栏、跟随页面）仍应使用 `MiuixScaffold` 自己的
  /// `snackbarHost`；这里是跨页面 / 无 `MiuixScaffold` 场景的兜底。
  static Future<MiuixSnackbarResult>? showSnackbar(
    BuildContext context,
    String message, {
    String? actionLabel,
    MiuixSnackbarDuration duration = MiuixSnackbarDuration.short,
  }) {
    return snackbarOf(
      context,
    )?.showSnackbar(message, actionLabel: actionLabel, duration: duration);
  }

  @override
  State<MiuixAppScope> createState() => _MiuixAppScopeState();
}

class _MiuixAppScopeState extends State<MiuixAppScope> {
  final MiuixSnackbarHostState _snackbar = MiuixSnackbarHostState();

  /// 主题随 App 主题重建：切主题包 / 深浅色 / 墨水屏 / OLED / 字体都会带着新的
  /// `ThemeData` 与 `HomePalette` 进来，这里跟着重建即可，不需要额外监听。
  @override
  Widget build(BuildContext context) {
    return MiuixTheme(
      data: buildMiuixThemeData(context),
      // 弹层作用域与宿主都在根 Navigator 之上：路由里弹的对话框会被画在所有
      // 路由之上（Miuix 的弹层不渲染在路由内部，只由宿主绘制），因此这里必须
      // 自成 root，页面里的 `MiuixScaffold` 才不会把根弹层吃掉。
      child: MiuixPopupScope(
        establishRoot: true,
        child: MiuixPopupHost(
          // 提示条自成一层，盖在路由之上、弹层之下；没有提示时它不参与命中测试。
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              widget.child,
              MiuixSnackbarHost(state: _snackbar),
            ],
          ),
        ),
      ),
    );
  }
}
