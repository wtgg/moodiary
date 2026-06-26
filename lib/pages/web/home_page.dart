/// Web 端主页骨架 (P4)
///
/// 组装三栏布局: SideNav | ListPanel | DetailPanel
library;

import 'package:flutter/material.dart';
import 'package:moodiary/components/web/side_navigation.dart';
import 'package:moodiary/components/web/list_panel.dart';

class WebHomePage extends StatelessWidget {
  const WebHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // 左栏:侧栏 (64px)
          const SideNavigation(),
          // 中栏:日记列表 (280-400px, 可拖拽)
          SizedBox(width: 320, child: ListPanel()),
          // 右栏:详情面板 (剩余宽度)
          const Expanded(child: Center(child: Text('选择一个日记查看详情'))),
        ],
      ),
    );
  }
}
