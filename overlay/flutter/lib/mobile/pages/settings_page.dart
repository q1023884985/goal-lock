import 'package:flutter/material.dart';
import 'package:flutter_hbb/common/simple_ui.dart';

import '../../common.dart';
import '../../consts.dart';
import '../../models/platform_model.dart';
import 'home_page.dart';

/// Preserved enum & converter imported by ServerModel.
enum KeepScreenOn {
  never,
  duringControlled,
  serviceOn,
}

KeepScreenOn optionToKeepScreenOn(String value) {
  switch (value) {
    case 'never':
      return KeepScreenOn.never;
    case 'service-on':
      return KeepScreenOn.serviceOn;
    default:
      return KeepScreenOn.duringControlled;
  }
}

/// Minimal mobile secondary settings page:
/// ONLY「清晰度（自动/高清）」,「开机自启」(Android), and AGPL-3.0 attribution.
class SettingsPage extends StatefulWidget implements PageShape {
  @override
  final title = '设置';

  @override
  final icon = const Icon(Icons.tune_rounded);

  @override
  final appBarActions = const [];

  @override
  State<SettingsPage> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsPage> with WidgetsBindingObserver {
  bool _isHighClarity = false;
  bool _enableStartOnBoot = false;
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _isHighClarity = isSimpleHighClarity();
    _loadState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStartOnBoot();
    }
  }

  Future<void> _loadState() async {
    final v = await bind.mainGetVersion();
    if (mounted) {
      setState(() => _appVersion = v);
    }
    await _refreshStartOnBoot();
  }

  Future<void> _refreshStartOnBoot() async {
    if (!isAndroid) return;
    try {
      var enabled =
          await gFFI.invokeMethod(AndroidChannel.kGetStartOnBootOpt) == true;
      if (enabled && !await _canStartOnBoot()) {
        enabled = false;
        gFFI.invokeMethod(AndroidChannel.kSetStartOnBootOpt, false);
      }
      if (mounted && enabled != _enableStartOnBoot) {
        setState(() => _enableStartOnBoot = enabled);
      }
    } catch (_) {}
  }

  Future<bool> _canStartOnBoot() async {
    if (!isAndroid) return false;
    final ignoreBattery = await AndroidPermissionManager.check(
        kRequestIgnoreBatteryOptimizations);
    final floatingWindow =
        await AndroidPermissionManager.check(kSystemAlertWindow);
    return ignoreBattery && floatingWindow;
  }

  Future<void> _onToggleStartOnBoot(bool enable) async {
    if (!isAndroid) return;
    if (enable) {
      if (!await AndroidPermissionManager.check(
          kRequestIgnoreBatteryOptimizations)) {
        await AndroidPermissionManager.request(
            kRequestIgnoreBatteryOptimizations);
      }
      if (!await AndroidPermissionManager.check(kSystemAlertWindow)) {
        await AndroidPermissionManager.request(kSystemAlertWindow);
      }
      if (!await _canStartOnBoot()) {
        showToast('请先允许后台运行与悬浮窗权限，再开启开机自启');
        return;
      }
    }
    setState(() => _enableStartOnBoot = enable);
    gFFI.invokeMethod(AndroidChannel.kSetStartOnBootOpt, enable);
    showToast(enable ? '已开启开机自启' : '已关闭开机自启');
  }

  Future<void> _onClarityChanged(bool high) async {
    await setSimpleClarity(high: high);
    if (!mounted) return;
    setState(() => _isHighClarity = high);
    showToast(high ? '已切换为高清画质' : '已切换为自动画质');
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              SimpleClaritySection(
                isHigh: _isHighClarity,
                onChanged: _onClarityChanged,
              ),
              if (isAndroid) ...[
                const SizedBox(height: 16),
                SimpleCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '开机自启',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: SimplePalette.textPrimary,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              '手机重启后自动在后台待命，方便随时被连接',
                              style: TextStyle(
                                fontSize: 12,
                                color: SimplePalette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _enableStartOnBoot,
                        activeColor: SimplePalette.primary,
                        onChanged: _onToggleStartOnBoot,
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SimpleAboutCard(appVersion: _appVersion),
            ],
          ),
        ),
      ),
    );
  }
}
