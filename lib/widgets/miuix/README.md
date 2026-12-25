# Miuix（HyperOS）UI 改造说明

什锦铺的界面从 Material 设计语言迁移到 [flutter_miuix](https://pub.dev/packages/flutter_miuix)（[compose-miuix-ui/miuix](https://github.com/compose-miuix-ui/miuix) 的 Flutter 移植版，小米 HyperOS / MIUI 的组件观感：squircle 圆角、Folme 弹簧动效、液态玻璃、Monet 取色）。

> 本文件位于源码内（`lib/widgets/miuix/README.md`）；仓库根 `docs/` 被 `.gitignore` 排除，改动说明随源码走。

## 一条原则：颜色仍由 App 说了算

App 原本就有一套自己的配色体系，**Miuix 只借用组件外形，不另起一套配色**：

* 四套风格（classic / archive / minimal / study）、主题包、墨水屏（纯黑白）、
  OLED（纯黑）都由 `HomePalette` + `AppTheme.createTheme` 收敛；
* `lib/widgets/miuix/miuix_theme_bridge.dart` 把这套颜色翻译成 Miuix 的语义角色
  （`MiuixColors`，27 个角色）；
* 主题页、主题包、墨水屏、OLED 改完颜色后，Miuix 组件跟着一起变，不需要各自接线。

映射口径（详见该文件顶部注释）：

| Miuix 角色 | 来自 App | 用在哪 |
|---|---|---|
| `surface` | `HomePalette.canvas` | 脚手架 / 顶栏，与页面同色 |
| `background` | `HomePalette.surface` | 弹层 / 对话框 / 抽屉底 |
| `surfaceContainer` | `HomePalette.surface` | 卡片、面板 |
| `onBackground` / `onSurfaceContainer` | `HomePalette.ink` | 主文字 |
| `onSurfaceVariantSummary` / `Actions` | `HomePalette.muted` | 次要文字 |
| `outline` / `dividerLine` | `HomePalette.line` | 描边、分隔线 |
| `primary` / `onPrimary` | `HomePalette.accentFill` / `onAccent` | 主色 |
| `secondary` | `HomePalette.soft` | 中性色（开关未选中轨道等） |
| `error` | 主题 `ColorScheme.error` | 破坏性操作（墨水屏下是黑） |

## 接线位置

| 文件 | 作用 |
|---|---|
| `lib/widgets/miuix/miuix_app_scope.dart` | 应用根部（`main.dart` 的 `MaterialApp.builder` 最外层）挂 `MiuixTheme` + `MiuixPopupScope(establishRoot: true)` + `MiuixPopupHost` + `MiuixSnackbarHost`。任何页面（含纯 Material `Scaffold` 的页面）都能直接用 Miuix 弹层与提示条，不必逐页接线 |
| `lib/widgets/miuix/miuix_theme_bridge.dart` | `HomePalette` → `MiuixColors` / `MiuixTextStyles`（含字体选择） |
| `lib/widgets/miuix/miuix_kit.dart` | 应用级工具：`AppMiuixTopBar`（可直接塞进 `Scaffold.appBar` 的 Miuix 顶栏）、`showAppMiuixDialog` / `showAppConfirmDialog` / `showAppMiuixSheet` / `showAppSnackBar`、`miuixPanelShape`（squircle 卡片外形） |

### 两个必须知道的坑（改 Miuix 界面时先看这里）

1. **`MiuixSmallTopAppBar` 不能直接当 `Scaffold.appBar`**。它既没实现
   `PreferredSizeWidget`，标题又是叠在整条栏 `Stack` 最上层并 `Clip.hardEdge`
   的；标题一长（长标题 / 大字号 / 窄屏）就会盖住左右图标，而
   `RenderParagraph.hitTestSelf` 恒为 true —— 文字把命中吃掉，操作按钮失灵。
   `AppMiuixTopBar` 因此自绘三段式 `Row`（导航图标 · `Expanded` 居中标题 ·
   `actions`），标题只占中间那段，永远压不到图标；高度保持 `kToolbarHeight`
   （56）+ 状态栏 + `bottom`，Miuix 的 50dp 标题行上下各补 3dp 由外层
   `Material` 刷同色补齐。
2. **弹层必须挂在推送它的路由之下**。Miuix 的 `Overlay` 系列（Dialog /
   BottomSheet / ListPopup）不渲染在路由内部，而是注册进弹层注册表由宿主绘制；
   若注册到应用根部宿主，弹层内容就会脱离原路由的子树，页面级
   `InheritedWidget`（`AppUiScope` / `PerformanceScope` / 页面自己的
   `WenkuScope` 等）全部丢失，内容里的 `.of(context)` 会直接抛异常。
   `miuix_kit` 的 `_AppOverlayRouteHost` 在路由内自建局部 `MiuixPopupScope` +
   `MiuixPopupHost` 来规避这一点。
3. **底栏里必须钳制字号缩放**。`MiuixNavigationBarItem` 把条目高度写死成
   64dp（图标 26 + 上边距 8 + 标签 + 下边距 8），而标签是不设 `maxLines` 的
   普通 `Text`：系统字号放到 2x（本 App 的「界面缩放」还会再乘 1.2）时，
   标签把内部 `Column` 顶爆 —— 真机上是黄色溢出条，测试里直接抛
   `A RenderFlex overflowed by 12 pixels on the bottom`。
   `MiuixShellDock` 因此在底栏子树里套了
   `MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2)`（Material 自己的
   `NavigationBar` 也是同样做法，只是它的预算宽裕、用的是 1.3）。

Miuix 的弹层**不渲染在路由内部**：它们注册进弹层注册表，由宿主统一绘制。所以
`miuix_kit` 的弹层 API：

* 未接线上下文（例如只 pump 单个页面的 widget 测试）自动退回 Material 对话框，
  不会出现"弹了但什么都没显示"；
* 已接线时在**推送它的那条路由的子树里**建一个局部注册表 + 宿主
  （`_AppOverlayRouteHost`），弹层内容因此在元素树里仍位于该路由之下，页面级的
  `InheritedWidget`（`AppUiScope` / `PerformanceScope` / 页面自己的 `WenkuScope`
  等）照旧可见。若改注册到应用根部宿主，这些作用域会全部丢失，弹层内容里的
  `.of(context)` 会直接抛异常——改造既有弹层时务必保持这条。

## 本轮已改的界面

* **底部导航栏**：档案风格（默认）的胶囊玻璃 dock → `MiuixShellDock`
  （`MiuixNavigationBar`，HyperOS 底部导航栏）。分派规则没变：极简走
  `MinimalShellDock`，经典 / 书斋走 `ClassicShellDock`，装了主题包走
  `ThemePackageDock`。`ShellLayout` 的顺序 / 隐藏 / 抬高 / 透明度仍然全部
  生效；「悬浮底栏」开关在档案风格下依旧不改变形态（旧的玻璃 dock 本来也不
  理会它，HyperOS 规范里底部导航栏是通栏实底）。
* **设置类顶栏**：`settingsAppBar`（原 Material `AppBar`）→ `AppMiuixTopBar`
  （`MiuixSmallTopAppBar`），影响所有走 `SettingsScaffold` 的页面。
* **设置开关**：`SettingsSwitch`（Material `Switch`）→ `MiuixSwitch`
  （HyperOS 胶囊开关；墨水屏仍纯黑白）。
* **确认框**：`showSettingsConfirmDialog` → `showAppConfirmDialog`
  （Miuix 对话框，破坏性操作走主题错误色）。
* **卡片**：`SurfacePanel` / `SettingsGroupCard` 由普通圆角矩形 → Miuix
  squircle 圆角（内置风格统一 16dp，主题包仍用自己 `panelRadius`），
  行内细分隔线不变。
* **弹出菜单**：`showAppMenu` 的默认面板外形 → squircle 圆角。
* **全局提示条**：根部 `MiuixSnackbarHost` 已接线，`showAppSnackBar` 可用。

## 尚未迁移（建议的下一步）

这些是各页面自绘的"档案 / 经典"外壳与专用控件，改动面比共享组件大，需要逐页
确认现有测试与布局契约：

1. 档案风格页面外壳：`WenkuPage` / `ArchiveHeaderBar` / `ArchiveRouteTitle` /
   `ContentPanel` / `GlassIconButton`（首页、详情、阅读 chrome 都用它）；
2. 首页组件：`home_masthead` / `home_tab_bar` / 卡片族（`bookshelf_card` 等）；
3. 底部抽屉：`showHomeSheet` / `HomeSheetFrame`（顶部圆角 22dp 的圆角矩形，
   若要 squircle 需要 Miuix 支持"仅上方圆角"的形状）；
4. 阅读器与播放器 chrome（`reader_chrome` / `video_player_chrome` /
   `player_page`）——这些是沉浸式深色界面，Miuix 组件适配成本最高；
5. 平板侧栏：`TabletNavigation` 的 `NavigationRail` → `MiuixNavigationRail`；
6. 图标家族：全应用目前混用 Lucide / Cupertino，Miuix 自带 `MiuixIcons`
   （basic / extended / os4），可按页面择机统一。

## 测试口径

* `test/shell_dock_test.dart`：底栏分派与 Miuix 导航栏行为（顺序 / 隐藏 /
  抬高 / 透明度 / 墨水屏）。
* `test/shared_ui_components_test.dart`：设置组件的 Miuix 形态（顶栏、开关、
  卡片 squircle、确认框）。
* 其余涉及这些组件的用例已同步换成 Miuix 类型断言（`MiuixSwitch` /
   `AppMiuixTopBar` / `MiuixShellDock` / `MiuixNavigationBar`）。
