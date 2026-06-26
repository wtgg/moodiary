/// Web 端顶部工具栏 (P4/P6)
///
/// 布局:
/// ┌──────────────────────────────────────────────┐
/// │ Logo + 应用名  │  搜索框(Ctrl+F)   │ 主题 同步 │  ← 56px
/// └──────────────────────────────────────────────┘
library;

import 'package:flutter/material.dart';
import 'package:moodiary/persistence/pref.dart';

class WebTopBar extends StatelessWidget implements PreferredSizeWidget {
  const WebTopBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(56);

  /// 切换主题:0=system, 1=light, 2=dark
  /// 通过 PrefUtil 持久化,主 app 的 GetMaterialApp.router 监听 themeMode 重建。
  void _toggleTheme() {
    final current = PrefUtil.getValue<int>('themeMode') ?? 0;
    final next = (current + 1) % 3;
    PrefUtil.setValue<int>('themeMode', next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeMode = PrefUtil.getValue<int>('themeMode') ?? 0;
    final themeIcon = switch (themeMode) {
      1 => Icons.light_mode,
      2 => Icons.dark_mode,
      _ => Icons.brightness_auto,
    };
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
              themeIcon,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            tooltip: '切换主题 (System/Light/Dark)',
            onPressed: _toggleTheme,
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