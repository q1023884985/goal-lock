import 'package:flutter/material.dart';
import 'package:flutter_hbb/common/formatter/id_formatter.dart';
import 'package:flutter_hbb/common/simple_ui.dart';
import 'package:flutter_hbb/models/peer_model.dart';
import 'package:get/get.dart';

import '../../common.dart';
import '../../models/platform_model.dart';
import 'home_page.dart';

/// Clean mobile page for connecting to the user's computer by ID.
class ConnectionPage extends StatefulWidget implements PageShape {
  ConnectionPage({Key? key, required this.appBarActions}) : super(key: key);

  @override
  final icon = const Icon(Icons.computer_rounded);

  @override
  final title = '连接我的电脑';

  @override
  final List<Widget> appBarActions;

  @override
  State<ConnectionPage> createState() => _ConnectionPageState();
}

class _ConnectionPageState extends State<ConnectionPage> {
  final _idController = IDTextEditingController();
  final _editingController = TextEditingController();
  final _focusNode = FocusNode();
  late final Peers _recentPeers;

  @override
  void initState() {
    super.initState();
    _recentPeers = Peers(
      name: 'simple_mobile_recent_peers',
      getInitPeers: null,
      loadEvent: 'load_recent_peers',
    );
    _recentPeers.addListener(_onPeersUpdated);

    Get.put<IDTextEditingController>(_idController);
    Get.put<TextEditingController>(_editingController);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final lastRemoteId = await bind.mainGetLastRemoteId();
      if (mounted && lastRemoteId.isNotEmpty && _idController.id.isEmpty) {
        setState(() {
          _idController.id = lastRemoteId;
          _editingController.text = _idController.text;
        });
      }
      bind.mainLoadRecentPeers();
    });
  }

  void _onPeersUpdated() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _recentPeers.removeListener(_onPeersUpdated);
    _recentPeers.dispose();
    _idController.dispose();
    _editingController.dispose();
    _focusNode.dispose();
    if (Get.isRegistered<IDTextEditingController>()) {
      Get.delete<IDTextEditingController>();
    }
    if (Get.isRegistered<TextEditingController>()) {
      Get.delete<TextEditingController>();
    }
    super.dispose();
  }

  void _onConnect([String? targetId]) {
    final id = (targetId ?? _idController.id).replaceAll(' ', '').trim();
    if (id.isEmpty) {
      showToast('请输入电脑的设备 ID');
      return;
    }
    FocusScope.of(context).unfocus();
    connect(context, id);
  }

  @override
  Widget build(BuildContext context) {
    final recentPeers = _recentPeers.peers;
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              SimpleCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '电脑设备 ID',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: SimplePalette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '打开电脑端查看本机设备 ID，输入后即可连接',
                      style: TextStyle(
                        fontSize: 13,
                        color: SimplePalette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _editingController,
                      focusNode: _focusNode,
                      autocorrect: false,
                      enableSuggestions: false,
                      keyboardType: TextInputType.visiblePassword,
                      inputFormatters: [IDTextInputFormatter()],
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                        color: SimplePalette.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: '输入 9 位设备 ID',
                        hintStyle: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0,
                          color: SimplePalette.textMuted,
                        ),
                        filled: true,
                        fillColor: SimplePalette.surfaceSubtle,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 18),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide:
                              const BorderSide(color: SimplePalette.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide:
                              const BorderSide(color: SimplePalette.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                              color: SimplePalette.primary, width: 1.8),
                        ),
                        suffixIcon: _editingController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded,
                                    color: SimplePalette.textMuted),
                                onPressed: () {
                                  setState(() {
                                    _editingController.clear();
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
                    ),
                    const SizedBox(height: 20),
                    SimplePrimaryButton(
                      label: '立即连接',
                      icon: Icons.play_arrow_rounded,
                      height: 54,
                      onPressed: () => _onConnect(),
                    ),
                  ],
                ),
              ),
              if (recentPeers.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 10),
                  child: Text(
                    '最近连过的电脑',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: SimplePalette.textSecondary,
                    ),
                  ),
                ),
                ...recentPeers.take(6).map((peer) => _RecentPeerTile(
                      peer: peer,
                      onTap: () => _onConnect(peer.id),
                    )),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentPeerTile extends StatelessWidget {
  final Peer peer;
  final VoidCallback onTap;

  const _RecentPeerTile({
    required this.peer,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = peer.alias.isNotEmpty
        ? peer.alias
        : (peer.hostname.isNotEmpty ? peer.hostname : '我的电脑');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: SimplePalette.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SimplePalette.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: SimplePalette.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.desktop_windows_rounded,
                    color: SimplePalette.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: SimplePalette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatID(peer.id),
                        style: const TextStyle(
                          fontSize: 13,
                          color: SimplePalette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: SimplePalette.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    '连接',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: SimplePalette.primary,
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
}
