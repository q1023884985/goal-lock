import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/formatter/id_formatter.dart';
import 'package:flutter_hbb/common/simple_ui.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/desktop/pages/desktop_tab_page.dart';
import 'package:flutter_hbb/models/peer_model.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:flutter_hbb/utils/multi_window_manager.dart';
import 'package:flutter_hbb/utils/platform_channel.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';
import 'package:window_size/window_size.dart' as window_size;

const borderColor = Color(0xFF2F65BA);

class DesktopHomePage extends StatefulWidget {
  const DesktopHomePage({Key? key}) : super(key: key);

  @override
  State<DesktopHomePage> createState() => _DesktopHomePageState();
}

class _DesktopHomePageState extends State<DesktopHomePage>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver, WindowListener {
  @override
  bool get wantKeepAlive => true;

  StreamSubscription? _uniLinksSubscription;
  Timer? _updateTimer;

  final RxBool svcStopped = false.obs;
  final RxBool _block = false.obs;
  final RxBool _permanentPasswordSet = false.obs;

  final IDTextEditingController _idController = IDTextEditingController();
  final TextEditingController _idEditingController = TextEditingController();
  final FocusNode _idFocusNode = FocusNode();

  late final Peers _recentPeers;
  bool _isWindowMinimized = false;

  @override
  void initState() {
    super.initState();
    _recentPeers = Peers(
      name: 'simple_desktop_recent_peers',
      getInitPeers: null,
      loadEvent: 'load_recent_peers',
    );
    _recentPeers.addListener(_onRecentPeersChanged);

    Get.put<RxBool>(svcStopped, tag: 'stop-service');
    Get.put<IDTextEditingController>(_idController);
    Get.put<TextEditingController>(_idEditingController);

    _updateTimer = periodic_immediate(const Duration(seconds: 1), () async {
      await gFFI.serverModel.fetchID();
      final stopped = await mainGetBoolOption(kOptionStopService);
      if (stopped != svcStopped.value) {
        svcStopped.value = stopped;
      }
      final permSet =
          (await bind.mainGetCommon(key: 'permanent-password-set')) == 'true';
      if (permSet != _permanentPasswordSet.value) {
        _permanentPasswordSet.value = permSet;
      }
      await _refreshConnectStatus();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final lastRemoteId = await bind.mainGetLastRemoteId();
      if (mounted && lastRemoteId.isNotEmpty && _idController.id.isEmpty) {
        setState(() {
          _idController.id = lastRemoteId;
          _idEditingController.text = _idController.text;
        });
      }
      bind.mainLoadRecentPeers();
    });

    rustDeskWinManager.registerActiveWindowListener(onActiveWindowChanged);
    _registerWindowMethodHandler();
    _uniLinksSubscription = listenUniLinks();
    windowManager.addListener(this);
    WidgetsBinding.instance.addObserver(this);
  }

  void _onRecentPeersChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _refreshConnectStatus() async {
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

  void _registerWindowMethodHandler() {
    Map<String, dynamic> screenToMap(window_size.Screen screen) => {
          'frame': {
            'l': screen.frame.left,
            't': screen.frame.top,
            'r': screen.frame.right,
            'b': screen.frame.bottom,
          },
          'visibleFrame': {
            'l': screen.visibleFrame.left,
            't': screen.visibleFrame.top,
            'r': screen.visibleFrame.right,
            'b': screen.visibleFrame.bottom,
          },
          'scaleFactor': screen.scaleFactor,
        };

    bool isChattyMethod(String methodName) {
      return methodName == kWindowBumpMouse;
    }

    rustDeskWinManager.setMethodHandler((call, fromWindowId) async {
      if (!isChattyMethod(call.method)) {
        debugPrint(
            '[Main] call ${call.method} with args ${call.arguments} from window $fromWindowId');
      }
      if (call.method == kWindowMainWindowOnTop) {
        windowOnTop(null);
      } else if (call.method == kWindowRefreshCurrentUser) {
        gFFI.userModel.refreshCurrentUser();
      } else if (call.method == kWindowGetScreenList) {
        return jsonEncode(
            (await window_size.getScreenList()).map(screenToMap).toList());
      } else if (call.method == kWindowActionRebuild) {
        reloadCurrentWindow();
      } else if (call.method == kWindowEventShow) {
        await rustDeskWinManager.registerActiveWindow(call.arguments['id']);
      } else if (call.method == kWindowEventHide) {
        await rustDeskWinManager.unregisterActiveWindow(call.arguments['id']);
      } else if (call.method == kWindowConnect) {
        await connectMainDesktop(
          call.arguments['id'],
          isFileTransfer: call.arguments['isFileTransfer'],
          isViewCamera: call.arguments['isViewCamera'],
          isTerminal: call.arguments['isTerminal'],
          isTcpTunneling: call.arguments['isTcpTunneling'],
          isRDP: call.arguments['isRDP'],
          password: call.arguments['password'],
          forceRelay: call.arguments['forceRelay'],
          connToken: call.arguments['connToken'],
          loginMethod: call.arguments['loginMethod'] ?? '',
        );
      } else if (call.method == kWindowBumpMouse) {
        return RdPlatformChannel.instance.bumpMouse(
            dx: call.arguments['dx'], dy: call.arguments['dy']);
      } else if (call.method == kWindowEventMoveTabToNewWindow) {
        final args = call.arguments.split(',');
        int? windowId;
        try {
          windowId = int.parse(args[0]);
        } catch (e) {
          debugPrint("Failed to parse window id '${call.arguments}': $e");
        }
        WindowType? windowType;
        try {
          windowType = WindowType.values.byName(args[3]);
        } catch (e) {
          debugPrint("Failed to parse window type '${call.arguments}': $e");
        }
        if (windowId != null && windowType != null) {
          await rustDeskWinManager.moveTabToNewWindow(
              windowId, args[1], args[2], windowType);
        }
      } else if (call.method == kWindowEventOpenMonitorSession) {
        final args = jsonDecode(call.arguments);
        final windowId = args['window_id'] as int;
        final peerId = args['peer_id'] as String;
        final display = args['display'] as int;
        final displayCount = args['display_count'] as int;
        final windowType = args['window_type'] as int;
        final screenRect = parseParamScreenRect(args);
        await rustDeskWinManager.openMonitorSession(
            windowId, peerId, display, displayCount, screenRect, windowType);
      } else if (call.method == kWindowEventRemoteWindowCoords) {
        final windowId = int.tryParse(call.arguments);
        if (windowId != null) {
          return jsonEncode(
              await rustDeskWinManager.getOtherRemoteWindowCoords(windowId));
        }
      }
    });
  }

  @override
  void dispose() {
    _uniLinksSubscription?.cancel();
    _updateTimer?.cancel();
    _recentPeers.removeListener(_onRecentPeersChanged);
    _recentPeers.dispose();
    _idController.dispose();
    _idEditingController.dispose();
    _idFocusNode.dispose();
    windowManager.removeListener(this);
    WidgetsBinding.instance.removeObserver(this);
    if (Get.isRegistered<RxBool>(tag: 'stop-service')) {
      Get.delete<RxBool>(tag: 'stop-service');
    }
    if (Get.isRegistered<IDTextEditingController>()) {
      Get.delete<IDTextEditingController>();
    }
    if (Get.isRegistered<TextEditingController>()) {
      Get.delete<TextEditingController>();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      shouldBeBlocked(_block, canBeBlocked);
    }
  }

  @override
  void onWindowEvent(String eventName) {
    super.onWindowEvent(eventName);
    if (eventName == 'minimize') {
      _isWindowMinimized = true;
    } else if (eventName == 'maximize' || eventName == 'restore') {
      if (_isWindowMinimized && isWindows) {
        Get.forceAppUpdate();
      }
      _isWindowMinimized = false;
    }
  }

  @override
  void onWindowEnterFullScreen() {
    stateGlobal.resizeEdgeSize.value = 0;
  }

  @override
  void onWindowLeaveFullScreen() {
    stateGlobal.resizeEdgeSize.value = stateGlobal.isMaximized.isTrue
        ? kMaximizeEdgeSize
        : windowResizeEdgeSize;
  }

  @override
  void onWindowClose() {
    super.onWindowClose();
    bind.mainOnMainWindowClose();
  }

  void _onConnect([String? targetId]) {
    final id = (targetId ?? _idController.id).replaceAll(' ', '').trim();
    if (id.isEmpty) {
      showToast('请输入对方设备的 ID');
      return;
    }
    connect(context, id);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return buildRemoteBlock(
      block: _block,
      mask: true,
      use: canBeBlocked,
      child: ChangeNotifierProvider.value(
        value: gFFI.serverModel,
        child: Container(
          color: SimplePalette.bg,
          child: SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(36, 12, 36, 36),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 900),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth >= 680;
                            if (isWide) {
                              return IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      flex: 11,
                                      child: _buildMyDeviceCard(),
                                    ),
                                    const SizedBox(width: 24),
                                    Expanded(
                                      flex: 10,
                                      child: _buildConnectCard(),
                                    ),
                                  ],
                                ),
                              );
                            }
                            return Column(
                              children: [
                                _buildMyDeviceCard(),
                                const SizedBox(height: 20),
                                _buildConnectCard(),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(36, 20, 36, 8),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: SimplePalette.primary,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.desktop_windows_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                kSimpleAppName,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: SimplePalette.textPrimary,
                ),
              ),
              Text(
                kSimpleAppTagline,
                style: TextStyle(
                  fontSize: 12,
                  color: SimplePalette.textSecondary,
                ),
              ),
            ],
          ),
          const Spacer(),
          _buildStatusPill(),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: SimplePalette.textPrimary,
              side: const BorderSide(color: SimplePalette.border),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => DesktopTabPage.onAddSetting(),
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: const Text('设置'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPill() {
    return Obx(() {
      final stopped = svcStopped.value;
      final status = stateGlobal.svcStatus.value;
      Color dotColor;
      Color bgColor;
      String text;
      if (stopped) {
        dotColor = SimplePalette.warning;
        bgColor = SimplePalette.warningSoft;
        text = '本机等待已暂停';
      } else if (status == SvcStatus.ready) {
        dotColor = SimplePalette.success;
        bgColor = SimplePalette.successSoft;
        text = '已就绪，可被连接';
      } else if (status == SvcStatus.connecting) {
        dotColor = SimplePalette.warning;
        bgColor = SimplePalette.warningSoft;
        text = '正在准备连接...';
      } else {
        dotColor = SimplePalette.danger;
        bgColor = SimplePalette.dangerSoft;
        text = '网络未就绪';
      }
      return InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: stopped ? () => start_service(true) : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                text,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: dotColor,
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildMyDeviceCard() {
    return Consumer<ServerModel>(
      builder: (context, model, _) {
        final rawId = model.serverId.text.trim();
        final idReady = rawId.isNotEmpty && !rawId.contains('...');
        return SimpleCard(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: SimplePalette.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.computer_rounded,
                      color: SimplePalette.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '我的电脑',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: SimplePalette.textPrimary,
                        ),
                      ),
                      Text(
                        '用手机或其他电脑输入以下信息即可连上本机',
                        style: TextStyle(
                          fontSize: 12,
                          color: SimplePalette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 26),
              const Text(
                '本机设备 ID',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: SimplePalette.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                decoration: BoxDecoration(
                  color: SimplePalette.surfaceSubtle,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SimplePalette.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        idReady ? rawId : '正在获取...',
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.8,
                          color: SimplePalette.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: SimplePalette.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: IconButton(
                        tooltip: '复制设备 ID',
                        color: SimplePalette.primary,
                        onPressed: idReady
                            ? () => copySimpleText(rawId, label: '设备 ID')
                            : null,
                        icon: const Icon(Icons.copy_rounded, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                '固定密码',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: SimplePalette.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Obx(() {
                final hasPerm = _permanentPasswordSet.value;
                return Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    color: hasPerm
                        ? SimplePalette.surfaceSubtle
                        : SimplePalette.primarySoft.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: hasPerm
                          ? SimplePalette.border
                          : SimplePalette.primary.withOpacity(0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        hasPerm
                            ? Icons.verified_user_rounded
                            : Icons.lock_open_rounded,
                        size: 22,
                        color: hasPerm
                            ? SimplePalette.success
                            : SimplePalette.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hasPerm ? '••••••••' : '尚未设置固定密码',
                              style: TextStyle(
                                fontSize: hasPerm ? 20 : 15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: hasPerm ? 2.5 : 0,
                                color: SimplePalette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              hasPerm
                                  ? '已启用固定密码，随时可直接连接'
                                  : '建议设置固定密码，手机连电脑无需每次确认',
                              style: const TextStyle(
                                fontSize: 12,
                                color: SimplePalette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: hasPerm
                              ? Colors.white
                              : SimplePalette.primary,
                          foregroundColor: hasPerm
                              ? SimplePalette.primary
                              : Colors.white,
                          elevation: 0,
                          side: hasPerm
                              ? const BorderSide(color: SimplePalette.primary)
                              : null,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () {
                          showSimplePermanentPasswordDialog(
                            onSaved: () => _permanentPasswordSet.value = true,
                          );
                        },
                        child: Text(hasPerm ? '修改' : '去设置'),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  Widget _buildConnectCard() {
    final recentList = _recentPeers.peers.take(3).toList();
    return SimpleCard(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: SimplePalette.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.cast_connected_rounded,
                  color: SimplePalette.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '远程连接',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: SimplePalette.textPrimary,
                    ),
                  ),
                  Text(
                    '输入另一台设备的 ID 开始远程操控',
                    style: TextStyle(
                      fontSize: 12,
                      color: SimplePalette.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 26),
          const Text(
            '对方设备 ID',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: SimplePalette.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _idEditingController,
            focusNode: _idFocusNode,
            autocorrect: false,
            enableSuggestions: false,
            inputFormatters: [IDTextInputFormatter()],
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
              color: SimplePalette.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: '请输入 9 位设备 ID',
              hintStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w400,
                letterSpacing: 0,
                color: SimplePalette.textMuted,
              ),
              filled: true,
              fillColor: SimplePalette.surfaceSubtle,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: SimplePalette.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: SimplePalette.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide:
                    const BorderSide(color: SimplePalette.primary, width: 1.8),
              ),
              suffixIcon: _idEditingController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded,
                          size: 18, color: SimplePalette.textMuted),
                      onPressed: () {
                        setState(() {
                          _idEditingController.clear();
                          _idController.clear();
                        });
                      },
                    )
                  : null,
            ),
            onChanged: (v) {
              _idController.id = v;
              setState(() {});
            },
            onSubmitted: (_) => _onConnect(),
          ).workaroundFreezeLinuxMint(),
          const SizedBox(height: 18),
          SimplePrimaryButton(
            label: '连接',
            icon: Icons.arrow_forward_rounded,
            height: 54,
            onPressed: () => _onConnect(),
          ),
          if (recentList.isNotEmpty) ...[
            const SizedBox(height: 22),
            const Text(
              '最近连接过',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: SimplePalette.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: recentList.map((peer) {
                final title = peer.alias.isNotEmpty
                    ? peer.alias
                    : (peer.hostname.isNotEmpty
                        ? peer.hostname
                        : formatID(peer.id));
                return ActionChip(
                  backgroundColor: SimplePalette.surfaceSubtle,
                  side: const BorderSide(color: SimplePalette.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  avatar: const Icon(Icons.laptop_mac_rounded,
                      size: 16, color: SimplePalette.primary),
                  label: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      color: SimplePalette.textPrimary,
                    ),
                  ),
                  onPressed: () => _onConnect(peer.id),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

/// Preserved symbol for callers opening the permanent password dialog.
void setPasswordDialog({VoidCallback? notEmptyCallback}) async {
  await showSimplePermanentPasswordDialog(onSaved: notEmptyCallback);
}
