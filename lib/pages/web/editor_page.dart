/// Web 端编辑器页面 (P4)
///
/// 全屏弹窗式日记编辑器:
/// - 标题输入
/// - flutter_quill 富文本编辑器
/// - 保存到 IsarStore
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:get/get.dart';
import 'package:moodiary/common/models/isar/diary.dart';
import 'package:moodiary/persistence/isar.dart';
import 'package:uuid/uuid.dart';

class WebEditorPage extends StatefulWidget {
  /// 编辑已有日记时传入,新建时传 null。
  final Diary? diary;

  const WebEditorPage({super.key, this.diary});

  @override
  State<WebEditorPage> createState() => _WebEditorPageState();
}

class _WebEditorPageState extends State<WebEditorPage> {
  late final TextEditingController _titleController;
  late QuillController _quillController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.diary?.title ?? '');
    _quillController = QuillController.basic();
    if (widget.diary != null && widget.diary!.content.isNotEmpty) {
      try {
        final delta = Document.fromJson(
          jsonDecode(widget.diary!.content) as List<dynamic>,
        );
        _quillController = QuillController(
          document: delta,
          selection: const TextSelection.collapsed(offset: 0),
        );
      } catch (_) {
        // content 不是合法 delta,保持空白
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _quillController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final now = DateTime.now();
      final diary = widget.diary ?? Diary();
      diary.id = widget.diary?.id ?? const Uuid().v4();
      diary.title = _titleController.text.trim().isEmpty
          ? '未命名日记'
          : _titleController.text.trim();
      diary.content = jsonEncode(_quillController.document.toDelta().toJson());
      diary.contentText = _quillController.document.toPlainText();
      diary.time = now;
      diary.lastModified = now;

      await IsarUtil.insertADiary(diary);
      if (mounted) Get.back(result: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _titleController,
          decoration: const InputDecoration(
            hintText: '日记标题',
            border: InputBorder.none,
          ),
          style: theme.textTheme.titleLarge,
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('保存'),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Get.back(),
          ),
        ],
      ),
      body: Column(
        children: [
          QuillSimpleToolbar(controller: _quillController),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: QuillEditor.basic(
                controller: _quillController,
                config: const QuillEditorConfig(
                  placeholder: '开始写日记...',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
