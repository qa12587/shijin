/// 首页：Miuix 大标题顶栏 + 分类胶囊 + 上游区块流（横滑 rail / 三列网格）。
///
/// 数据层完全复用原来的 `homeProvider`（分类归属校验、翻页游标、快照缓存都在
/// 那里，重写一遍只会重造 bug）；这里只负责「长什么样」与手势。
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_miuix/miuix.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/home_cell.dart';
import '../../models/media_item.dart';
import '../../pages/home_provider.dart';
import '../shell.dart';
import '../widgets/media_card.dart';
import '../widgets/media_sheet.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({
    super.key,
    required this.currentIndex,
    required this.onSelectTab,
  });

  final int currentIndex;
  final ValueChanged<int> onSelectTab;

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  /// 本地分类条里「短篇」（`ugc`）由另一套 provider 独占，验证版没有接进来，
  /// 所以这一条不显示 —— 显出来只会是一个永远空的空白页。
  static const _visibleTabIndices = <int>[0, 1, 2, 3, 4, 5, 7];

  final MiuixSnackbarHostState _snackbar = MiuixSnackbarHostState();

  bool _refreshing = false;
  MediaItem? _picked;
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(homeProvider.notifier).load());
    });
  }

  List<String> get _visibleTabs => [
    for (final index in _visibleTabIndices)
      if (index < HomeNotifier.tabs.length) HomeNotifier.tabs[index],
  ];

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await ref.read(homeProvider.notifier).load(manualRefresh: true);
    } catch (_) {
      // 失败态由 provider 自己发布（错误条 + 重试），这里只负责收起指示器。
    }
    if (mounted) setState(() => _refreshing = false);
  }

  void _onTabSelected(int slot) {
    if (slot < 0 || slot >= _visibleTabIndices.length) return;
    ref.read(homeProvider.notifier).selectTab(_visibleTabIndices[slot]);
  }

  void _open(MediaItem item) {
    setState(() {
      _picked = item;
      _sheetOpen = true;
    });
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    final state = ref.read(homeProvider);
    if (!state.hasMore || state.isLoading || state.isLoadMore) return false;
    if (notification.metrics.pixels >=
        notification.metrics.maxScrollExtent - 480) {
      unawaited(ref.read(homeProvider.notifier).loadMore());
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(homeProvider);
    final tabs = _visibleTabs;
    final selectedSlot = _visibleTabIndices.indexOf(state.tabIndex);

    return MiuixTabScaffold(
      currentIndex: widget.currentIndex,
      onSelectTab: widget.onSelectTab,
      snackbarHost: MiuixSnackbarHost(state: _snackbar),
      topBar: MiuixTopAppBar(
        title: '什锦铺',
        largeTitle: '什锦铺',
        subtitle: '小说 · 短剧 · 漫画 · 听书',
        actions: [
          MiuixIconButton(
            onPressed: _refresh,
            child: const Icon(LucideIcons.refresh_cw),
          ),
        ],
        bottomContent: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: MiuixTabRow(
            tabs: tabs,
            selectedTabIndex: selectedSlot < 0 ? 0 : selectedSlot,
            onTabSelected: _onTabSelected,
          ),
        ),
      ),
      content: (padding) => Column(
        children: [
          Expanded(
            // 顶栏画在 body 之上，所以 body 自己要让开顶栏高度（[padding].top
            // 就是顶栏量出来的总高，含状态栏）。
            child: Padding(
              padding: EdgeInsets.only(top: padding.top),
              child: MiuixPullToRefresh(
                isRefreshing: _refreshing,
                onRefresh: _refresh,
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(0, 6, 0, padding.bottom + 28),
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: _body(state),
                  ),
                ),
              ),
            ),
          ),
          if (_picked != null)
            MediaDetailSheet(
              show: _sheetOpen,
              item: _picked!,
              onDismiss: () => setState(() => _sheetOpen = false),
              snackbar: _snackbar,
            ),
        ],
      ),
    );
  }

  List<Widget> _body(HomeState state) {
    if (state.items.isEmpty) {
      if (state.isLoading) {
        return const [
          SizedBox(
            height: 320,
            child: Center(child: MiuixCircularProgressIndicator()),
          ),
        ];
      }
      if (state.error != null) {
        return [
          SizedBox(
            height: 360,
            child: MiuixEmptyState(
              icon: LucideIcons.circle_alert,
              title: '内容没拉到',
              summary: state.error,
              actionLabel: '重试',
              onAction: () => unawaited(_refresh()),
            ),
          ),
        ];
      }
      return const [
        SizedBox(
          height: 360,
          child: MiuixEmptyState(
            icon: LucideIcons.search,
            title: '这个分类暂时是空的',
            summary: '换一个分类，或稍后下拉刷新',
          ),
        ),
      ];
    }

    final widgets = <Widget>[];
    final loose = <MediaItem>[];
    final cells = state.cells;
    // 区块只在自己那份数据属于当前分类时才算数（上游会把别的分类的区块塞进来）。
    final cellsUsable =
        cells.isNotEmpty &&
        (state.cellsTabIndex == null || state.cellsTabIndex == state.tabIndex);

    if (cellsUsable) {
      void walk(HomeCell cell) {
        if (cell.items.isNotEmpty) {
          if (cell.name.trim().isNotEmpty) {
            widgets
              ..add(MiuixSectionHeader(title: cell.name.trim()))
              ..add(MediaRail(items: cell.items, onTap: _open));
          } else {
            loose.addAll(cell.items);
          }
        }
        for (final child in cell.children) {
          walk(child);
        }
      }

      for (final cell in cells) {
        walk(cell);
      }
    }

    if (widgets.isEmpty && loose.isEmpty) {
      // 没有可用区块（快照没存区块结构、或上游这次没给）：退回平铺网格。
      loose.addAll(state.items);
    }

    if (loose.isNotEmpty) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: MediaGrid(items: _dedup(loose), onTap: _open),
        ),
      );
    }

    if (state.error != null) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
          child: Center(
            child: MiuixButton(
              onPressed: () => unawaited(_refresh()),
              child: const MiuixText('加载失败，重试'),
            ),
          ),
        ),
      );
    } else if (state.isLoadMore) {
      widgets.add(
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(child: MiuixCircularProgressIndicator(size: 20)),
        ),
      );
    } else if (!state.hasMore) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Center(
            child: Text(
              '没有更多了',
              style: MiuixTheme.of(context).textStyles.footnote1.copyWith(
                color: MiuixTheme.of(context).colors.onSurfaceVariantSummary,
              ),
            ),
          ),
        ),
      );
    }

    return widgets;
  }

  /// 同一个卡片可能既在区块里又在扁平列表里，去重口径与上游身份一致：种类 + id。
  List<MediaItem> _dedup(List<MediaItem> items) {
    final seen = <String>{};
    final out = <MediaItem>[];
    for (final item in items) {
      if (item.id.isEmpty) continue;
      if (!seen.add('${item.kind}:${item.id}')) continue;
      out.add(item);
    }
    return out;
  }
}
