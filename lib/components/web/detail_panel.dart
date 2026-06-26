/// Web 端详情面板骨架 (P4)
///
/// 右侧面板:显示日记详情、富文本/Markdown 渲染、媒体网格
library;

import 'package:flutter/material.dart';

/// Web 端详情面板
///
/// 当前为骨架占位,后续 P4/P5 补充:
/// - 阅读/编辑模式切换
/// - flutter_quill 富文本渲染
/// - 媒体缩略图网格
/// - 元数据(心情/天气/标签等)
class DetailPanel extends StatelessWidget {
  const DetailPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.article_outlined,
            size: 64,
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 16),
          Text(
            '选择一个日记',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '从左侧列表中选择一篇日记查看详情',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}
