/// Miuix（HyperOS 风格组件库 flutter_miuix）与 App 现有配色体系之间的桥接。
///
/// 方向是单向的：**App 现有的 [HomePalette] 是权威**。四套风格（classic /
/// archive / minimal / study）、主题包、墨水屏、OLED 都已经收敛在
/// [HomePalette] 与 `AppTheme.createTheme` 里；这里只把它翻译成 Miuix 的语义
/// 角色，让 Miuix 组件和页面里既有的 Material / 自绘组件共用一套颜色，而不是
/// 各画各的。
///
/// 约定：
/// - 映射结果全部不透明。Miuix 的颜色角色天然参与合成，半透明色在深色 /
///   OLED 下会发灰；需要淡化时统一用 `Color.alphaBlend` 与底色混合。
/// - 不新增"Miuix 专属"配色开关：主题页、主题包、墨水屏、OLED 改完颜色后，
///   Miuix 组件跟着一起变。
///
/// 角色对应关系（Miuix ← App）：
///
/// | Miuix | App | 用途 |
/// |---|---|---|
/// | `surface` | `HomePalette.canvas` | 脚手架 / 顶栏，与页面同色 |
/// | `background` | `HomePalette.surface` | 弹层 / 对话框 / 抽屉底 |
/// | `surfaceContainer` | `HomePalette.surface` | 卡片、面板 |
/// | `surfaceContainerHigh` / `Highest` | `HomePalette.soft` | 次级容器 |
/// | `onBackground` / `onSurface` / `onSurfaceContainer` | `HomePalette.ink` | 主文字 |
/// | `onSurfaceVariantSummary` / `Actions` | `HomePalette.muted` | 次要文字 |
/// | `outline` / `dividerLine` | `HomePalette.line` | 描边、分隔线 |
/// | `primary` / `onPrimary` | `HomePalette.accentFill` / `onAccent` | 主色 |
library;

import 'package:flutter_miuix/miuix.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/appearance_preferences.dart';
import '../home/home_design.dart';

/// 把当前上下文里的 App 配色翻译成 Miuix 主题数据。
///
/// [palette] 传 `HomePalette.of(context)`；[fontFamily] 显式指定界面字体
/// （`null` 时取设备级字体覆盖 / 主题自带字体）。
MiuixThemeData buildMiuixThemeData(
  BuildContext context, {
  HomePalette? palette,
  Brightness? brightness,
  String? fontFamily,
}) {
  final resolved = palette ?? HomePalette.of(context);
  final resolvedBrightness = brightness ?? Theme.of(context).brightness;
  // 错误色没有进 HomePalette（四套风格共用 Material 的语义错误色），直接从
  // 当前主题的 ColorScheme 取；墨水屏下它就是黑，破坏性操作因此也不会引入彩色。
  final scheme = Theme.of(context).colorScheme;
  return MiuixThemeData(
    colors: miuixColorsFromPalette(resolved, resolvedBrightness).copy(
      error: scheme.error,
      onError: scheme.onError,
      errorContainer: scheme.errorContainer,
      onErrorContainer: scheme.onErrorContainer,
    ),
    textStyles: miuixTextStylesWithFont(
      defaultTextStyles(),
      fontFamily ?? themeFontFamily(Theme.of(context)),
    ),
    brightness: resolvedBrightness,
  );
}

/// 由 [HomePalette] 推导 Miuix 配色。
MiuixColors miuixColorsFromPalette(HomePalette palette, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final base = dark ? darkColorScheme() : lightColorScheme();
  final page = palette.canvas;
  final card = palette.surface;
  final soft = palette.soft;
  final ink = palette.ink;
  final muted = palette.muted;
  final line = palette.line;
  final accent = palette.accentFill;
  final onAccent = palette.onAccent;
  // 半透明色先与底色合成，避免深色 / OLED 下发灰。
  Color fade(Color color, double alpha, Color behind) =>
      Color.alphaBlend(color.withValues(alpha: alpha), behind);

  return base.copy(
    // 主色：品牌橙 / 主题包主色 / 书斋黛青；墨水屏是黑。
    primary: accent,
    onPrimary: onAccent,
    primaryVariant: soft,
    onPrimaryVariant: ink,
    primaryContainer: soft,
    onPrimaryContainer: ink,
    disabledPrimary: fade(accent, 0.4, page),
    disabledOnPrimary: fade(onAccent, 0.6, page),
    disabledPrimaryButton: fade(accent, 0.4, page),
    disabledOnPrimaryButton: fade(onAccent, 0.6, page),
    disabledPrimarySlider: fade(accent, 0.4, page),
    // 次级色：Miuix 的 `secondary` 是**中性色**（开关 / 复选框的未选中轨道），
    // 不是第二个强调色 —— 这里给 App 的柔和灰 `soft`，绝不能给主色，否则开关
    // 一关就变成品牌橙。
    secondary: soft,
    onSecondary: ink,
    // `secondaryVariant` / `onSecondaryVariant` 在 Miuix 里承担"反色表面"：
    // 次级按钮的底与文字、提示条的底与文字。用卡面色当底、墨色当字，浅色下
    // 就是"深底浅字"的提示条，深色下自动反转。
    secondaryVariant: card,
    onSecondaryVariant: ink,
    secondaryContainer: soft,
    onSecondaryContainer: ink,
    secondaryContainerVariant: soft,
    onSecondaryContainerVariant: muted,
    disabledSecondary: fade(soft, 0.5, page),
    disabledOnSecondary: fade(ink, 0.6, page),
    disabledSecondaryVariant: fade(card, 0.5, page),
    disabledOnSecondaryVariant: fade(ink, 0.6, page),
    tertiaryContainer: soft,
    onTertiaryContainer: ink,
    tertiaryContainerVariant: soft,
    // 页面 / 表面：脚手架与顶栏跟页面同色，弹层与卡片用卡面色。
    surface: page,
    onSurface: ink,
    surfaceVariant: card,
    onSurfaceSecondary: muted,
    onSurfaceVariantSummary: muted,
    onSurfaceVariantActions: muted,
    disabledOnSurface: fade(ink, 0.38, page),
    background: card,
    onBackground: ink,
    onBackgroundVariant: muted,
    surfaceContainer: card,
    onSurfaceContainer: ink,
    onSurfaceContainerVariant: muted,
    surfaceContainerHigh: soft,
    onSurfaceContainerHigh: ink,
    surfaceContainerHighest: soft,
    onSurfaceContainerHighest: ink,
    // 描边 / 分隔线：墨水屏下是黑色硬线条，正是它要的效果。
    outline: line,
    dividerLine: line,
    // 错误色沿用主题（墨水屏下 ColorScheme.error 就是黑）；滑块跟主色。
    error: base.error,
    onError: base.onError,
    errorContainer: base.errorContainer,
    onErrorContainer: base.onErrorContainer,
    sliderKeyPoint: accent,
    sliderKeyPointForeground: onAccent,
    sliderBackground: soft,
  );
}

/// 把界面字体套到 Miuix 的 14 个文本样式上。
///
/// `MiuixTextStyles` 只描述字号 / 字重 / 行高，颜色由主题在运行时提供，所以这里
/// 只需覆盖字体族。
MiuixTextStyles miuixTextStylesWithFont(
  MiuixTextStyles base,
  String? fontFamily,
) {
  if (fontFamily == null || fontFamily.isEmpty) return base;
  TextStyle withFont(TextStyle style) => style.fontFamily == fontFamily
      ? style
      : style.copyWith(fontFamily: fontFamily);
  return base.copy(
    main: withFont(base.main),
    paragraph: withFont(base.paragraph),
    body1: withFont(base.body1),
    body2: withFont(base.body2),
    button: withFont(base.button),
    footnote1: withFont(base.footnote1),
    footnote2: withFont(base.footnote2),
    headline1: withFont(base.headline1),
    headline2: withFont(base.headline2),
    subtitle: withFont(base.subtitle),
    title1: withFont(base.title1),
    title2: withFont(base.title2),
    title3: withFont(base.title3),
    title4: withFont(base.title4),
  );
}

/// 当前界面字体：优先取外观设置注入的 [InterfaceFont]（设备级覆盖），否则
/// 退到主题自己的正文字体（主题包可以自带字体）。
String? themeFontFamily(ThemeData theme) {
  final override = theme.extension<InterfaceFont>();
  if (override != null && override.family.isNotEmpty) return override.family;
  return theme.textTheme.bodyMedium?.fontFamily;
}
