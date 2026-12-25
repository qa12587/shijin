# 什锦铺 · Miuix 界面版（`lib/miuix/`）

同一份地基，另画一层皮。数据层（`lib/services/`、`lib/models/`、`lib/src/rust/`）
原样复用上游：闭源 Rust 核心在本进程内起，所有内容都走 `/api/v1/*` 与 FFI。
这里只重写**界面**，全部用 [flutter_miuix](https://pub.dev/packages/flutter_miuix)
（compose-miuix-ui 的 Flutter 移植，HyperOS 风格）从零搭。

原界面 `lib/main.dart` 与它并列存在、互不引用，两个入口各自编各自的包：

```bash
flutter build apk --release --target=lib/miuix/main.dart
```

## 这一版有什么

| 页面 | 内容 |
|---|---|
| 首页 | Miuix 大标题顶栏 + 分类胶囊（`MiuixTabRow`）+ 上游区块流（区块名 → 横滑 rail，匿名区块 → 三列网格）+ 下拉刷新 + 到底自动续页 |
| 书架 | 本地书架（`ShelfStore`）三列网格，收藏变化实时刷新 |
| 我的 | 外观档（跟随系统 / 浅色 / 深色）、后端运行状态与接口自检、关于 |

卡片点开是 Miuix 底部抽屉（`MiuixOverlayBottomSheet`）：小说会真去拉
`bookDetail` 补简介/章节数，并能加入书架；其它媒介只画卡片自带信息。

## 刻意没接进来的

阅读器、播放器、下载、多端同步、插件、短篇（UGC 流由另一套 provider 独占）、
搜索、分类页、详情页 —— 都没有。分类条里「短篇」这一条直接不显示，因为它点了
只会是空白。

## 界面约定（别再往回改）

- 配色只走 `MiuixTheme.colors` 的语义角色；页面底 `surface`(#F7F7F7 / 深色自动)，
  卡片用 `MiuixCard` 默认的 `surfaceContainer`，主色 `#3482FF`。
- 圆角一律 `MiuixSquircleBorder`（卡片 12、弹层 28/32），不用 `RoundedRectangleBorder`。
- 按压反馈用 `MiuixPressable(feedbackType: sink)`；按钮用 `MiuixButton` +
  `MiuixButtonDefaults.buttonColors/buttonColorsPrimary`（不给 `colors` 就没有
  透明底）。
- **底栏子树必须套 `MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2)`**：
  `MiuixNavigationBarItem` 条目高写死 64dp、标签不设 `maxLines`，系统字号 2x 时
  `RenderFlex` 会溢出（真机黄色条纹）。
- `MiuixScaffold` 的 `content` 回调给的内边距**就是顶/底栏自身的总高**（含系统
  内边距），页面必须自己让开：body 与顶栏都画在 `Offset.zero`，顶栏是后画的，
  不让开就被压住。
- 页面用 `IndexedStack` 保活，所以每个页面各自持一个 `MiuixScaffold`；底栏由
  `MiuixTabScaffold` 统一给，不要嵌套脚手架（会叠内边距）。

## 包名与名称

`android/app/build.gradle.kts` 读两个环境变量，未设置时行为与原来完全一致：

| 变量 | 作用 |
|---|---|
| `FQAPP_APPLICATION_ID` | 覆盖 `applicationId`（本版用 `com.fqapp.fqapp.miuix`） |
| `FQAPP_APP_LABEL` | 覆盖桌面名称（本版用 `什锦铺 Miuix`） |

独立的 `applicationId` 让它可以和官方版并存，数据目录也不互相踩。
