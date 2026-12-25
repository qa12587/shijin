/// 卡片详情弹层：Miuix 底部抽屉 + 真实后端数据 + 加入书架。
///
/// 点卡片只看一眼信息就够 —— 验证版没有把阅读器/播放器接进来，所以
/// 「立即阅读」只给一句实话（见 [MediaDetailSheet] 里的 snackbar）。
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_miuix/miuix.dart';

import '../../models/book_detail.dart';
import '../../models/media_item.dart';
import '../../services/api_client.dart';
import '../../services/shelf_store.dart';
import 'media_card.dart';

class MediaDetailSheet extends StatelessWidget {
  const MediaDetailSheet({
    super.key,
    required this.show,
    required this.item,
    required this.onDismiss,
    required this.snackbar,
  });

  /// 由调用方提升管理：抽屉的退出动画要跑完，所以 `show` 变 false 时
  /// 这个 widget 必须还在树上。
  final bool show;
  final MediaItem item;
  final VoidCallback onDismiss;
  final MiuixSnackbarHostState snackbar;

  @override
  Widget build(BuildContext context) {
    return MiuixOverlayBottomSheet(
      show: show,
      title: item.title.trim().isEmpty ? '详情' : item.title.trim(),
      onDismissRequest: onDismiss,
      content: _MediaDetailBody(item: item, snackbar: snackbar),
    );
  }
}

class _MediaDetailBody extends StatefulWidget {
  const _MediaDetailBody({required this.item, required this.snackbar});

  final MediaItem item;
  final MiuixSnackbarHostState snackbar;

  @override
  State<_MediaDetailBody> createState() => _MediaDetailBodyState();
}

class _MediaDetailBodyState extends State<_MediaDetailBody> {
  BookDetail? _detail;
  bool _loading = false;
  bool _failed = false;
  bool _inShelf = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _inShelf = ShelfStore.instance.containsItem(widget.item);
    _loadDetail();
  }

  /// 只有小说能补详情；其它媒介（短剧/漫画/听书）这一版只画卡片自带的信息。
  Future<void> _loadDetail() async {
    final id = widget.item.id.trim();
    if (widget.item.kind != 'book' || id.isEmpty) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final detail = await ApiClient.instance.bookDetail(id);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  Future<void> _toggleShelf() async {
    if (_busy) return;
    setState(() => _busy = true);
    final added = await ShelfStore.instance.toggle(widget.item);
    if (!mounted) return;
    setState(() {
      _inShelf = added;
      _busy = false;
    });
    await widget.snackbar.showSnackbar(added ? '已加入书架' : '已移出书架');
  }

  String get _metaLine {
    final parts = <String>[];
    final author = (_detail?.author.name.trim().isNotEmpty ?? false)
        ? _detail!.author.name.trim()
        : widget.item.author.trim();
    if (author.isNotEmpty) parts.add(author);
    final category = _detail?.category.trim() ?? '';
    if (category.isNotEmpty) {
      parts.add(category);
    } else if (widget.item.categories.isNotEmpty) {
      parts.add(widget.item.categories.first);
    }
    final status = switch (_detail?.creationStatus) {
      0 => '已完结',
      1 => '连载中',
      4 => '已断更',
      _ => '',
    };
    if (status.isNotEmpty) parts.add(status);
    return parts.join(' · ');
  }

  String get _abstract {
    final fromDetail = _detail?.abstract.trim() ?? '';
    if (fromDetail.isNotEmpty) return fromDetail;
    return widget.item.intro.trim();
  }

  @override
  Widget build(BuildContext context) {
    final theme = MiuixTheme.of(context);
    final colors = theme.colors;
    final styles = theme.textStyles;
    final stats = <String>[
      if ((_detail?.serialCount ?? 0) > 0) '${_detail!.serialCount} 章',
      if (_detail?.wordNumber != null && _detail!.wordNumber > 0)
        _formatWords(_detail!.wordNumber),
      if ((_detail?.score.trim().isNotEmpty ?? false))
        '评分 ${_detail!.score.trim()}',
      if (widget.item.readCount.trim().isNotEmpty &&
          !(_detail?.score.trim().isNotEmpty ?? false))
        '${widget.item.readCount.trim()} 在读',
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 96,
                height: 132,
                child: MediaCover(item: widget.item),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item.title.trim().isEmpty
                          ? '未命名'
                          : widget.item.title.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: styles.title4.copyWith(color: colors.onBackground),
                    ),
                    if (_metaLine.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        _metaLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: styles.footnote1.copyWith(
                          color: colors.onSurfaceVariantSummary,
                        ),
                      ),
                    ],
                    if (stats.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        stats.join('  ·  '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: styles.footnote1.copyWith(color: colors.primary),
                      ),
                    ],
                    if (widget.item.kind == 'book' && _loading) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const MiuixCircularProgressIndicator(size: 16),
                          const SizedBox(width: 8),
                          Text(
                            '正在读取详情…',
                            style: styles.footnote2.copyWith(
                              color: colors.onSurfaceVariantSummary,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (_failed) ...[
                      const SizedBox(height: 12),
                      Text(
                        '详情读取失败（接口不可用）',
                        style: styles.footnote2.copyWith(color: colors.error),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (_abstract.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              _abstract,
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
              style: styles.paragraph.copyWith(
                color: colors.onSurfaceSecondary,
              ),
            ),
          ] else ...[
            const SizedBox(height: 18),
            Text(
              '这一版还没有接简介来源。',
              style: styles.footnote1.copyWith(
                color: colors.onSurfaceVariantSummary,
              ),
            ),
          ],
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: MiuixButton(
                  onPressed: _busy ? null : _toggleShelf,
                  colors: MiuixButtonDefaults.buttonColors(context),
                  insideMargin: const EdgeInsets.symmetric(vertical: 13),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _inShelf
                            ? LucideIcons.bookmark
                            : LucideIcons.bookmark_plus,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      MiuixText(_inShelf ? '已在书架' : '加入书架'),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: MiuixButton(
                  onPressed: () =>
                      widget.snackbar.showSnackbar('阅读器与播放器尚未接入这一版（只验证界面）'),
                  colors: MiuixButtonDefaults.buttonColorsPrimary(context),
                  insideMargin: const EdgeInsets.symmetric(vertical: 13),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(LucideIcons.play, size: 18),
                      const SizedBox(width: 6),
                      MiuixText('立即阅读'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _formatWords(int words) {
  if (words >= 10000) {
    final value = words / 10000;
    return '${value >= 100 ? value.round() : value.toStringAsFixed(1)} 万字';
  }
  return '$words 字';
}
