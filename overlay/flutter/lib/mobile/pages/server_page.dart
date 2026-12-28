import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common/simple_ui.dart';
import 'package:provider/provider.dart';

import '../../common.dart';
import '../../common/widgets/dialog.dart';
import '../../models/platform_model.dart';
import '../../models/server_model.dart';
import 'home_page.dart';

class ServerPage extends StatefulWidget implements PageShape {
  @override
  final title = '被连接';

  @override
  final icon = const Icon(Icons.phonelink_rounded);

  @override
  final appBarActions = const [];

  ServerPage({Key? key}) : super(key: key);

  @override
  State<StatefulWidget> createState() => _ServerPageState();
}

class _ServerPageState extends State<ServerPage> {
  Timer? _updateTimer;
  bool _permanentPasswordSet = false;

  @override
  void initState() {
    super.initState();
    _updateTimer = periodic_immediate(const Duration(seconds: 2), () async {
      await gFFI.serverModel.fetchID();
      final permSet =
          (await bind.mainGetCommon(key: 'permanent-password-set')) == 'true';
      if (mounted && permSet != _permanentPasswordSet) {
        setState(() => _permanentPasswordSet = permSet);
      }
    });
    gFFI.serverModel.checkAndroidPermission();
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    checkService();
    return ChangeNotifierProvider.value(
      value: gFFI.serverModel,
      child: Consumer<ServerModel>(
        builder: (context, serverModel, _) {
          final rawId = serverModel.serverId.text.trim();
          final idReady = rawId.isNotEmpty && !rawId.contains('...');
          return SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ListView(
                  controller: serverModel.controller,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  children: [
                    SimpleCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                '本机设备 ID',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: SimplePalette.textSecondary,
                                ),
                              ),
                              const Spacer(),
                              _buildStatusChip(serverModel),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: SimplePalette.surfaceSubtle,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: SimplePalette.border),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    idReady ? rawId : '正在获取...',
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.5,
                                      color: SimplePalette.textPrimary,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: '复制设备 ID',
                                  onPressed: idReady
                                      ? () => copySimpleText(rawId,
                                          label: '设备 ID')
                                      : null,
                                  icon: const Icon(Icons.copy_rounded,
                                      color: SimplePalette.primary),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            '固定密码',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: SimplePalette.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: SimplePalette.surfaceSubtle,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: SimplePalette.border),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _permanentPasswordSet
                                      ? Icons.verified_user_rounded
                                      : Icons.lock_outline_rounded,
                                  color: _permanentPasswordSet
                                      ? SimplePalette.success
                                      : SimplePalette.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _permanentPasswordSet
                                        ? '已设置固定密码（••••••••）'
                                        : '未设置固定密码',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: SimplePalette.textPrimary,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    showSimplePermanentPasswordDialog(
                                      onSaved: () {
                                        if (mounted) {
                                          setState(() =>
                                              _permanentPasswordSet = true);
                                        }
                                      },
                                    );
                                  },
                                  child: Text(
                                    _permanentPasswordSet ? '修改' : '去设置',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: SimplePalette.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (isAndroid)
                            SimplePrimaryButton(
                              label: serverModel.isStart ? '停止被连接' : '开启被连接',
                              icon: serverModel.isStart
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded,
                              backgroundColor: serverModel.isStart
                                  ? SimplePalette.danger
                                  : SimplePalette.primary,
                              onPressed: () => serverModel.toggleService(),
                            )
                          else
                            const Text(
                              '请用其他设备输入上方设备 ID 与固定密码进行连接。',
                              style: TextStyle(
                                fontSize: 13,
                                color: SimplePalette.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (serverModel.clients.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _ActiveConnectionsCard(serverModel: serverModel),
                    ],
                    if (isAndroid) ...[
                      const SizedBox(height: 18),
                      SimpleCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '被控权限',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: SimplePalette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              activeColor: SimplePalette.primary,
                              title: const Text('允许查看屏幕'),
                              subtitle: const Text(
                                '开启后其他设备可以看到本机画面',
                                style: TextStyle(fontSize: 12),
                              ),
                              value: serverModel.mediaOk,
                              onChanged: (_) => serverModel.toggleService(),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              activeColor: SimplePalette.primary,
                              title: const Text('允许远程操作'),
                              subtitle: const Text(
                                '开启后其他设备可以点击和滑动本机屏幕',
                                style: TextStyle(fontSize: 12),
                              ),
                              value: serverModel.inputOk,
                              onChanged: (_) => serverModel.toggleInput(),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              activeColor: SimplePalette.primary,
                              title: const Text('同步剪贴板'),
                              subtitle: const Text(
                                '开启后两端可直接复制粘贴文字',
                                style: TextStyle(fontSize: 12),
                              ),
                              value: serverModel.clipboardOk,
                              onChanged: (_) => serverModel.toggleClipboard(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusChip(ServerModel serverModel) {
    if (!serverModel.isStart && isAndroid) {
      return _chip('未开启', SimplePalette.textMuted, SimplePalette.surfaceSubtle);
    }
    if (serverModel.connectStatus == 1) {
      return _chip('已就绪', SimplePalette.success, SimplePalette.successSoft);
    } else if (serverModel.connectStatus == 0) {
      return _chip('准备中', SimplePalette.warning, SimplePalette.warningSoft);
    } else {
      return _chip('未就绪', SimplePalette.danger, SimplePalette.dangerSoft);
    }
  }

  Widget _chip(String text, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class _ActiveConnectionsCard extends StatelessWidget {
  final ServerModel serverModel;

  const _ActiveConnectionsCard({required this.serverModel});

  @override
  Widget build(BuildContext context) {
    return SimpleCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '当前连接',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: SimplePalette.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...serverModel.clients.map((client) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClientInfo(client),
                  const SizedBox(height: 8),
                  if (client.authorized)
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SimplePalette.danger,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          bind.cmCloseConnection(connId: client.id);
                          gFFI.invokeMethod('cancel_notification', client.id);
                        },
                        label: const Text('断开'),
                      ),
                    )
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () =>
                              serverModel.sendLoginResponse(client, false),
                          child: const Text('拒绝'),
                        ),
                        const SizedBox(width: 8),
                        if (serverModel.approveMode != 'password')
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: SimplePalette.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () =>
                                serverModel.sendLoginResponse(client, true),
                            child: const Text('允许连接'),
                          ),
                      ],
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

void checkService() async {
  gFFI.invokeMethod('check_service');
}

/// Preserved widget used by ServerModel.showClientDialog.
class ClientInfo extends StatelessWidget {
  final Client client;
  ClientInfo(this.client);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _buildAvatar(context),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  client.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: SimplePalette.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  client.peerId,
                  style: const TextStyle(
                    fontSize: 12,
                    color: SimplePalette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(BuildContext context) {
    final fallback = CircleAvatar(
      backgroundColor: SimplePalette.primarySoft,
      foregroundColor: SimplePalette.primary,
      child: Text(client.name.isNotEmpty ? client.name[0] : '?'),
    );
    return buildAvatarWidget(
          avatar: client.avatar,
          size: 40,
          fallback: fallback,
        ) ??
        fallback;
  }
}

/// Preserved Android native channel callback initializer called from main.dart.
void androidChannelInit() {
  gFFI.setMethodCallHandler((method, arguments) {
    debugPrint('flutter got android msg,$method,$arguments');
    try {
      switch (method) {
        case 'start_capture':
          {
            gFFI.dialogManager.dismissAll();
            gFFI.serverModel.updateClientState();
            break;
          }
        case 'on_state_changed':
          {
            var name = arguments['name'] as String;
            var value = arguments['value'] as String == 'true';
            debugPrint('from jvm:on_state_changed,$name:$value');
            gFFI.serverModel.changeStatue(name, value);
            break;
          }
        case 'on_android_permission_result':
          {
            var type = arguments['type'] as String;
            var result = arguments['result'] as bool;
            AndroidPermissionManager.complete(type, result);
            break;
          }
        case 'on_media_projection_canceled':
          {
            gFFI.serverModel.stopService();
            break;
          }
        case 'msgbox':
          {
            var type = arguments['type'] as String;
            var title = arguments['title'] as String;
            var text = arguments['text'] as String;
            var link = (arguments['link'] ?? '') as String;
            msgBox(gFFI.sessionId, type, title, text, link, gFFI.dialogManager);
            break;
          }
        case 'stop_service':
          {
            if (gFFI.serverModel.isStart) {
              gFFI.serverModel.stopService();
            }
            break;
          }
      }
    } catch (e) {
      debugPrintStack(label: 'MethodCallHandler err:$e');
    }
    return '';
  });
}
