/// 书架：Miuix 小标题顶栏 + 三列网格，数据直接读本地书架箱（Hive）。
///
/// 上游把「加入书架」放在账号上，本地版退化成设备内集合（见 `ShelfStore`），
/// 所以这里既没有登录也没有云端拉取，只有一份本地记录。
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_miuix/miuix.dart';

import '../../models/media_item.dart';
import '../../services/shelf_store.dart';
import '../shell.dart';
import '../widgets/media_card.dart';
import '../widgets/media_sheet.dart';

class ShelfPage extends StatefulWidget {
  const ShelfPage({
    super.key,
    required this.currentIndex,
    required this.onSelectTab,
  });

  final int currentIndex;
  final ValueChanged<int> onSelectTab;

  @override
  State<ShelfPage> createState() => _ShelfPageState();
}

class _ShelfPageState extends State<ShelfPage> {
  final MiuixSnackbarHostState _snackbar = MiuixSnackbarHostState();

  List<ShelfRecord> _records = const [];
  MediaItem? _picked;
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    _records = ShelfStore.instance.records();
    ShelfStore.instance.listenable.addListener(_reload);
  }

  @override
  void dispose() {
    ShelfStore.instance.listenable.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    if (!mounted) return;
    setState(() => _records = ShelfStore.instance.records());
  }

  void _open(MediaItem item) {
    setState(() {
      _picked = item;
      _sheetOpen = true;
    });
  }

  List<MediaItem> get _items => [
    for (final record in _records)
      if (record.item.id.trim().isNotEmpty) record.item,
  ];

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final count = items.length;

    return MiuixTabScaffold(
      currentIndex: widget.currentIndex,
      onSelectTab: widget.onSelectTab,
      snackbarHost: MiuixSnackbarHost(state: _snackbar),
      topBar: MiuixSmallTopAppBar(
        title: '书架',
        subtitle: count == 0 ? '还没有收藏' : '本地收藏 · $count 本',
      ),
      content: (padding) => Column(
        children: [
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: padding.top),
              child: count == 0
                  ? _emptyState()
                  : ListView(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        12,
                        16,
                        padding.bottom + 28,
                      ),
                      children: [MediaGrid(items: items, onTap: _open)],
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

  Widget _emptyState() {
    return MiuixEmptyState(
      icon: LucideIcons.library_big,
      title: '书架还是空的',
      summary: '去首页点开一本书，在详情里按「加入书架」',
      actionLabel: '去首页',
      onAction: () => widget.onSelectTab(0),
    );
  }
}
