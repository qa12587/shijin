import '../tablet_layout.dart';
import '../theme_backdrop.dart';

import 'package:flutter_miuix/miuix.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../app_ui/app_ui_scope.dart';
import '../home/home_back_button.dart';
import '../home/home_design.dart';
import '../home/home_shelf.dart';
import '../miuix/miuix_kit.dart';
import 'settings_presentation.dart';

/// 设置类页面的共享骨架。
///
/// 收敛点（审查结论）：4 套设置行 / 3 套卡片（20+0.6、18+1.0、16+0.6）/
/// 2 套开关（Material Switch、SwitchListTile）/ 5 种空错态。这里给出唯一
/// 一套：卡片圆角 [SettingsGroupCard.radius]、行高 52/64、行内标题 15sp、
/// 副标题 12.5sp，开关统一走 [SettingsSwitch]。颜色一律 `HomePalette`，
/// 墨水屏自动退化为纯黑白。

/// 设置页统一的 Miuix 顶栏：页面底色、居中标题、Lucide 返回。
///
/// 背景取 [HomePalette.canvas]，与 [SettingsScaffold] 的 body 同色；只设 body
/// 色的旧页面在顶栏与 body 之间不会再出现两色拼接。Miuix 顶栏自带状态栏
/// `SafeArea`，[AppMiuixTopBar] 负责把高度报给 `Scaffold`。
PreferredSizeWidget settingsAppBar(
  BuildContext context, {
  required String title,
  List<Widget>? actions,
  PreferredSizeWidget? bottom,
  // Embedded panes (Windows two-pane settings) own a Navigator with exactly
  // one route; a back button there cannot pop, so the shell can omit it.
  bool showBack = true,
}) {
  final palette = HomePalette.of(context);
  final polished = SettingsPresentation.of(context);
  return AppMiuixTopBar(
    title: title,
    color: palette.canvas,
    titleColor: palette.ink,
    navigationIcon: showBack ? HomeBackButton(size: polished ? 48 : 36) : null,
    actions: actions,
    bottom: bottom,
  );
}

/// 设置页外壳：画布底色 + [settingsAppBar]。
class SettingsScaffold extends StatelessWidget {
  const SettingsScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.bottom,
    this.bottomNavigationBar,
    this.resizeToAvoidBottomInset,
    this.showBack = true,
    this.extendBodyBehindAppBar = false,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  /// Fixed action bar under the body (classic feature pages that pin their
  /// primary action). Archive feature pages keep their in-page actions.
  final Widget? bottomNavigationBar;

  final bool? resizeToAvoidBottomInset;

  /// Default keeps the original settings behaviour; the feature-page shell
  /// passes the nearest Navigator's `canPop` for embedded panes.
  final bool showBack;

  /// The classic feature shell extends the body behind its opaque AppBar so a
  /// page that still uses the archive header clearance keeps the same first-row
  /// position instead of reserving status bar + toolbar height twice.
  final bool extendBodyBehindAppBar;

  @override
  Widget build(BuildContext context) {
    final palette = HomePalette.of(context);
    return Scaffold(
      backgroundColor: palette.canvas,
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      appBar: settingsAppBar(
        context,
        title: title,
        actions: actions,
        bottom: bottom,
        showBack: showBack,
      ),
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      bottomNavigationBar: bottomNavigationBar,
      body: ThemeBackdrop(
        child: TabletLayout.centered(context, maxWidth: 780, child: body),
      ),
    );
  }
}

/// 一个 Miuix（HyperOS）风格面板：`surface` 底 + squircle 圆角 + 0.6dp 细描边。
///
/// 它是 [SettingsGroupCard] 与 AI 阅读信息卡的共同外壳：无论出现在哪个页面，
/// 面板看起来都是同一个（圆角口径见 [miuixPanelRadius]）。
///
/// Two shells share the one visual definition. With `ink` (the default for
/// [SettingsGroupCard]) the fill is a `Material` with `Clip.antiAlias`, so
/// `InkWell` ripples are hosted and clipped to the rounded shape. Without it
/// the fill is a plain `DecoratedBox` — visually identical, but with no clip
/// layer and no ink host, which keeps the per-frame repaint of the whole page
/// cheap while the keyboard animation relayouts it (a `Material` here cost
/// about twice the paint/build work of the decorated box on the same page).
/// Cards without an interactive ink child should stay on the default.
class SurfacePanel extends StatelessWidget {
  const SurfacePanel({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius,
    this.ink = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// 圆角半径；省略时取 [miuixPanelRadius]（内置风格 16dp，主题包用自己的）。
  final double? radius;

  /// Host `InkWell` ink and clip it to the shape.
  final bool ink;

  @override
  Widget build(BuildContext context) {
    final palette = HomePalette.of(context);
    final shape = miuixPanelShape(context, radius: radius);
    final body = Padding(padding: padding, child: child);
    if (!ink) {
      return DecoratedBox(
        decoration: ShapeDecoration(color: palette.surface, shape: shape),
        child: body,
      );
    }
    return Material(
      color: palette.surface,
      clipBehavior: Clip.antiAlias,
      shape: shape,
      child: body,
    );
  }
}

/// 设置分组卡片：Miuix（HyperOS）squircle 面板 + 行间细分隔线。
///
/// [children] 之间自动插入一条缩进 [dividerIndent] 的分隔线（与 38dp 图标砖 +
/// 12dp 间距后的文字起点对齐）；放自定义内容时可用 [showDividers] 关掉。
class SettingsGroupCard extends StatelessWidget {
  const SettingsGroupCard({
    super.key,
    required this.children,
    this.showDividers = true,
    this.indent,
  });

  /// 设置卡片的默认圆角（Miuix 卡片口径）。
  static const double radius = MiuixCardDefaults.cornerRadius;

  /// 行间分隔线的默认左侧缩进（38dp 图标砖 + 12dp 间距 + 16dp 边距）。
  static const double dividerIndent = 68;

  final List<Widget> children;
  final bool showDividers;
  final double? indent;

  @override
  Widget build(BuildContext context) {
    final palette = HomePalette.of(context);
    final flatIcons =
        palette.isMinimal ||
        (palette.isArchive && AppUiScope.isAvailable(context));
    final effectiveIndent = indent ?? (flatIcons ? 48.0 : dividerIndent);
    return SurfacePanel(
      ink: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0 && showDividers)
              Divider(height: 1, indent: effectiveIndent, color: palette.line),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// 一行设置：可选图标 / 38dp 图标砖 + 标题 + 副标题 + 尾部控件。
///
/// 尾部三选一：
/// * [trailing] 自定义（开关、按钮）；
/// * [value] + 自动 chevron（导航行）；
/// * 只给 [onTap] 时 auto chevron，用 [showChevron] 可关掉。
///
/// 最小高度 52dp（有副标题 64dp），大字号下随内容增高不裁切。
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconTile = false,
    this.trailing,
    this.value,
    this.onTap,
    this.enabled = true,
    this.showChevron,
  }) : assert(value == null || trailing == null, 'value 与 trailing 只能二选一');

  static const double minHeight = 52;
  static const double minHeightWithSubtitle = 64;

  final String title;
  final String? subtitle;

  /// 19dp 行内图标；[iconTile] 为 true 时改用 38dp soft 图标砖。
  final IconData? icon;
  final bool iconTile;
  final Widget? trailing;
  final String? value;
  final VoidCallback? onTap;
  final bool enabled;

  /// 缺省：有 [onTap] 时显示 chevron。
  final bool? showChevron;

  @override
  Widget build(BuildContext context) {
    final palette = HomePalette.of(context);
    final polished = SettingsPresentation.of(context);
    final minimal = palette.isMinimal;
    final flatArchive = palette.isArchive && AppUiScope.isAvailable(context);
    final flatStyle = minimal || flatArchive;
    final trailing = this.trailing ?? _defaultTrailing(palette, polished);
    final content = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: subtitle == null
            ? (flatStyle ? minHeight : (polished ? 56 : minHeight))
            : minHeightWithSubtitle,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: flatStyle ? (subtitle == null ? 14 : 12) : 8,
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              _icon(palette, polished, flatStyle),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.3,
                      fontWeight: flatStyle ? FontWeight.w500 : FontWeight.w600,
                      color: enabled ? palette.ink : palette.muted,
                    ),
                  ),
                  if (subtitle != null) ...[
                    SizedBox(height: flatStyle ? 2 : 4),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: palette.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing],
          ],
        ),
      ),
    );
    if (onTap == null || !enabled) return content;
    if (flatStyle || polished) {
      return Semantics(
        button: true,
        label: subtitle == null ? title : '$title，$subtitle',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: flatStyle
                ? BorderRadius.zero
                : BorderRadius.circular(8),
            splashColor: palette.accentText.withValues(alpha: .08),
            child: content,
          ),
        ),
      );
    }
    return HomePressable(
      onTap: onTap!,
      borderRadius: BorderRadius.circular(SettingsGroupCard.radius),
      semanticLabel: subtitle == null ? title : '$title，$subtitle',
      child: content,
    );
  }

  Widget _icon(HomePalette palette, bool polished, bool flatStyle) {
    final icon = (polished || flatStyle)
        ? settingsPresentationIcon(title, this.icon!)
        : this.icon!;
    if (!iconTile || flatStyle) {
      return Icon(
        icon,
        size: (polished || flatStyle) ? 20 : 19,
        color: palette.muted,
      );
    }
    return Container(
      width: polished ? 40 : 38,
      height: polished ? 40 : 38,
      decoration: BoxDecoration(
        color: palette.soft,
        borderRadius: BorderRadius.circular(polished ? 8 : 10),
      ),
      child: Icon(icon, size: 20, color: palette.accentText),
    );
  }

  Widget? _defaultTrailing(HomePalette palette, bool polished) {
    final minimal = palette.isMinimal;
    final chevron = (showChevron ?? onTap != null)
        ? Icon(
            LucideIcons.chevron_right,
            size: minimal ? 18 : (polished ? 20 : 18),
            color: minimal
                ? (palette.eink
                      ? palette.ink
                      : palette.muted.withValues(alpha: 0.65))
                : palette.muted,
          )
        : null;
    if (value == null && chevron == null) return null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (value != null)
          Text(value!, style: TextStyle(fontSize: 13, color: palette.muted)),
        if (value != null && chevron != null) const SizedBox(width: 4),
        ?chevron,
      ],
    );
  }
}

/// 设置页分区头：与 [HomeSectionHeader] 同一版式。
///
/// 设置页的 ListView 通常已经给了 16dp 水平内边距，[gutter] 默认 0，避免
/// 分区头再缩进一次；放在无内边距容器里时传 `homeGutter`。
class SettingsSectionHeader extends StatelessWidget {
  const SettingsSectionHeader({
    super.key,
    required this.title,
    this.gutter = 0,
  });

  final String title;
  final double gutter;

  @override
  Widget build(BuildContext context) =>
      HomeSectionHeader(title: title, gutter: gutter);
}

/// 设置页开关：Miuix（HyperOS）开关，配色跟随 App。
///
/// * 常规：选中 track = 主色、thumb 白；未选中 track = `soft` 灰底。
/// * 墨水屏：选中黑 track / 白 thumb，未选中白 track / 黑 thumb，两种状态在
///   灰度上完全分开，不依赖主题的彩色槽位。
class SettingsSwitch extends StatelessWidget {
  const SettingsSwitch({
    super.key,
    this.switchKey,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final Key? switchKey;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = HomePalette.of(context);
    final miuix = MiuixTheme.of(context).colors;
    final colors = palette.eink
        ? const MiuixSwitchColors(
            checkedThumbColor: Colors.white,
            uncheckedThumbColor: Colors.black,
            disabledCheckedThumbColor: Colors.white,
            disabledUncheckedThumbColor: Colors.black,
            checkedTrackColor: Colors.black,
            uncheckedTrackColor: Colors.white,
            disabledCheckedTrackColor: Colors.black,
            disabledUncheckedTrackColor: Colors.white,
          )
        : MiuixSwitchColors(
            // 选中：主色轨道 + 白色滑块；未选中：柔和灰轨道（不是 Miuix 默认
            // 的中灰，那个在奶白画布上太跳）。
            checkedThumbColor: miuix.onPrimary,
            uncheckedThumbColor: miuix.onSecondary,
            disabledCheckedThumbColor: miuix.disabledOnPrimary,
            disabledUncheckedThumbColor: miuix.disabledOnSecondary,
            checkedTrackColor: miuix.primary,
            uncheckedTrackColor: palette.soft,
            disabledCheckedTrackColor: miuix.disabledPrimary,
            disabledUncheckedTrackColor: palette.soft,
          );
    return Semantics(
      label: semanticLabel,
      child: MiuixSwitch(
        key: switchKey,
        value: value,
        enabled: onChanged != null,
        onChanged: onChanged,
        colors: colors,
      ),
    );
  }
}

/// 设置页确认框：Miuix（HyperOS）对话框，取消 + 确认。
///
/// 破坏性操作的确认键用主题错误色；墨水屏下主题里 `error` 就是黑，所以不会
/// 引入彩色，白底黑字仍与对话框本体区分得开。
/// 返回 true 仅当用户点了确认；点遮罩 / 返回键关闭按取消处理。
Future<bool> showSettingsConfirmDialog({
  required BuildContext context,
  required String title,
  String? message,
  String confirmLabel = '确定',
  String cancelLabel = '取消',
  bool destructive = false,
  bool scrollable = false,
}) {
  return showAppConfirmDialog(
    context: context,
    title: title,
    message: message,
    confirmLabel: confirmLabel,
    cancelLabel: cancelLabel,
    destructive: destructive,
    // 长文案（备份说明、合规提示）需要能滚动，短摘要交给 Miuix 自己排版。
    scrollable: scrollable,
  );
}
