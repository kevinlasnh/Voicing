import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'saved_server.dart';

/// 仅相机不可用时保留原有手动地址入口。输入状态归对话框持有，退场动画
/// 完成后由表单自行释放，避免异步保存期间重复点击或提前释放文本控制器。
class ManualServerDialog extends StatefulWidget {
  const ManualServerDialog({super.key, required this.ip, required this.port});

  final String ip;
  final int port;

  @override
  State<ManualServerDialog> createState() => _ManualServerDialogState();
}

class _ManualServerDialogState extends State<ManualServerDialog> {
  final _form = GlobalKey<FormState>();
  late String _ip = widget.ip;
  late String _port = widget.port.toString();

  void _connect() {
    if (!_form.currentState!.validate()) return;
    final result = (ip: _ip.trim(), port: SavedServer.readPort(_port)!);
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: const Text('手动输入 IP'),
        content: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              autofocus: true,
              initialValue: _ip,
              onChanged: (value) => _ip = value,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                  labelText: 'PC IP', hintText: '192.168.1.23'),
              validator: (s) => SavedServer.validEndpoint(s?.trim() ?? '', 1)
                  ? null
                  : '请输入有效的 IPv4 地址',
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              initialValue: _port,
              onChanged: (value) => _port = value,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _connect(),
              decoration: const InputDecoration(labelText: '端口'),
              validator: (s) {
                final port = SavedServer.readPort(s);
                return port != null && port > 0 && port <= 65535
                    ? null
                    : '端口范围为 1 至 65535';
              },
            ),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('取消')),
          FilledButton(onPressed: _connect, child: const Text('连接')),
        ],
      );
}
