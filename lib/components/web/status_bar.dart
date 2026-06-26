/// 底部状态栏 (P3)
///
/// 24px 固定高度,显示同步时间、日记总条数、网络状态。
library;

import 'package:flutter/material.dart';

class StatusBar extends StatelessWidget {
  const StatusBar({
    super.key,
    this.totalDiaries = 0,
    this.lastSyncTime,
    this.isSyncing = false,
  });

  final int totalDiaries;
  final DateTime? lastSyncTime;
  final bool isSyncing;

  String _formatSyncTime() {
    if (lastSyncTime == null) return '未同步';
    final diff = DateTime.now().difference(lastSyncTime!);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inMinutes < 60) return '${diff.inMinutes} 分钟前';
    return '${diff.inHours} 小时前';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          Text(
            '共 $totalDiaries 篇日记',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          if (isSyncing)
            SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: theme.colorScheme.primary,
              ),
            )
          else
            Icon(
              Icons.cloud_outlined,
              size: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          const SizedBox(width: 4),
          Text(
            _formatSyncTime(),
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
