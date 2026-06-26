/// Web 端快捷键定义 (P7)
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 新建日记
class NewDiaryIntent extends Intent {
  const NewDiaryIntent();
}

/// 搜索
class SearchIntent extends Intent {
  const SearchIntent();
}

/// 保存
class SaveIntent extends Intent {
  const SaveIntent();
}

/// 编辑模式切换
class EditIntent extends Intent {
  const EditIntent();
}

/// 视图:列表
class ViewListIntent extends Intent {
  const ViewListIntent();
}

/// 视图:日历
class ViewCalendarIntent extends Intent {
  const ViewCalendarIntent();
}

/// 视图:画廊
class ViewGalleryIntent extends Intent {
  const ViewGalleryIntent();
}

/// 返回
class BackIntent extends Intent {
  const BackIntent();
}

/// Web 端快捷键绑定
///
/// 用法:
/// ```dart
/// Shortcuts(
///   shortcuts: WebShortcuts.bindings,
///   child: Actions(
///     actions: WebShortcuts.actions(callbacks),
///     child: child,
///   ),
/// )
/// ```
class WebShortcuts {
  WebShortcuts._();

  static Map<ShortcutActivator, Intent> get bindings => {
    LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyN):
        const NewDiaryIntent(),
    LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyF):
        const SearchIntent(),
    LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyS):
        const SaveIntent(),
    LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyE):
        const EditIntent(),
    LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.digit1):
        const ViewListIntent(),
    LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.digit2):
        const ViewCalendarIntent(),
    LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.digit3):
        const ViewGalleryIntent(),
    LogicalKeySet(LogicalKeyboardKey.escape): const BackIntent(),
  };

  static Map<Type, Action<Intent>> actions({
    required VoidCallback onNewDiary,
    VoidCallback? onSearch,
    VoidCallback? onSave,
    VoidCallback? onEdit,
  }) => {
    NewDiaryIntent: CallbackAction<NewDiaryIntent>(
      onInvoke: (_) => onNewDiary(),
    ),
    SearchIntent: CallbackAction<SearchIntent>(
      onInvoke: (_) => onSearch?.call(),
    ),
    SaveIntent: CallbackAction<SaveIntent>(onInvoke: (_) => onSave?.call()),
    EditIntent: CallbackAction<EditIntent>(onInvoke: (_) => onEdit?.call()),
    ViewListIntent: CallbackAction<ViewListIntent>(onInvoke: (_) => true),
    ViewCalendarIntent:
        CallbackAction<ViewCalendarIntent>(onInvoke: (_) => true),
    ViewGalleryIntent:
        CallbackAction<ViewGalleryIntent>(onInvoke: (_) => true),
    BackIntent: CallbackAction<BackIntent>(
      onInvoke: (_) {
        Navigator.of(rootNavigatorKey.currentContext!).maybePop();
        return true;
      },
    ),
  };
}

/// 全局 navigator key 用于快捷键返回。
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
