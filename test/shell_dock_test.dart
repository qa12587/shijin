import 'package:fqapp/services/shell_layout.dart';
import 'package:flutter_miuix/miuix.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fqapp/services/app_theme.dart';
import 'package:fqapp/services/app_theme_style.dart';
import 'package:fqapp/widgets/miuix_shell_dock.dart';
import 'package:fqapp/widgets/shell_dock.dart';

/// 主壳层底栏的分派与行为。
///
/// 档案风格（默认）现在走 Miuix（HyperOS）底部导航栏；极简 / 经典仍用各自的
/// dock；装了主题包由 `ThemePackageDock` 接管。三类 dock 共享同一套
/// `ShellLayout`（顺序 / 隐藏 / 抬高 / 透明度）与「短剧隐藏时保留书架和我的」
/// 契约。
void main() {
  setUp(() {
    einkModeNotifier.value = false;
    oledModeNotifier.value = false;
  });
  tearDown(() {
    einkModeNotifier.value = false;
    oledModeNotifier.value = false;
  });

  Widget app({
    required int selectedIndex,
    ValueChanged<int>? onSelected,
    bool showDrama = true,
    ShellLayout layout = const ShellLayout(),
    bool staticMaterial = false,
    AppThemeStyle style = AppThemeStyle.archive,
  }) => MaterialApp(
    theme: AppTheme.createTheme(Brightness.light, style: style),
    themeAnimationDuration: Duration.zero,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
      child: child!,
    ),
    home: Scaffold(
      bottomNavigationBar: ShellDock(
        layout: layout,
        selectedIndex: selectedIndex,
        onSelected: onSelected ?? (_) {},
        overVideo: false,
        staticMaterial: staticMaterial,
        showDrama: showDrama,
      ),
    ),
  );

  for (final style in AppThemeStyle.values) {
    testWidgets(
      'hidden drama keeps the library and profile destinations in $style',
      (tester) async {
        var selected = -1;
        await tester.pumpWidget(
          app(
            selectedIndex: 2,
            onSelected: (index) => selected = index,
            showDrama: false,
            style: style,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('短剧'), findsNothing);
        await tester.tap(find.text('书架'));
        expect(selected, 2);
        await tester.tap(find.text('我的'));
        expect(selected, 3);
      },
    );
  }

  testWidgets('classic dock keeps its backdrop filter during page motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.createTheme(
          Brightness.light,
          style: AppThemeStyle.classic,
        ),
        home: Scaffold(
          bottomNavigationBar: ShellDock(
            selectedIndex: 2,
            onSelected: (_) {},
            overVideo: false,
            staticMaterial: false,
            animating: true,
            showDrama: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('档案风格底栏是 Miuix 导航栏，顺序与点击跟随 ShellLayout', (tester) async {
    var selected = -1;
    await tester.pumpWidget(
      app(selectedIndex: 0, onSelected: (index) => selected = index),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MiuixShellDock), findsOneWidget);
    expect(find.byType(MiuixNavigationBar), findsOneWidget);

    final home = tester.getCenter(find.text('首页')).dx;
    final drama = tester.getCenter(find.text('短剧')).dx;
    final shelf = tester.getCenter(find.text('书架')).dx;
    final mine = tester.getCenter(find.text('我的')).dx;
    expect(home, lessThan(drama));
    expect(drama, lessThan(shelf));
    expect(shelf, lessThan(mine));

    await tester.tap(find.text('书架'));
    await tester.pumpAndSettle();
    expect(selected, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Miuix 底栏跟随 ShellLayout 的顺序、隐藏、抬高与透明度', (tester) async {
    var selected = -1;
    const layout = ShellLayout(
      bottomInset: 40,
      opacity: .55,
      order: [ShellTab.profile, ShellTab.shelf, ShellTab.home, ShellTab.drama],
      hidden: {ShellTab.drama},
    );
    await tester.pumpWidget(
      app(
        selectedIndex: 0,
        onSelected: (index) => selected = index,
        layout: layout,
      ),
    );
    await tester.pumpAndSettle();

    // 隐藏的短剧不进底栏，其余按用户顺序排列（我的 → 书架 → 首页）。
    expect(find.text('短剧'), findsNothing);
    expect(find.text('我的'), findsOneWidget);
    expect(
      tester.getCenter(find.text('我的')).dx,
      lessThan(tester.getCenter(find.text('书架')).dx),
    );
    expect(
      tester.getCenter(find.text('书架')).dx,
      lessThan(tester.getCenter(find.text('首页')).dx),
    );

    // 透明度设置落在导航栏底色上（Miuix 导航栏是实底，只有用户调过才透）。
    final bar = tester.widget<MiuixNavigationBar>(
      find.byType(MiuixNavigationBar),
    );
    expect(bar.color!.a, .55);

    // 底栏抬高：导航栏底边比 dock 槽位底边高出用户设的 40dp。
    final dockRect = tester.getRect(find.byType(MiuixShellDock));
    final barRect = tester.getRect(find.byType(MiuixNavigationBar));
    expect(dockRect.bottom - barRect.bottom, 40);

    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    expect(selected, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Miuix 底栏在超大字号下不溢出（条目高 64dp 是写死的）', (tester) async {
    // MiuixNavigationBarItem 的 Column 固定 64dp：图标 26 + 上边距 8 + 标签 +
    // 下边距 8。系统字号 2x（本 App 的界面缩放还会再乘 1.2）时标签会把 Column
    // 顶爆，所以底栏里必须钳制字号缩放。这条用例锁住那个行为。
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(app(selectedIndex: 0));
    await tester.pumpAndSettle();

    expect(find.byType(MiuixNavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);

    final bar = tester.widget<MiuixNavigationBar>(
      find.byType(MiuixNavigationBar),
    );
    // 底栏自身高度仍是 Miuix 的 64dp 条目高（没有被字号撑大）。
    expect(
      tester.getSize(find.byType(MiuixNavigationBar)).height,
      lessThan(80),
      reason:
          'bar.height=${tester.getSize(find.byType(MiuixNavigationBar)).height}',
    );
    expect(bar.children, hasLength(4));
  });
}
