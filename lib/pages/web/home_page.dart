/// Web 端主页骨架 (P4)
///
/// 组装三栏布局: SideNav | ListPanel | DetailPanel
library;

import 'package:flutter/material.dart';
import 'package:moodiary/components/web/detail_panel.dart';
import 'package:moodiary/components/web/list_panel.dart';
import 'package:moodiary/components/web/side_navigation.dart';
import 'package:moodiary/components/web/web_top_bar.dart';

class WebHomePage extends StatelessWidget {
  const WebHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const WebTopBar(),
      body: Row(
        children: [
          // 左栏:侧栏 (64px 固定)
          const SideNavigation(),
          // 中栏:日记列表 (默认 320px, P4.2 后续可做成拖拽调整)
          SizedBox(width: 320, child: ListPanel()),
          // 右栏:详情面板 (剩余宽度)
          const Expanded(child: DetailPanel()),
        ],
      ),
    );
  }
}
