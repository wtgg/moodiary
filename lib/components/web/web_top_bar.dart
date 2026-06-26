/// Web 端顶部工具栏 (P4)
///
/// 布局:
/// ┌──────────────────────────────────────────────┐
/// │ Logo + 应用名  │  搜索框(Ctrl+F)   │ 主题 同步 │  ← 56px
/// └──────────────────────────────────────────────┘
library;

import 'package:flutter/material.dart';

class WebTopBar extends StatelessWidget implements PreferredSizeWidget {
  const WebTopBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outlineVariant,
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        children: [
          // 左侧:Logo + 应用名
          const SizedBox(width: 16),
          Icon(Icons.auto_stories, color: theme.colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Text(
            'Moodiary',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 24),
          // 中间:搜索框
          SizedBox(
            width: 320,
            height: 36,
            child: TextField(
              decoration: InputDecoration(
                hintText: '搜索日记... (Ctrl+F)',
                prefixIcon: const Icon(Icons.search, size: 18),
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                isDense: true,
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
          ),
          const Spacer(),
          // 右侧:主题切换 + 同步状态
          IconButton(
            icon: Icon(
              Icons.light_mode_outlined,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            tooltip: '切换主题',
            onPressed: () {},
          ),
          IconButton(
            icon: Icon(Icons.sync, color: theme.colorScheme.onSurfaceVariant),
            tooltip: '同步状态',
            onPressed: () {},
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}
