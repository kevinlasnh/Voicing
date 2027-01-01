import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'saved_server.dart';

/// 长按设备后直接选中当前显示名，允许立即打字替换。控制器属于弹窗，
/// 即使电脑同时重连、菜单刷新或键盘收起，也不会覆盖正在编辑的内容。
class DeviceNameDialog extends StatefulWidget {
  const DeviceNameDialog({
    super.key,
    required this.server,
    required this.onSave,
    required this.onDelete,
  });

  final SavedServer server;
  final Future<bool> Function(String name) onSave;
  final Future<bool> Function() onDelete;

  @override
  State<DeviceNameDialog> createState() => _DeviceNameDialogState();
}

class _DeviceNameDialogState extends State<DeviceNameDialog> {
  late final TextEditingController _name;
  bool _saving = false;
  bool _confirming = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final name = widget.server.displayName;
    _name = TextEditingController.fromValue(TextEditingValue(
      text: name,
      selection: TextSelection(baseOffset: 0, extentOffset: name.length),
    ));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _confirming) return;
    final normalized = SavedServer.normalizeName(_name.text);
    // 用户没有修改时保留现有备注状态，特别是原名在弹窗期间改变的场景。
    if (normalized == widget.server.displayName) {
      Navigator.pop(context);
      return;
    }
    setState(() => _saving = true);
    final saved = await widget.onSave(normalized);
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context);
    } else {
      setState(() {
        _saving = false;
        _error = '未能保存，请检查设备后重试';
      });
    }
  }

  Future<void> _delete() async {
    if (_saving || _confirming) return;
    _confirming = true;
    FocusScope.of(context).unfocus();
    final removed = await widget.onDelete();
    if (!mounted) return;
    _confirming = false;
    if (removed) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_saving,
        child: AlertDialog(
          scrollable: true,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          titlePadding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
          title: Row(children: [
            const Expanded(child: Text('编辑设备名称')),
            IconButton(
              tooltip: '删除设备',
              onPressed: _saving ? null : _delete,
              icon: const Icon(Icons.delete_outline,
                  size: 22, color: AppColors.error),
            ),
          ]),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _name,
                autofocus: true,
                autocorrect: false,
                readOnly: _saving,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: '设备名称',
                  hintText: widget.server.originalName,
                  helperText: '仅在本机显示，留空恢复原名',
                  helperMaxLines: 2,
                  errorText: _error,
                  errorMaxLines: 2,
                  suffixIcon: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _name,
                    builder: (context, value, _) => value.text.isEmpty
                        ? const SizedBox.shrink()
                        : IconButton(
                            tooltip: '清空名称',
                            onPressed: _saving ? null : _name.clear,
                            icon: const Icon(Icons.close, size: 18),
                          ),
                  ),
                ),
              ),
              if (widget.server.localName.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Text('原名  ${widget.server.originalName}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.hint),
              ],
            ],
          ),
          actions: [
            TextButton(
                onPressed: _saving ? null : () => Navigator.pop(context),
                child: const Text('取消')),
            FilledButton(
                onPressed: _saving ? null : _save, child: const Text('保存')),
          ],
        ),
      );
}
