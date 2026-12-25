/// 卡片视觉：封面、标题、副标题，以及横滑卡片流、网格、区块标题、空态。
///
/// 全部走 Miuix 的 squircle 圆角 + 语义配色，没有任何「档案纸」风格残留。
library;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_miuix/miuix.dart';

import '../../models/media_item.dart';
import '../../services/api_client.dart';

/// 封面。**自身不定尺寸**，由父级决定（网格里用 `Expanded`，卡片流里给死高度）。
///
/// 上游只在部分卡片带绝对地址，其余是后端相对路径 `/src/...`，必须经
/// [ApiClient.absoluteUrl] 换成能直连的地址（它同时把一次性 capability
/// 令牌带上，缺了就是 403）。
class MediaCover extends StatelessWidget {
  const MediaCover({super.key, required this.item, this.cornerRadius = 12});

  final MediaItem item;
  final double cornerRadius;

  @override
  Widget build(BuildContext context) {
    final colors = MiuixTheme.of(context).colors;
    final raw = item.cover.trim();
    final url = raw.isEmpty ? '' : ApiClient.instance.absoluteUrl(raw);
    final shape = MiuixSquircleBorder(cornerRadius: cornerRadius);

    return ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: colors.surfaceContainerHigh),
          if (url.isNotEmpty)
            CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              fadeInDuration: const Duration(milliseconds: 120),
              placeholder: (context, _) =>
                  ColoredBox(color: colors.surfaceContainerHigh),
              errorWidget: (context, _, _) =>
                  _CoverFallback(color: colors.onSurfaceVariantSummary),
            )
          else
            _CoverFallback(color: colors.onSurfaceVariantSummary),
          if (item.badge.trim().isNotEmpty)
            Positioned(left: 6, top: 6, child: _CoverPill(text: item.badge)),
          if (item.ep.trim().isNotEmpty)
            Positioned(right: 6, bottom: 6, child: _CoverPill(text: item.ep)),
        ],
      ),
    );
  }
}

class _CoverFallback extends StatelessWidget {
  const _CoverFallback({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(child: Icon(LucideIcons.book, size: 26, color: color));
  }
}

class _CoverPill extends StatelessWidget {
  const _CoverPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: const Color(0x8C000000),
        shape: MiuixSquircleBorder(cornerRadius: 8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// 一张卡片：封面 + 标题 + 一行副信息。点击整卡给 sink 反馈。
class MediaCard extends StatelessWidget {
  const MediaCard({super.key, required this.item, required this.onTap});

  final MediaItem item;
  final VoidCallback onTap;

  /// 副信息优先作者，其次在看人数，最后评分；都没有就不占那一行。
  String get _subtitle {
    final author = item.author.trim();
    if (author.isNotEmpty) return author;
    final readCount = item.readCount.trim();
    if (readCount.isNotEmpty) return readCount;
    final score = item.score;
    if (score != null && score > 0) return score.toStringAsFixed(1);
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final theme = MiuixTheme.of(context);
    final subtitle = _subtitle;

    return MiuixPressable(
      onPressed: onTap,
      feedbackType: MiuixPressFeedbackType.sink,
      shape: MiuixSquircleBorder(cornerRadius: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 封面吃掉剩余高度，文字行永远拿得到它需要的空间 —— 网格里不会溢出。
          Expanded(child: MediaCover(item: item)),
          const SizedBox(height: 6),
          Text(
            item.title.trim().isEmpty ? '未命名' : item.title.trim(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textStyles.footnote1.copyWith(
              color: theme.colors.onBackground,
            ),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textStyles.footnote2.copyWith(
                color: theme.colors.onSurfaceVariantSummary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 三列网格。用 [NeverScrollableScrollPhysics] + `shrinkWrap`，好嵌进外层列表。
class MediaGrid extends StatelessWidget {
  const MediaGrid({super.key, required this.items, required this.onTap});

  final List<MediaItem> items;
  final ValueChanged<MediaItem> onTap;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: GridView.builder(
        padding: EdgeInsets.zero,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 16,
          crossAxisSpacing: 12,
          childAspectRatio: 0.5,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) =>
            MediaCard(item: items[index], onTap: () => onTap(items[index])),
      ),
    );
  }
}

/// 横滑卡片流（区块用）。高度写死是为了让父级列表只算一次布局。
class MediaRail extends StatelessWidget {
  const MediaRail({super.key, required this.items, required this.onTap});

  static const itemWidth = 104.0;
  static const coverHeight = 140.0;

  /// 封面 140 + 间距 6 + 标题两行 + 副信息一行（按 1.15x 字号留够余量）。
  static const railHeight = coverHeight + 6 + 40 + 18;

  final List<MediaItem> items;
  final ValueChanged<MediaItem> onTap;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: SizedBox(
        height: railHeight,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: items.length,
          separatorBuilder: (context, _) => const SizedBox(width: 12),
          itemBuilder: (context, index) => SizedBox(
            width: itemWidth,
            child: MediaCard(
              item: items[index],
              onTap: () => onTap(items[index]),
            ),
          ),
        ),
      ),
    );
  }
}

/// 区块标题（「排行榜」「猜你喜欢」这类上游下发的块名）。
class MiuixSectionHeader extends StatelessWidget {
  const MiuixSectionHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = MiuixTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
      child: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textStyles.title4.copyWith(
          color: theme.colors.onBackground,
        ),
      ),
    );
  }
}

/// 空态 / 错误态。
class MiuixEmptyState extends StatelessWidget {
  const MiuixEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.summary,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? summary;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = MiuixTheme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: theme.colors.onSurfaceVariantSummary),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textStyles.title4.copyWith(
                color: theme.colors.onBackground,
              ),
            ),
            if (summary != null) ...[
              const SizedBox(height: 6),
              Text(
                summary!,
                textAlign: TextAlign.center,
                style: theme.textStyles.footnote1.copyWith(
                  color: theme.colors.onSurfaceVariantSummary,
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              MiuixButton(onPressed: onAction, child: MiuixText(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
