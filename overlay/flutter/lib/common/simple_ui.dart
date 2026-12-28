import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/server_model.dart';

/// Independent product identity (open-source, AGPL-3.0 based on RustDesk).
const String kSimpleAppName = '轻连远程';
const String kSimpleAppEnglishName = 'QingLian Remote';
const String kSimpleAppTagline = '随时随地，轻松控制自己的电脑';
const String kSimpleAgplTitle = '开源声明 (AGPL-3.0)';
const String kSimpleAgplNotice =
    '本软件（$kSimpleAppName）基于开源项目 RustDesk 核心构建，严格遵循 GNU AGPL-3.0 开源协议发布。'
    '保留原项目版权归属：Copyright © Purslane Tech Pte. Ltd.，'
    '核心远程连接能力直接复用官方开源内核。';

/// Light-card + vibrant-blue visual palette.
class SimplePalette {
  SimplePalette._();

  static const Color bg = Color(0xFFF3F6FB);
  static const Color surface = Colors.white;
  static const Color surfaceSubtle = Color(0xFFF7F9FC);
  static const Color border = Color(0xFFE4ECF7);
  static const Color primary = Color(0xFF1677FF);
  static const Color primaryDark = Color(0xFF0958D9);
  static const Color primarySoft = Color(0xFFEAF3FF);
  static const Color textPrimary = Color(0xFF182235);
  static const Color textSecondary = Color(0xFF66738A);
  static const Color textMuted = Color(0xFF96A3B8);
  static const Color success = Color(0xFF16A34A);
  static const Color successSoft = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSoft = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFEF4444);
  static const Color dangerSoft = Color(0xFFFEE2E2);
}

/// Plain-language connection path description (no technical jargon).
String simpleConnectionPathText(bool direct) {
  return direct ? '直接连上了' : '绕了一下，稍慢';
}

/// Apply automatic defaults so quality/codec/scaling require zero manual tuning.
Future<void> ensureSimpleAutoDefaults() async {
  try {
    final curQuality = bind.mainGetUserDefaultOption(key: kOptionImageQuality);
    if (curQuality != kRemoteImageQualityBest &&
        curQuality != kRemoteImageQualityBalanced) {
      await bind.mainSetUserDefaultOption(
          key: kOptionImageQuality, value: kRemoteImageQualityBalanced);
    }
    if (bind.mainGetUserDefaultOption(key: kOptionViewStyle) !=
        kRemoteViewStyleAdaptive) {
      await bind.mainSetUserDefaultOption(
          key: kOptionViewStyle, value: kRemoteViewStyleAdaptive);
    }
    if (bind.mainGetUserDefaultOption(key: kOptionCodecPreference) != 'auto') {
      await bind.mainSetUserDefaultOption(
          key: kOptionCodecPreference, value: 'auto');
    }
  } catch (_) {}
}

/// Read simplified clarity setting: true => 高清 (best), false => 自动 (balanced).
bool isSimpleHighClarity() {
  final cur = bind.mainGetUserDefaultOption(key: kOptionImageQuality);
  return cur == kRemoteImageQualityBest;
}

/// Save simplified clarity setting while keeping codec & scaling automatic.
Future<void> setSimpleClarity({required bool high}) async {
  await bind.mainSetUserDefaultOption(
    key: kOptionImageQuality,
    value: high ? kRemoteImageQualityBest : kRemoteImageQualityBalanced,
  );
  await bind.mainSetUserDefaultOption(
    key: kOptionCodecPreference,
    value: 'auto',
  );
  await bind.mainSetUserDefaultOption(
    key: kOptionViewStyle,
    value: kRemoteViewStyleAdaptive,
  );
}

/// Clean rounded white card with subtle shadow.
class SimpleCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Color? borderColor;

  const SimpleCard({
    Key? key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.radius = 20,
    this.color,
    this.borderColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? SimplePalette.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? SimplePalette.border,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.045),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Large rounded blue primary button.
class SimplePrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;
  final Color? backgroundColor;

  const SimplePrimaryButton({
    Key? key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.height = 52,
    this.backgroundColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final style = ElevatedButton.styleFrom(
      backgroundColor: backgroundColor ?? SimplePalette.primary,
      foregroundColor: Colors.white,
      disabledBackgroundColor: SimplePalette.border,
      disabledForegroundColor: SimplePalette.textMuted,
      elevation: 0,
      minimumSize: Size(double.infinity, height),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      textStyle: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    );
    if (icon != null) {
      return SizedBox(
        height: height,
        width: double.infinity,
        child: ElevatedButton.icon(
          style: style,
          onPressed: onPressed,
          icon: Icon(icon, size: 20),
          label: Text(label),
        ),
      );
    }
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ElevatedButton(
        style: style,
        onPressed: onPressed,
        child: Text(label),
      ),
    );
  }
}

/// Plain-language permanent password setup dialog.
/// Automatically configures permanent-password access so user devices connect smoothly.
Future<void> showSimplePermanentPasswordDialog({
  VoidCallback? onSaved,
}) async {
  final p0 = TextEditingController();
  final p1 = TextEditingController();
  String errMsg = '';
  bool obscure0 = true;
  bool obscure1 = true;

  final localPasswordSet =
      (await bind.mainGetCommon(key: 'local-permanent-password-set')) == 'true';
  final maxLength = bind.mainMaxEncryptLen();

  gFFI.dialogManager.show((setState, close, context) {
    Future<void> submit() async {
      final pass = p0.text.trim();
      final confirm = p1.text.trim();
      if (pass.length < 6) {
        setState(() => errMsg = '密码至少需要 6 位字符');
        return;
      }
      if (pass != confirm) {
        setState(() => errMsg = '两次输入的密码不一致');
        return;
      }
      final ok = await bind.mainSetPermanentPasswordWithResult(password: pass);
      if (!ok) {
        setState(() => errMsg = '保存失败，请重试');
        return;
      }
      // Enable permanent password + password approval so unattended connection works out of the box.
      await gFFI.serverModel.setVerificationMethod(kUsePermanentPassword);
      await gFFI.serverModel.setApproveMode('password');
      await gFFI.serverModel.updatePasswordModel();
      showToast('固定密码已保存');
      onSaved?.call();
      close();
    }

    return CustomAlertDialog(
      content: AlertDialog(
      backgroundColor: SimplePalette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: SimplePalette.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.lock_outline_rounded,
                color: SimplePalette.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Text(
            localPasswordSet ? '修改固定密码' : '设置固定密码',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: SimplePalette.textPrimary,
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 420 : 320),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '设置后，在手机或其他电脑输入本机设备 ID 与此密码即可直接连接。',
                style: TextStyle(
                  fontSize: 13,
                  color: SimplePalette.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: p0,
                obscureText: obscure0,
                autofocus: true,
                maxLength: maxLength,
                decoration: InputDecoration(
                  labelText: '输入新密码（至少 6 位）',
                  counterText: '',
                  filled: true,
                  fillColor: SimplePalette.surfaceSubtle,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: SimplePalette.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: SimplePalette.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: SimplePalette.primary, width: 1.5),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure0
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                      color: SimplePalette.textSecondary,
                    ),
                    onPressed: () => setState(() => obscure0 = !obscure0),
                  ),
                ),
                onChanged: (_) {
                  if (errMsg.isNotEmpty) setState(() => errMsg = '');
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: p1,
                obscureText: obscure1,
                maxLength: maxLength,
                decoration: InputDecoration(
                  labelText: '再次输入密码确认',
                  counterText: '',
                  filled: true,
                  fillColor: SimplePalette.surfaceSubtle,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: SimplePalette.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: SimplePalette.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: SimplePalette.primary, width: 1.5),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure1
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                      color: SimplePalette.textSecondary,
                    ),
                    onPressed: () => setState(() => obscure1 = !obscure1),
                  ),
                ),
                onChanged: (_) {
                  if (errMsg.isNotEmpty) setState(() => errMsg = '');
                },
                onSubmitted: (_) => submit(),
              ),
              if (errMsg.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    errMsg,
                    style: const TextStyle(
                      fontSize: 13,
                      color: SimplePalette.danger,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      actions: [
        TextButton(
          onPressed: close,
          child: const Text(
            '取消',
            style: TextStyle(color: SimplePalette.textSecondary),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: SimplePalette.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: submit,
          child: const Text('保存密码'),
        ),
      ],
      ),
    );
  }, clickMaskDismiss: true, backDismiss: true);
}

/// Reusable clarity selector widget shared by desktop and mobile settings.
class SimpleClaritySection extends StatelessWidget {
  final bool isHigh;
  final ValueChanged<bool> onChanged;

  const SimpleClaritySection({
    Key? key,
    required this.isHigh,
    required this.onChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SimpleCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '清晰度',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: SimplePalette.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '画面流畅度与清晰度会自动优化，无需复杂调整',
            style: TextStyle(
              fontSize: 13,
              color: SimplePalette.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _ClarityOptionTile(
                  title: '自动',
                  subtitle: '推荐，兼顾清晰与流畅',
                  selected: !isHigh,
                  onTap: () => onChanged(false),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ClarityOptionTile(
                  title: '高清',
                  subtitle: '文字细节更锐利',
                  selected: isHigh,
                  onTap: () => onChanged(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ClarityOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _ClarityOptionTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color:
              selected ? SimplePalette.primarySoft : SimplePalette.surfaceSubtle,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? SimplePalette.primary : SimplePalette.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color:
                  selected ? SimplePalette.primary : SimplePalette.textMuted,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? SimplePalette.primary
                          : SimplePalette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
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
      ),
    );
  }
}

/// Reusable AGPL-3.0 open-source attribution card.
class SimpleAboutCard extends StatelessWidget {
  final String appVersion;

  const SimpleAboutCard({Key? key, required this.appVersion}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SimpleCard(
      padding: const EdgeInsets.all(20),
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
                  Icons.desktop_windows_rounded,
                  color: SimplePalette.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    kSimpleAppName,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: SimplePalette.textPrimary,
                    ),
                  ),
                  Text(
                    '版本 ${appVersion.isEmpty ? "1.5.5" : appVersion}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: SimplePalette.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: SimplePalette.surfaceSubtle,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SimplePalette.border),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kSimpleAgplTitle,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: SimplePalette.textPrimary,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  kSimpleAgplNotice,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.55,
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
}

/// Copy helper with plain Chinese toast.
void copySimpleText(String text, {String label = '内容'}) {
  final cleaned = text.trim();
  if (cleaned.isEmpty) return;
  Clipboard.setData(ClipboardData(text: cleaned));
  showToast('已复制$label');
}
