/// 左侧导航栏骨架 (P4)
///
/// 固定宽度 64px (图标列):
/// - 📅 日记 | 🔍 搜索 | 🏷 分类 | ⚙ 设置 | 🗑 回收站
library;

import 'package:flutter/material.dart';

class SideNavigation extends StatelessWidget {
  const SideNavigation({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Column(
        children: [
          const SizedBox(height: 16),
          _NavIcon(icon: Icons.home_outlined, label: '日记', isSelected: true),
          _NavIcon(icon: Icons.search, label: '搜索'),
          _NavIcon(icon: Icons.category_outlined, label: '分类'),
          const Spacer(),
          _NavIcon(icon: Icons.settings_outlined, label: '设置'),
          _NavIcon(icon: Icons.delete_outline, label: '回收站'),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;

  const _NavIcon({
    required this.icon,
    required this.label,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Tooltip(
        message: label,
        child: IconButton(
          icon: Icon(icon, color: color),
          onPressed: () {},
        ),
      ),
    );
  }
}
