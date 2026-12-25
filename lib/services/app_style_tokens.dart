import 'package:material_ui/material_ui.dart';

import 'app_theme_style.dart';

/// Shared appearance tokens. Layout preferences and reading typography remain
/// owned by their existing stores; a style switch changes presentation only.
@immutable
class AppStyleTokens extends ThemeExtension<AppStyleTokens> {
  const AppStyleTokens({
    required this.style,
    required this.panelRadius,
    required this.coverRadius,
    required this.panelPadding,
    required this.pageGutter,
    required this.sectionGap,
    required this.entryGap,
    required this.showDecorativeCodes,
  });

  /// 全应用唯一一套令牌（Miuix 口径）。
  ///
  /// 四个命名构造保留下来只因旧引用点还在用它们；取值完全相同，
  /// 所以无论谁构造，布局尺寸都一样。
  static const double _panelRadius = 16; // MiuixCardDefaults.cornerRadius
  static const double _coverRadius = 10;
  static const double _panelPadding = 16;
  static const double _pageGutter = 16;
  static const double _sectionGap = 16;
  static const double _entryGap = 12;

  const AppStyleTokens._miuix()
    : style = AppThemeStyle.archive,
      panelRadius = _panelRadius,
      coverRadius = _coverRadius,
      panelPadding = _panelPadding,
      pageGutter = _pageGutter,
      sectionGap = _sectionGap,
      entryGap = _entryGap,
      showDecorativeCodes = false;

  const AppStyleTokens.archive() : this._miuix();
  const AppStyleTokens.classic() : this._miuix();
  const AppStyleTokens.minimal() : this._miuix();
  const AppStyleTokens.study() : this._miuix();

  /// 任何风格都返回同一套令牌。
  factory AppStyleTokens.forStyle(AppThemeStyle style) =>
      const AppStyleTokens._miuix();

  static AppStyleTokens of(BuildContext context) =>
      Theme.of(context).extension<AppStyleTokens>() ??
      const AppStyleTokens.archive();

  final AppThemeStyle style;
  final double panelRadius;
  final double coverRadius;
  final double panelPadding;
  final double pageGutter;
  final double sectionGap;
  final double entryGap;
  final bool showDecorativeCodes;

  /// Non-archive card shell shared by classic, minimal and study; use
  /// [isMinimal], [isStudy] or [style] where they diverge.
  bool get isClassic => style != AppThemeStyle.archive;
  bool get isMinimal => style == AppThemeStyle.minimal;
  bool get isStudy => style == AppThemeStyle.study;
  bool get isArchive => style == AppThemeStyle.archive;

  @override
  AppStyleTokens copyWith({
    AppThemeStyle? style,
    double? panelRadius,
    double? coverRadius,
    double? panelPadding,
    double? pageGutter,
    double? sectionGap,
    double? entryGap,
    bool? showDecorativeCodes,
  }) => AppStyleTokens(
    style: style ?? this.style,
    panelRadius: panelRadius ?? this.panelRadius,
    coverRadius: coverRadius ?? this.coverRadius,
    panelPadding: panelPadding ?? this.panelPadding,
    pageGutter: pageGutter ?? this.pageGutter,
    sectionGap: sectionGap ?? this.sectionGap,
    entryGap: entryGap ?? this.entryGap,
    showDecorativeCodes: showDecorativeCodes ?? this.showDecorativeCodes,
  );

  @override
  AppStyleTokens lerp(AppStyleTokens? other, double t) {
    if (other == null) return this;
    double blend(double a, double b) => a + (b - a) * t;
    return AppStyleTokens(
      style: t < .5 ? style : other.style,
      panelRadius: blend(panelRadius, other.panelRadius),
      coverRadius: blend(coverRadius, other.coverRadius),
      panelPadding: blend(panelPadding, other.panelPadding),
      pageGutter: blend(pageGutter, other.pageGutter),
      sectionGap: blend(sectionGap, other.sectionGap),
      entryGap: blend(entryGap, other.entryGap),
      showDecorativeCodes: t < .5
          ? showDecorativeCodes
          : other.showDecorativeCodes,
    );
  }
}
