import 'package:flutter_miuix/miuix.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/app_style_tokens.dart';
import 'classic_home_tab_bar.dart';
import 'home_design.dart';

class HomeCategory {
  final String label;

  const HomeCategory(this.label);
}

const homeCategories = [
  HomeCategory('推荐'),
  HomeCategory('小说'),
  HomeCategory('短剧'),
  HomeCategory('漫剧'),
  HomeCategory('漫画'),
  HomeCategory('听书'),
  HomeCategory('短篇'),
];

/// 七个媒介分类固定在顶部；保留名称和下划线，不再重复分区的编号层级。
class HomeTabBar extends StatelessWidget {
  static const double sidePadding = 16;
  static const double tabSpacing = 22;
  static const double selectedSize = 15;
  static const double unselectedSize = 15;

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final List<HomeCategory> categories;

  /// The live horizontal swipe progress: -1 is the previous tab, 0 the current
  /// one, 1 the next one. See [ClassicHomeTabBar.progress].
  ///
  /// **只有经典主题（[ClassicHomeTabBar]）会消费它**：档案风格的标签条是
  /// 每个标签自己带一条下划线，横滑时不做跟手位移，这里仅透传、不参与布局。
  final double? progress;
  final bool showBottomBorder;
  final List<Key?>? tabKeys;

  const HomeTabBar({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
    this.categories = homeCategories,
    this.progress,
    this.showBottomBorder = true,
    this.tabKeys,
  });

  @override
  Widget build(BuildContext context) {
    if (AppStyleTokens.of(context).isClassic) {
      return ClassicHomeTabBar(
        selectedIndex: selectedIndex,
        onSelect: onSelect,
        categories: categories,
        progress: progress,
        tabKeys: tabKeys,
      );
    }
    final palette = HomePalette.of(context);
    final duration = palette.eink || MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return Container(
      decoration: BoxDecoration(
        color: palette.canvas,
        border: showBottomBorder
            ? Border(bottom: BorderSide(color: palette.line, width: 1))
            : null,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: sidePadding),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var index = 0; index < categories.length; index++) ...[
              if (index > 0) const SizedBox(width: tabSpacing),
              _tab(context, index, duration, palette),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tab(
    BuildContext context,
    int index,
    Duration duration,
    HomePalette palette,
  ) {
    final selected = index == selectedIndex;
    final category = categories[index];
    final miuix = MiuixTheme.of(context);
    final colors = miuix.colors;
    return Semantics(
      selected: selected,
      child: MiuixPressable(
        key: (tabKeys != null && index < tabKeys!.length)
            ? tabKeys![index]
            : ValueKey('home_category_$index'),
        onPressed: () => onSelect(index),
        feedbackType: MiuixPressFeedbackType.sink,
        shape: MiuixSquircleBorder(
          cornerRadius: MiuixTabRowDefaults.tabRowCornerRadius,
        ),
        overlayColor: colors.onSurface.withValues(alpha: .10),
        // Stack follows the label width inside the horizontal scroll view.
        child: Stack(
          children: [
            AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              // Miuix（HyperOS）标签：选中给一层 squircle 浅底，未选中透明。
              decoration: ShapeDecoration(
                color: selected
                    ? (palette.eink
                          ? Colors.white
                          : colors.surfaceContainerHigh)
                    : Colors.transparent,
                shape: MiuixSquircleBorder(
                  cornerRadius: MiuixTabRowDefaults.tabRowCornerRadius,
                ),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: selected ? 12 : 0,
                ),
                child: AnimatedDefaultTextStyle(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    fontSize: selected ? selectedSize : unselectedSize,
                    height: 1.1,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? palette.ink : palette.muted,
                  ),
                  child: Text(category.label, maxLines: 1),
                ),
              ),
            ),
            // 旧版的下划线占位保持 2dp，几何不变（滚动位置与断言不受影响）。
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 2,
              child: SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
