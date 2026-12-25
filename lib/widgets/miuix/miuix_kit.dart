/// 应用级 Miuix 组件工具集。
///
/// 目标：让各页面用**最少的样板**拿到 HyperOS 观感，同时不破坏 App 原有的
/// 导航、系统栏内边距、墨水屏 / OLED / 主题包等既有约定。
///
/// 三类东西：
/// * [AppMiuixTopBar]：可直接塞进 `Scaffold.appBar` 的 Miuix 顶栏（Miuix 的
///   顶栏本身不是 `PreferredSizeWidget`，这里补上高度与会话内边距）；
/// * [showAppMiuixDialog] / [showAppConfirmDialog] / [showAppMiuixSheet]：
///   走 Flutter 路由的 Miuix 弹层，保证返回键、`Navigator.pop`、遮罩点击与
///   图标弹层注册表（`MiuixPopupHost`）行为一致；
/// * [showAppSnackBar]：全局 Miuix 提示条。
///
/// 全部应用页面的 Miuix 组件都从这两个文件取口径。
library;

import 'package:flutter_miuix/miuix.dart';
import 'package:material_ui/material_ui.dart';

import '../home/home_design.dart';
import '../shelf/shelf_design.dart';
import '../../services/app_style_tokens.dart';
import '../../services/theme_package.dart';
import 'miuix_app_scope.dart';

/// Miuix 文本按钮的配色：透明底 + 主色文字，对齐 MIUI 对话框按钮的样子。
///
/// Miuix 的 `TextButton` 不会自带透明底，必须显式给 [MiuixButtonColors]，
/// 否则会退化成 `MiuixButton` 默认的填充次级按钮。破坏性操作用
/// `miuixTextButtonColors(context, destructive: true)`。
MiuixButtonColors miuixTextButtonColors(
  BuildContext context, {
  bool destructive = false,
}) {
  final colors = MiuixTheme.of(context).colors;
  return MiuixButtonColors(
    color: Colors.transparent,
    disabledColor: Colors.transparent,
    contentColor: destructive ? colors.error : colors.primary,
    disabledContentColor: colors.disabledOnSurface,
  );
}

/// Miuix 卡片 / 面板的统一圆角（逻辑像素）。
///
/// 内置四种风格统一到 Miuix 的 16dp；装了主题包时由主题包自己的
/// `panelRadius` 说了算（那是用户在主题页调过的值，不能替他改）。
double miuixPanelRadius(BuildContext context, {double? radius}) {
  if (radius != null) return radius;
  final package = ThemeColors.of(context);
  if (package != null) return AppStyleTokens.of(context).panelRadius;
  return MiuixCardDefaults.cornerRadius;
}

/// Miuix 卡片 / 面板的超椭圆外形（HyperOS 的"方中带圆"圆角）+ 细描边。
///
/// [SurfacePanel] / [SettingsGroupCard] 用它替换原来的普通圆角矩形；描边沿用
/// 页面的 `line` 色（墨水屏是黑），所以纯黑白外观下仍然是硬线条。
ShapeBorder miuixPanelShape(
  BuildContext context, {
  double? radius,
  Color? borderColor,
  double borderWidth = 0.6,
}) {
  final palette = HomePalette.of(context);
  final resolved = miuixPanelRadius(context, radius: radius);
  return MiuixSquircleBorder(
    cornerRadius: resolved,
    enabled: resolved > 0,
    side: BorderSide(
      color: borderColor ?? palette.line,
      width: borderWidth,
    ),
  );
}

/// Miuix（HyperOS）风格的静态顶栏，实现了 [PreferredSizeWidget]，可以直接作为
/// `Scaffold.appBar` 使用。
///
/// 视图与 `MiuixSmallTopAppBar` 一致（50dp 居中标题行、Miuix 的 title3 字重、
/// 页面底色、导航图标左 16 / 操作图标右 16），但**布局换成 Material 顶栏那种
/// 三段式 Row**（导航图标 · 可伸缩标题 · 操作图标）。
///
/// 为什么不直接用 `MiuixSmallTopAppBar`：它把标题叠在整条栏的 Stack 最上层，
/// 且走了 `Clip.hardEdge`。标题一长（长标题 / 大字号 / 窄屏）就会盖住左右两侧
/// 的图标，而 `RenderParagraph.hitTestSelf` 恒为 true —— 文字会把命中吃掉，
/// 结果操作按钮失灵、极端情况下连返回键都点不到。三段式 Row 里标题只占两侧
/// 图标之外的空间，永远压不到它们（这也是 Material 顶栏的做法）。
///
/// 高度 = 状态栏内边距 + `kToolbarHeight`（56，与 Material 顶栏一致，避免页面
/// 既有内容净空口径跟着挪动）+ 可选的 [bottom]。
class AppMiuixTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppMiuixTopBar({
    super.key,
    required this.title,
    this.subtitle = '',
    this.navigationIcon,
    this.actions,
    this.bottom,
    this.color,
    this.titleColor,
  });

  /// 顶栏标题。
  final String title;

  final String subtitle;

  /// 左侧导航图标（返回 / 关闭）。传 `null` 表示不显示。
  final Widget? navigationIcon;

  /// 右侧操作图标。
  final List<Widget>? actions;

  /// 标题行下方的附加内容（标签栏、筛选条等）。
  final Widget? bottom;

  final Color? color;
  final Color? titleColor;

  @override
  Size get preferredSize {
    final bottomWidget = bottom;
    // 保持 Material 顶栏的总高度（`kToolbarHeight` + 状态栏 + 底部挂件）：
    // 页面的内容内边距（`featurePadding` 等）与既有布局契约都是按这个口径算的，
    // 换 Miuix 顶栏不该让第一行内容跟着挪 6dp。
    return Size.fromHeight(
      _statusBarInset +
          kToolbarHeight +
          (bottomWidget is PreferredSizeWidget
              ? bottomWidget.preferredSize.height
              : 0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = MiuixTheme.of(context);
    final colors = theme.colors;
    final bgColor = color ?? colors.surface;
    final txtColor = titleColor ?? colors.onSurface;
    final horizontalPadding = MediaQuery.paddingOf(context).horizontal;
    // Miuix 的标题行是 50dp；上下各补 3dp 让它落在 56dp 的标准栏位正中，
    // 外层 Material 负责把补出来的 3dp 也刷成栏位底色（否则内容从透明缝隙里透出来）。
    const slack =
        (kToolbarHeight - MiuixTopAppBarDefaults.smallTopAppBarCenterHeight) / 2;
    return Material(
      color: bgColor,
      child: SafeArea(
        top: true,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: slack),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: MiuixTopAppBarDefaults.smallTopAppBarCenterHeight,
                  child: Row(
                    children: [
                      if (navigationIcon != null) ...[
                        const SizedBox(
                          width: MiuixTopAppBarDefaults.navigationIconPadding,
                        ),
                        navigationIcon!,
                      ],
                      Expanded(
                        child: Center(
                          child: MiuixText(
                            title,
                            style: theme.textStyles.title3,
                            color: txtColor,
                            fontWeight: FontWeight.w500,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      if (actions != null && actions!.isNotEmpty) ...[
                        Row(mainAxisSize: MainAxisSize.min, children: actions!),
                        const SizedBox(
                          width: MiuixTopAppBarDefaults.actionIconPadding,
                        ),
                      ],
                    ],
                  ),
                ),
                if (subtitle.isNotEmpty)
                  Center(
                    child: MiuixText(
                      subtitle,
                      style: theme.textStyles.body2,
                      color: colors.onSurfaceVariantSummary,
                    ),
                  ),
                ?bottom,
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 逻辑像素的状态栏高度。
  ///
  /// `preferredSize` 拿不到 `BuildContext`，只能问平台视图；顶栏自身仍由
  /// `MiuixSmallTopAppBar` 的 `SafeArea` 负责真正的内边距，这里只为了让
  /// `Scaffold` 预留出正确高度。
  static double get _statusBarInset {
    final view = WidgetsBinding.instance.platformDispatcher.implicitView;
    if (view == null) return 0;
    final ratio = view.devicePixelRatio == 0 ? 1.0 : view.devicePixelRatio;
    return view.padding.top / ratio;
  }
}

/// 弹出一个 Miuix 对话框，返回内容通过 [builder] 的 `close` 关闭对话框时给出
/// 的结果（点击遮罩 / 返回键按 `null` 处理）。
///
/// [builder] 收到 `close`，用它在按钮回调里结束对话框：
/// ```dart
/// final ok = await showAppMiuixDialog<bool>(
///   context: context,
///   title: '删除',
///   summary: '删除后无法恢复',
///   builder: (context, close) => Row(
///     mainAxisAlignment: MainAxisAlignment.end,
///     children: [
///       MiuixTextButton('取消', onPressed: () => close(false)),
///       MiuixTextButton('删除', onPressed: () => close(true)),
///     ],
///   ),
/// );
/// ```
Future<T?> showAppMiuixDialog<T>({
  required BuildContext context,
  String? title,
  String? summary,
  required Widget Function(BuildContext context, void Function(T? result) close)
  builder,
  bool dismissible = true,
  bool scrollableSummary = false,
  double maxWidth = 420,
  double cornerRadius = 28,
  Size outsideMargin = const Size(12, 12),
  Size insideMargin = const Size(24, 24),
}) {
  if (!miuixOverlayHostAvailable(context)) {
    return _showMaterialDialogFallback<T>(
      context: context,
      title: title,
      summary: summary,
      builder: builder,
      dismissible: dismissible,
      scrollableSummary: scrollableSummary,
    );
  }
  return showDialog<T>(
    context: context,
    // 遮罩由 MiuixOverlayDialog 画（含它的入场 / 退场动画），路由的障板保持
    // 透明，避免出现两层深浅不一的遮罩。
    barrierColor: Colors.transparent,
    barrierDismissible: false,
    builder: (routeContext) => _AppMiuixDialogHost<T>(
      title: title,
      summary: summary,
      dismissible: dismissible,
      scrollableSummary: scrollableSummary,
      maxWidth: maxWidth,
      cornerRadius: cornerRadius,
      outsideMargin: outsideMargin,
      insideMargin: insideMargin,
      builder: builder,
    ),
  );
}

/// 确认框：取消 + 确认两个文本按钮，样式对齐系统提示框。
///
/// [destructive] 仅用于语义提示（破坏性操作），颜色仍走主题，墨水屏不会因此
/// 引入彩色。返回 `true` 仅当用户点了确认。
Future<bool> showAppConfirmDialog({
  required BuildContext context,
  required String title,
  String? message,
  String confirmLabel = '确定',
  String cancelLabel = '取消',
  bool destructive = false,
  bool scrollable = false,
  double maxWidth = 420,
}) async {
  if (!miuixOverlayHostAvailable(context)) {
    return _showMaterialConfirmFallback(
      context: context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      destructive: destructive,
      scrollable: scrollable,
    );
  }
  final confirmed = await showAppMiuixDialog<bool>(
    context: context,
    title: title,
    summary: message,
    scrollableSummary: scrollable,
    maxWidth: maxWidth,
    builder: (context, close) => _AppDialogActions(
      children: [
        MiuixTextButton(
          cancelLabel,
          onPressed: () => close(false),
          colors: miuixTextButtonColors(context),
        ),
        MiuixTextButton(
          confirmLabel,
          onPressed: () => close(true),
          colors: miuixTextButtonColors(context, destructive: destructive),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// 弹出一个 Miuix 底部抽屉，[builder] 的 `close` 用法与
/// [showAppMiuixDialog] 相同。
///
/// 默认 `insideMargin` 是 Miuix 原版的左右各 24dp；需要内容贴着抽屉两侧（列表、
/// 全宽卡片）时传 `insideMargin: const Size(0, 0)`，由内容自己给内边距。
Future<T?> showAppMiuixSheet<T>({
  required BuildContext context,
  String? title,
  Widget? startAction,
  Widget? endAction,
  required Widget Function(BuildContext context, void Function(T? result) close)
  builder,
  double cornerRadius = MiuixBottomSheetDefaults.cornerRadius,
  Size insideMargin = MiuixBottomSheetDefaults.insideMargin,
  bool dismissible = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.transparent,
    isScrollControlled: true,
    enableDrag: false,
    useSafeArea: false,
    builder: (routeContext) => _AppMiuixSheetHost<T>(
      title: title,
      startAction: startAction,
      endAction: endAction,
      cornerRadius: cornerRadius,
      insideMargin: insideMargin,
      dismissible: dismissible,
      builder: builder,
    ),
  );
}

/// 全局 Miuix 提示条；根作用域未接线时静默忽略（不抛异常）。
///
/// 页面内、贴着底部导航栏的提示条仍可用 `MiuixScaffold` 自己的
/// `snackbarHost`；这里是跨页面场景的兜底。
void showAppSnackBar(
  BuildContext context,
  String message, {
  String? actionLabel,
  MiuixSnackbarDuration duration = MiuixSnackbarDuration.short,
}) {
  MiuixAppScope.showSnackbar(
    context,
    message,
    actionLabel: actionLabel,
    duration: duration,
  );
}

/// 当前上下文是否已经接上 Miuix 弹层宿主。
///
/// Miuix 的对话框 / 抽屉 / 下拉菜单**不渲染在路由内部**：它们注册进弹层注册表，
/// 由 `MiuixPopupHost`（或 `MiuixScaffold` 自带的宿主）统一绘制。应用里由
/// [MiuixAppScope] 在根上建立这个宿主；少见的未接线上下文（例如只 pump 单个
/// 页面的 widget 测试）则退回 Material 对话框，绝不让「弹了但什么都没显示」
/// 这种情况出现。
bool miuixOverlayHostAvailable(BuildContext context) =>
    MiuixPopupScope.maybeOf(context, root: true) != null;

/// 未接线时的 Material 对话框回退：观感与接线前一致（Material 标题 / 正文 +
/// 调用方的动作区）。
Future<T?> _showMaterialDialogFallback<T>({
  required BuildContext context,
  required String? title,
  required String? summary,
  required Widget Function(BuildContext context, void Function(T? result) close)
  builder,
  required bool dismissible,
  required bool scrollableSummary,
}) {
  final content = summary == null
      ? null
      : scrollableSummary
      ? ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 260),
          child: SingleChildScrollView(child: Text(summary)),
        )
      : Text(summary);
  return showDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    builder: (dialogContext) => AlertDialog(
      title: title == null ? null : Text(title),
      content: content,
      // builder 返回的就是动作区本身（一行按钮），直接交给 AlertDialog.actions，
      // 不再套第二层 Row，免得按钮在 OverflowBar 里被压扁。
      actions: [
        builder(
          dialogContext,
          (result) => Navigator.pop(dialogContext, result),
        ),
      ],
    ),
  );
}

/// 未接线时的 Material 确认框回退：取消用文本按钮，确认用 tonal FilledButton
/// （破坏性操作用书架同款删除红，墨水屏下退化为黑字黑描边）。
Future<bool> _showMaterialConfirmFallback({
  required BuildContext context,
  required String title,
  required String? message,
  required String confirmLabel,
  required String cancelLabel,
  required bool destructive,
  required bool scrollable,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final palette = HomePalette.of(dialogContext);
      return AlertDialog(
        scrollable: scrollable,
        title: Text(title),
        content: message == null ? null : Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(cancelLabel),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: destructive
                ? FilledButton.styleFrom(
                    foregroundColor: palette.eink
                        ? palette.ink
                        : ShelfTokens.deleteRed,
                    side: palette.eink
                        ? const BorderSide(color: Colors.black)
                        : null,
                  )
                : null,
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}

/// 对话框按钮行：右对齐、按钮之间 8dp。
class _AppDialogActions extends StatelessWidget {
  const _AppDialogActions({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          children[i],
        ],
      ],
    );
  }
}

/// 承载 [showAppMiuixDialog] 的路由内容：自己管 `show`，退场动画结束后再
/// `pop`，这样 Miuix 的进出场过渡不会被路由动画截断。
class _AppMiuixDialogHost<T> extends StatefulWidget {
  const _AppMiuixDialogHost({
    required this.title,
    required this.summary,
    required this.dismissible,
    required this.scrollableSummary,
    required this.maxWidth,
    required this.cornerRadius,
    required this.outsideMargin,
    required this.insideMargin,
    required this.builder,
  });

  final String? title;
  final String? summary;
  final bool dismissible;
  final bool scrollableSummary;
  final double maxWidth;
  final double cornerRadius;
  final Size outsideMargin;
  final Size insideMargin;
  final Widget Function(BuildContext context, void Function(T? result) close)
  builder;

  @override
  State<_AppMiuixDialogHost<T>> createState() => _AppMiuixDialogHostState<T>();
}

class _AppMiuixDialogHostState<T> extends State<_AppMiuixDialogHost<T>> {
  bool _show = true;
  bool _closing = false;
  T? _result;

  void _close(T? result) {
    if (_closing) return;
    setState(() {
      _closing = true;
      _result = result;
      _show = false;
    });
  }

  void _dismiss() {
    if (!widget.dismissible) return;
    _close(null);
  }

  @override
  Widget build(BuildContext context) {
    final scrollableSummary = widget.scrollableSummary && widget.summary != null;
    return _AppOverlayRouteHost(
      child: MiuixOverlayDialog(
        show: _show,
        title: widget.title,
        // 长正文（备份说明、合规提示）走可滚动分区，短摘要交给 Miuix 自己排版。
        summary: scrollableSummary ? null : widget.summary,
        maxWidth: widget.maxWidth,
        cornerRadius: widget.cornerRadius,
        outsideMargin: widget.outsideMargin,
        insideMargin: widget.insideMargin,
        // 关键：**不用**根部弹层宿主，而是在这条路由自己的子树里建一个局部
        // 注册表 + 宿主。弹层内容因此仍挂在路由下面，页面级的 InheritedWidget
        // （AppUiScope / PerformanceScope / 页面自己的 WenkuScope 等）照旧可见
        // ——Miuix 的弹层不渲染在路由内部，如果注册到根部宿主，这些作用域会全部
        // 丢失，内容里的 `.of(context)` 就会抛异常。
        renderInRootScaffold: false,
        onDismissRequest: _dismiss,
        onDismissFinished: () {
          if (mounted && _closing) Navigator.of(context).pop(_result);
        },
        content: _AppMiuixDialogBody(
          scrollableSummary: scrollableSummary,
          summary: widget.summary,
          child: widget.builder(context, _close),
        ),
      ),
    );
  }
}

/// 弹层路由的局部宿主：一个只服务本路由的 `MiuixPopupScope` + `MiuixPopupHost`。
///
/// 这样弹层内容（对话框 / 底部抽屉）在元素树里仍然位于推送它的路由之下，
/// 页面级作用域与调用方上下文都在，同时 Miuix 的弹层动画、遮罩与注册表机制
/// 照常工作。
class _AppOverlayRouteHost extends StatelessWidget {
  const _AppOverlayRouteHost({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MiuixPopupScope(
    child: MiuixPopupHost(child: child),
  );
}

/// 对话框正文：可选的滚动摘要 + 调用方给的动作区。
class _AppMiuixDialogBody extends StatelessWidget {
  const _AppMiuixDialogBody({
    required this.scrollableSummary,
    required this.summary,
    required this.child,
  });

  final bool scrollableSummary;
  final String? summary;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!scrollableSummary || summary == null) return child;
    final colors = MiuixTheme.of(context).colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 260),
          child: SingleChildScrollView(
            child: MiuixText(
              summary!,
              style: MiuixTheme.of(context).textStyles.body2,
              color: colors.onSurfaceVariantSummary,
            ),
          ),
        ),
        const SizedBox(height: 16),
        child,
      ],
    );
  }
}

/// 承载 [showAppMiuixSheet] 的路由内容，逻辑同 [_AppMiuixDialogHost]。
class _AppMiuixSheetHost<T> extends StatefulWidget {
  const _AppMiuixSheetHost({
    required this.title,
    required this.startAction,
    required this.endAction,
    required this.cornerRadius,
    required this.insideMargin,
    required this.dismissible,
    required this.builder,
  });

  final String? title;
  final Widget? startAction;
  final Widget? endAction;
  final double cornerRadius;
  final Size insideMargin;
  final bool dismissible;
  final Widget Function(BuildContext context, void Function(T? result) close)
  builder;

  @override
  State<_AppMiuixSheetHost<T>> createState() => _AppMiuixSheetHostState<T>();
}

class _AppMiuixSheetHostState<T> extends State<_AppMiuixSheetHost<T>> {
  bool _show = true;
  bool _closing = false;
  T? _result;

  void _close(T? result) {
    if (_closing) return;
    setState(() {
      _closing = true;
      _result = result;
      _show = false;
    });
  }

  void _dismiss() {
    if (!widget.dismissible) return;
    _close(null);
  }

  @override
  Widget build(BuildContext context) {
    return _AppOverlayRouteHost(
      child: MiuixOverlayBottomSheet(
        show: _show,
        title: widget.title,
        startAction: widget.startAction,
        endAction: widget.endAction,
        cornerRadius: widget.cornerRadius,
        insideMargin: widget.insideMargin,
        // 同对话框：抽屉在本路由自己的局部宿主里渲染，调用方页面的作用域可见。
        renderInRootScaffold: false,
        onDismissRequest: _dismiss,
        onDismissFinished: () {
          if (mounted && _closing) Navigator.of(context).pop(_result);
        },
        content: widget.builder(context, _close),
      ),
    );
  }
}
