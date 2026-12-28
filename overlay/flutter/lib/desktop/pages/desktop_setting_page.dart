import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/simple_ui.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/desktop/pages/desktop_tab_page.dart';
import 'package:flutter_hbb/desktop/widgets/tabbar_widget.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:get/get.dart';

enum SettingsTabKey {
  general,
  safety,
  network,
  display,
  account,
  printer,
  about,
}

/// Minimal secondary settings page:
/// ONLY exposes「清晰度（自动/高清）」,「开机自启」, and AGPL-3.0 attribution.
/// Zero login, zero server settings, zero technical jargon.
class DesktopSettingPage extends StatefulWidget {
  final SettingsTabKey initialTabkey;

  static final List<SettingsTabKey> tabKeys = [
    SettingsTabKey.general,
  ];

  const DesktopSettingPage({Key? key, required this.initialTabkey})
      : super(key: key);

  @override
  State<DesktopSettingPage> createState() => _DesktopSettingPageState();

  static void switch2page(SettingsTabKey page) {
    DesktopTabPage.onAddSetting(initialPage: SettingsTabKey.general);
  }
}

class _DesktopSettingPageState extends State<DesktopSettingPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  bool _isHighClarity = false;
  bool _autoStartEnabled = true;
  bool _autoStartBusy = false;
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    _isHighClarity = isSimpleHighClarity();
    _loadState();
  }

  Future<void> _loadState() async {
    final stopped = await mainGetBoolOption(kOptionStopService);
    final v = await bind.mainGetVersion();
    if (!mounted) return;
    setState(() {
      _autoStartEnabled = !stopped && (!isWindows || bind.mainIsInstalled());
      _appVersion = v;
    });
  }

  Future<void> _onClarityChanged(bool high) async {
    await setSimpleClarity(high: high);
    if (!mounted) return;
    setState(() {
      _isHighClarity = high;
    });
    showToast(high ? '已切换为高清画质' : '已切换为自动画质');
  }

  Future<void> _onAutoStartToggle(bool enable) async {
    if (_autoStartBusy) return;
    setState(() => _autoStartBusy = true);
    try {
      if (isWindows && !bind.mainIsInstalled()) {
        if (enable) {
          bind.mainGotoInstall();
        }
        return;
      }
      await start_service(enable);
      if (mounted) {
        setState(() => _autoStartEnabled = enable);
      }
      showToast(enable ? '已开启开机自启' : '已关闭开机自启');
    } finally {
      if (mounted) {
        setState(() => _autoStartBusy = false);
      }
    }
  }

  void _closeSettingsTab() {
    if (isWeb && Navigator.canPop(context)) {
      Navigator.pop(context);
      return;
    }
    try {
      final tabController = Get.find<DesktopTabController>();
      final idx = tabController.state.value.tabs
          .indexWhere((t) => t.key == kTabLabelSettingPage);
      if (idx >= 0) {
        tabController.remove(idx);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final needInstallForAutoStart = isWindows && !bind.mainIsInstalled();
    return Scaffold(
      backgroundColor: SimplePalette.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: SimplePalette.border),
                        ),
                        child: IconButton(
                          tooltip: '返回首页',
                          color: SimplePalette.textPrimary,
                          onPressed: _closeSettingsTab,
                          icon: const Icon(Icons.arrow_back_rounded, size: 20),
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Text(
                        '设置',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: SimplePalette.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SimpleClaritySection(
                    isHigh: _isHighClarity,
                    onChanged: _onClarityChanged,
                  ),
                  const SizedBox(height: 18),
                  SimpleCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 18),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: SimplePalette.primarySoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.power_settings_new_rounded,
                            color: SimplePalette.primary,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '开机自启',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: SimplePalette.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                needInstallForAutoStart
                                    ? '安装到电脑后，即可开机自动在后台等待连接'
                                    : '开机后自动在后台运行，出门在外也能随时连上电脑',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: SimplePalette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        if (needInstallForAutoStart)
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: SimplePalette.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () => bind.mainGotoInstall(),
                            child: const Text('安装并开启'),
                          )
                        else
                          Switch(
                            value: _autoStartEnabled,
                            activeColor: SimplePalette.primary,
                            onChanged: _autoStartBusy
                                ? null
                                : (v) => _onAutoStartToggle(v),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SimpleAboutCard(appVersion: _appVersion),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Retained stub for symbol compatibility.
void changeSocks5Proxy() async {}
