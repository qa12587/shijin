/// 三页签外壳。
///
/// 每个页面各自持有一个 [MiuixScaffold]（顶栏由页面自己决定长什么样），
/// 底栏则由 [MiuixTabScaffold] 统一构建 —— 于是三个页签的底栏永远一致，
/// 也不会出现「嵌套脚手架互相叠内边距」。
///
/// 页面用 [IndexedStack] 保持存活：切页签不重建，首页滚动位置、书架数据都在。
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_miuix/miuix.dart';

import 'pages/home_page.dart';
import 'pages/mine_page.dart';
import 'pages/shelf_page.dart';

class MiuixShell extends StatefulWidget {
  const MiuixShell({super.key});

  @override
  State<MiuixShell> createState() => _MiuixShellState();
}

class _MiuixShellState extends State<MiuixShell> {
  int _index = 0;

  void _select(int next) {
    if (next == _index) return;
    setState(() => _index = next);
  }

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: _index,
      children: [
        HomePage(currentIndex: _index, onSelectTab: _select),
        ShelfPage(currentIndex: _index, onSelectTab: _select),
        MinePage(currentIndex: _index, onSelectTab: _select),
      ],
    );
  }
}

/// 页签页面共用的脚手架：页面只提供顶栏与内容，底栏由这里统一给出。
class MiuixTabScaffold extends StatelessWidget {
  const MiuixTabScaffold({
    super.key,
    required this.currentIndex,
    required this.onSelectTab,
    required this.topBar,
    required this.content,
    this.snackbarHost,
  });

  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final Widget topBar;
  final MiuixScaffoldContentBuilder content;
  final Widget? snackbarHost;

  static const destinations = <({IconData icon, String label})>[
    (icon: LucideIcons.house, label: '首页'),
    (icon: LucideIcons.library, label: '书架'),
    (icon: LucideIcons.user, label: '我的'),
  ];

  @override
  Widget build(BuildContext context) {
    return MiuixScaffold(
      topBar: topBar,
      snackbarHost: snackbarHost,
      // 底栏的条目高度写死 64dp、标签不设 maxLines：字号放大到 2x 时
      // `RenderFlex` 会溢出（真机黄色条纹）。这里按 Miuix 常规把底栏
      // 子树钉在 1.2x 以内。
      bottomBar: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: MiuixNavigationBar(
          children: [
            for (var i = 0; i < destinations.length; i++)
              MiuixNavigationBarItem(
                selected: currentIndex == i,
                onPressed: () => onSelectTab(i),
                icon: Icon(destinations[i].icon),
                label: destinations[i].label,
              ),
          ],
        ),
      ),
      content: content,
    );
  }
}
