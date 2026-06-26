/// Web 端路由注册表 (P4)
library;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:moodiary/pages/web/home_page.dart';
import 'package:moodiary/router/app_routes.dart';
import 'package:moodiary/router/web_app_routes.dart';

/// Web 端专用路由列表
///
/// 在 main.dart 中通过 `kIsWeb ? WebAppPages.routes : AppPages.routes` 选择。
/// 复用既有页面（如 SettingsPage）时直接引用原文件。
/// 新页面（如 WebHomePage、WebEditorPage）在 `lib/pages/web/` 下。
abstract class WebAppPages {
  static final List<GetPage> routes = [
    GetPage(name: WebAppRoutes.home, page: () => const WebHomePage()),
    GetPage(
      name: WebAppRoutes.editor,
      page: () => const Scaffold(body: Center(child: Text('编辑器 (P4 待实现)'))),
    ),
    GetPage(
      name: WebAppRoutes.detail,
      page: () => const Scaffold(body: Center(child: Text('详情页 (P4 待实现)'))),
    ),
    GetPage(
      name: WebAppRoutes.settings,
      page: () => const Scaffold(body: Center(child: Text('设置页 (P4 待实现)'))),
    ),
    GetPage(
      name: WebAppRoutes.webdav,
      page: () =>
          const Scaffold(body: Center(child: Text('WebDAV 设置 (P4 待实现)'))),
    ),
    // 兼容原有路由（Web 端不需要启动页/锁页）
    GetPage(name: AppRoutes.homePage, page: () => const WebHomePage()),
  ];
}
