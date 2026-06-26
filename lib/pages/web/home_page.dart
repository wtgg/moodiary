/// Web 端主页 (P3/P4)
///
/// 完整三栏布局:
/// ┌────────────────────────────────────────────┐
/// │              WebTopBar                       │ 56px
/// ├────┬────────┬────┬──────────────────────────┤
/// │   │ List   │ ║  │                          │
/// │Nav│ Panel  │ ║  │ Detail Panel             │
/// │64 │240-480 │ ║  │ (剩余宽度)                │
/// │px │ 拖拽   │ ║  │                          │
/// ├────┴────────┴────┴──────────────────────────┤
/// │              StatusBar                       │ 24px
/// └────────────────────────────────────────────┘
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:moodiary/components/web/detail_panel.dart';
import 'package:moodiary/components/web/list_panel.dart';
import 'package:moodiary/components/web/resizable_divider.dart';
import 'package:moodiary/components/web/side_navigation.dart';
import 'package:moodiary/components/web/status_bar.dart';
import 'package:moodiary/components/web/web_top_bar.dart';
import 'package:moodiary/router/web_app_routes.dart';
import 'package:moodiary/utils/shortcuts.dart';

class WebHomePage extends StatefulWidget {
  const WebHomePage({super.key});

  @override
  State<WebHomePage> createState() => _WebHomePageState();
}

class _WebHomePageState extends State<WebHomePage> {
  /// 中栏(列表)宽度,默认 320px,可拖拽 240~480px。
  double _listWidth = 320;

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: WebShortcuts.bindings,
      child: Actions(
        actions: WebShortcuts.actions(
          onNewDiary: () => Get.toNamed(WebAppRoutes.editor),
        ),
        child: Scaffold(
          appBar: const WebTopBar(),
          body: Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    // 左栏:侧栏 (64px 固定)
                    const SideNavigation(),
                    // 中栏:日记列表 (可拖拽调整宽度)
                    SizedBox(width: _listWidth, child: const ListPanel()),
                    // 拖拽分割线
                    ResizableDivider(
                      onResize: (delta) {
                        setState(() {
                          _listWidth = (_listWidth + delta).clamp(240, 480);
                        });
                      },
                    ),
                    // 右栏:详情面板 (剩余宽度)
                    const Expanded(child: DetailPanel()),
                  ],
                ),
              ),
              // 底部状态栏
              const StatusBar(totalDiaries: 0),
            ],
          ),
        ),
      ),
    );
  }
}
