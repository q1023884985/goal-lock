import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common/simple_ui.dart';
import 'package:flutter_hbb/mobile/pages/server_page.dart';
import 'package:flutter_hbb/mobile/pages/settings_page.dart';
import 'package:flutter_hbb/web/settings_page.dart';

import '../../common.dart';
import '../../models/state_model.dart';
import 'connection_page.dart';

abstract class PageShape extends Widget {
  final String title = '';
  final Widget icon = const Icon(null);
  final List<Widget> appBarActions = const [];
}

class HomePage extends StatefulWidget {
  static final homeKey = GlobalKey<HomePageState>();

  HomePage() : super(key: homeKey);

  @override
  HomePageState createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  StreamSubscription? _uniLinksSubscription;

  int get selectedIndex => 0;

  bool get isChatPageCurrentTab => false;

  void refreshPages() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    if (!isWeb) {
      _uniLinksSubscription = listenUniLinks();
    }
  }

  @override
  void dispose() {
    _uniLinksSubscription?.cancel();
    super.dispose();
  }

  void _openSubPage(String title, Widget child) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _MobileSubPageScaffold(title: title, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SimplePalette.bg,
      appBar: AppBar(
        backgroundColor: SimplePalette.bg,
        elevation: 0,
        centerTitle: false,
        titleSpacing: 24,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: SimplePalette.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.desktop_windows_rounded,
                color: Colors.white,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              kSimpleAppName,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: SimplePalette.textPrimary,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16, top: 6, bottom: 6),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: SimplePalette.border),
              ),
              child: IconButton(
                tooltip: '设置',
                color: SimplePalette.textPrimary,
                icon: const Icon(Icons.tune_rounded, size: 20),
                onPressed: () => _openSubPage('设置', SettingsPage()),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    kSimpleAppTagline,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: SimplePalette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 32),
                  _BigActionCard(
                    title: '连接我的电脑',
                    subtitle: '输入电脑设备 ID，横屏铺满畅快操控',
                    icon: Icons.computer_rounded,
                    isPrimary: true,
                    onTap: () => _openSubPage(
                      '连接我的电脑',
                      ConnectionPage(appBarActions: const []),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _BigActionCard(
                    title: '被连接',
                    subtitle: '查看本机设备 ID 与固定密码，允许远程访问',
                    icon: Icons.phonelink_rounded,
                    isPrimary: false,
                    onTap: () => _openSubPage('被连接', ServerPage()),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BigActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onTap;

  const _BigActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isPrimary ? SimplePalette.primary : SimplePalette.surface;
    final fgColor = isPrimary ? Colors.white : SimplePalette.textPrimary;
    final subColor = isPrimary
        ? Colors.white.withOpacity(0.86)
        : SimplePalette.textSecondary;
    final iconBg = isPrimary
        ? Colors.white.withOpacity(0.2)
        : SimplePalette.primarySoft;
    final iconColor = isPrimary ? Colors.white : SimplePalette.primary;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(24),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: isPrimary
                ? null
                : Border.all(color: SimplePalette.border, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: (isPrimary
                        ? SimplePalette.primary
                        : const Color(0xFF0F172A))
                    .withOpacity(isPrimary ? 0.22 : 0.05),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: iconColor, size: 30),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: fgColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: subColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 18,
                color: isPrimary
                    ? Colors.white.withOpacity(0.9)
                    : SimplePalette.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileSubPageScaffold extends StatelessWidget {
  final String title;
  final Widget child;

  const _MobileSubPageScaffold({
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SimplePalette.bg,
      appBar: AppBar(
        backgroundColor: SimplePalette.bg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 20, color: SimplePalette.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: SimplePalette.textPrimary,
          ),
        ),
      ),
      body: child,
    );
  }
}

class WebHomePage extends StatelessWidget {
  final connectionPage =
      ConnectionPage(appBarActions: const <Widget>[WebSettingsPage()]);

  WebHomePage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    stateGlobal.isInMainPage = true;
    handleUnilink(context);
    return Scaffold(
      backgroundColor: SimplePalette.bg,
      appBar: AppBar(
        centerTitle: true,
        title: const Text(kSimpleAppName),
        actions: connectionPage.appBarActions,
      ),
      body: connectionPage,
    );
  }

  void handleUnilink(BuildContext context) {
    if (webInitialLink.isEmpty) {
      return;
    }
    final link = webInitialLink;
    webInitialLink = '';
    final splitter = ['/#/', '/#', '#/', '#'];
    var fakelink = '';
    for (var s in splitter) {
      if (link.contains(s)) {
        var list = link.split(s);
        if (list.length < 2 || list[1].isEmpty) {
          return;
        }
        list.removeAt(0);
        fakelink = 'rustdesk://${list.join(s)}';
        break;
      }
    }
    if (fakelink.isEmpty) {
      return;
    }
    final uri = Uri.tryParse(fakelink);
    if (uri == null) {
      return;
    }
    final args = urlLinkToCmdArgs(uri);
    if (args == null || args.isEmpty) {
      return;
    }
    bool isFileTransfer = false;
    bool isViewCamera = false;
    bool isTerminal = false;
    String? id;
    String? password;
    var loginMethod = '';
    for (int i = 0; i < args.length; i++) {
      switch (args[i]) {
        case '--connect':
        case '--play':
          id = args[i + 1];
          i++;
          break;
        case '--file-transfer':
          isFileTransfer = true;
          id = args[i + 1];
          i++;
          break;
        case '--view-camera':
          isViewCamera = true;
          id = args[i + 1];
          i++;
          break;
        case '--terminal':
          isTerminal = true;
          id = args[i + 1];
          i++;
          break;
        case '--terminal-admin':
          setEnvTerminalAdmin();
          isTerminal = true;
          id = args[i + 1];
          i++;
          break;
        case '--password':
          password = args[i + 1];
          i++;
          break;
        case '--request-approval':
          loginMethod = 'request-approval';
          break;
        default:
          break;
      }
    }
    if (id != null) {
      connect(
        context,
        id,
        isFileTransfer: isFileTransfer,
        isViewCamera: isViewCamera,
        isTerminal: isTerminal,
        loginMethod: loginMethod,
        password: password,
      );
    }
  }
}
