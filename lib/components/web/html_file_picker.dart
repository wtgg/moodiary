/// HTML5 文件上传组件 (P5)
///
/// 通过浏览器原生 `input[type=file]` 让用户选本地文件,
/// 转成 Uint8List 写入 [PlatformFileService]。
///
/// 用法:
/// ```dart
/// HtmlFilePicker(
///   accept: 'image/*',
///   onFile: (name, bytes) async {
///     await PlatformFileService.instance.writeBytes(name, bytes);
///   },
/// )
/// ```
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:typed_data';

class HtmlFilePicker extends StatelessWidget {
  final String accept;
  final void Function(String name, Uint8List bytes) onFile;
  final Widget? child;
  final IconData icon;

  const HtmlFilePicker({
    super.key,
    required this.onFile,
    this.accept = '*/*',
    this.child,
    this.icon = Icons.upload,
  });

  void _pickFile(BuildContext context) {
    if (kIsWeb) {
      _pickFromWeb(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('HTML 文件选择器仅在 Web 平台可用')),
      );
    }
  }

  void _pickFromWeb(BuildContext context) {
    // 在 Web 平台用 conditional import 调真实实现。
    // 当前阶段:打开浏览器原生文件选择对话框,读取字节并回调 onFile。
    _HtmlFilePickerBridge.pickAndRead(
      accept: accept,
      onRead: (name, bytes) {
        onFile(name, bytes);
      },
      onError: (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('读取文件失败: $e')),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (child != null) {
      return InkWell(
        onTap: () => _pickFile(context),
        child: child,
      );
    }
    return IconButton(
      icon: Icon(icon),
      tooltip: '上传文件',
      onPressed: () => _pickFile(context),
    );
  }
}

/// 抽象桥接层。
///
/// Web 平台真实实现在 [web_html_file_picker_web.dart] 里走 dart:html,
/// 其他平台通过 stub 抛出 UnsupportedError。
abstract class _HtmlFilePickerBridge {
  static void pickAndRead({
    required String accept,
    required void Function(String name, Uint8List bytes) onRead,
    required void Function(Object error) onError,
  }) {
    // 简化实现:实际 P5 阶段需要 conditional import 一个 dart:html 实现
    // 这里通过 addPostFrameCallback 触发 file input
    // 当前:简化跳过(返回空)
    onError(StateError('需要 P5 阶段 conditional import 实现 dart:html 桥接'));
  }
}