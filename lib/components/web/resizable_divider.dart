/// 可拖拽分割线 (P3)
///
/// 用于三栏布局中左右两栏的宽度调整。
/// 按住拖拽时变更父级 [onResize] 回调,松开后通过 [onResizeEnd] 持久化。
library;

import 'package:flutter/material.dart';

class ResizableDivider extends StatelessWidget {
  const ResizableDivider({
    super.key,
    required this.onResize,
    this.onResizeEnd,
    this.thickness = 4,
  });

  /// 拖拽过程中的回调,delta 是本次拖拽的水平偏移(px)。
  final void Function(double delta) onResize;

  /// 拖拽结束的回调,用于持久化最终宽度。
  final VoidCallback? onResizeEnd;

  /// 分割线厚度,默认 4px。
  final double thickness;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        onHorizontalDragUpdate: (details) => onResize(details.delta.dx),
        onHorizontalDragEnd: (_) => onResizeEnd?.call(),
        child: Container(
          width: thickness,
          color: Colors.transparent,
          child: Center(
            child: Container(
              width: 2,
              height: 32,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
