import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/formatter/id_formatter.dart';
import 'package:flutter_hbb/common/simple_ui.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:get/get.dart';

/// Minimal online status indicator without technical jargon or server links.
class OnlineStatusWidget extends StatefulWidget {
  const OnlineStatusWidget({Key? key, this.onSvcStatusChanged})
      : super(key: key);

  final VoidCallback? onSvcStatusChanged;

  @override
  State<OnlineStatusWidget> createState() => _OnlineStatusWidgetState();
}

class _OnlineStatusWidgetState extends State<OnlineStatusWidget> {
  final _svcStopped = Get.isRegistered<RxBool>(tag: 'stop-service')
      ? Get.find<RxBool>(tag: 'stop-service')
      : false.obs;
  Timer? _updateTimer;

  @override
  void initState() {
    super.initState();
    _updateTimer = periodic_immediate(const Duration(seconds: 1), () async {
      await _updateStatus();
    });
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    super.dispose();
  }

  Future<void> _updateStatus() async {
    try {
      final status =
          jsonDecode(await bind.mainGetConnectStatus()) as Map<String, dynamic>;
      final statusNum = status['status_num'] as int? ?? -1;
      if (statusNum == 0) {
        stateGlobal.svcStatus.value = SvcStatus.connecting;
      } else if (statusNum == 1) {
        stateGlobal.svcStatus.value = SvcStatus.ready;
      } else {
        stateGlobal.svcStatus.value = SvcStatus.notReady;
      }
      if (status['video_conn_count'] is int) {
        stateGlobal.videoConnCount.value = status['video_conn_count'] as int;
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      widget.onSvcStatusChanged?.call();
      final stopped = _svcStopped.value;
      final status = stateGlobal.svcStatus.value;
      final dotColor = stopped || status == SvcStatus.connecting
          ? SimplePalette.warning
          : (status == SvcStatus.ready
              ? SimplePalette.success
              : SimplePalette.danger);
      final label = stopped
          ? '本机服务已暂停'
          : status == SvcStatus.connecting
              ? '正在准备连接...'
              : status == SvcStatus.ready
                  ? '已就绪'
                  : '网络未就绪';
      return SizedBox(
        height: 40,
        child: Row(
          children: [
            const SizedBox(width: 16),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: SimplePalette.textSecondary,
              ),
            ),
            if (stopped) ...[
              const SizedBox(width: 12),
              TextButton(
                onPressed: () => start_service(true),
                child: const Text('重新开启'),
              ),
            ],
          ],
        ),
      );
    });
  }
}

/// Simplified standalone ConnectionPage retained for compatibility.
class ConnectionPage extends StatefulWidget {
  const ConnectionPage({Key? key}) : super(key: key);

  @override
  State<ConnectionPage> createState() => _ConnectionPageState();
}

class _ConnectionPageState extends State<ConnectionPage> {
  final _idController = IDTextEditingController();

  @override
  void dispose() {
    _idController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: SimplePalette.bg,
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SimpleCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '远程连接',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: SimplePalette.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _idController,
                  inputFormatters: [IDTextInputFormatter()],
                  decoration: InputDecoration(
                    hintText: '输入对方设备 ID',
                    filled: true,
                    fillColor: SimplePalette.surfaceSubtle,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: SimplePalette.border),
                    ),
                  ),
                  onSubmitted: (_) => connect(context, _idController.id),
                ),
                const SizedBox(height: 16),
                SimplePrimaryButton(
                  label: '连接',
                  onPressed: () => connect(context, _idController.id),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
