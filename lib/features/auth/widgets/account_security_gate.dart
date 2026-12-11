import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:petnest_saas/core/services/account_security_service.dart';

class AccountSecurityGate extends StatefulWidget {
  const AccountSecurityGate({
    super.key,
    required this.child,
    this.onSecurityFrame,
  });
  final Widget child;
  final VoidCallback? onSecurityFrame;
  @override
  State<AccountSecurityGate> createState() => _AccountSecurityGateState();
}

class _AccountSecurityGateState extends State<AccountSecurityGate> {
  final security = AccountSecurityService.instance;
  bool confirming = false;
  bool notifiedFrame = false;
  bool busy = false;
  String? error;
  @override
  void initState() {
    super.initState();
    security.start();
  }

  Future<void> act(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        setState(() {
          error = AccountSecurityService.friendlyError(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: security,
    builder: (context, _) {
      final user = FirebaseAuth.instance.currentUser;
      final status = security.status;
      final bypass = user == null || user.isAnonymous || !user.emailVerified;
      if (!security.panelOpen &&
          (status == 'active' ||
              bypass && !['locked', 'displaced'].contains(status))) {
        return widget.child;
      }
      if (!notifiedFrame) {
        notifiedFrame = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onSecurityFrame?.call();
        });
      }
      if (status == 'locked') {
        return const AccountRecoveryPage(locked: true);
      }
      final displaced = status == 'displaced';
      final conflict = status == 'conflict';
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.shield_outlined, size: 52),
                    const SizedBox(height: 16),
                    Text(
                      confirming
                          ? '立即鎖定帳號？'
                          : displaced
                          ? '此帳號已在其他裝置登入'
                          : conflict
                          ? '此類裝置已有登入紀錄'
                          : '帳號安全',
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      confirming
                          ? '鎖定後，所有手機、電腦及網頁都無法使用此帳號。需透過原本已驗證的註冊信箱收取驗證碼，並設定新密碼後才能解鎖。'
                          : displaced
                          ? '目前裝置已停止存取帳號資料。若不是你本人操作，可在被取代後 15 分鐘內緊急鎖定帳號。'
                          : conflict
                          ? '你可以在此登入，登出同類型的其他裝置。手機與電腦仍可各保留一個登入。'
                          : '發現不明登入或懷疑密碼外流時，可立即鎖住帳號，停止所有裝置操作。',
                    ),
                    if (error ?? security.error case final String message) ...[
                      const SizedBox(height: 12),
                      Text(message, style: const TextStyle(color: Colors.red)),
                    ],
                    const SizedBox(height: 20),
                    if (status == 'checking')
                      const CircularProgressIndicator()
                    else if (confirming) ...[
                      FilledButton(
                        onPressed: busy ? null : () => act(security.lock),
                        child: const Text('立即鎖定帳號'),
                      ),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => setState(() {
                                confirming = false;
                              }),
                        child: const Text('取消'),
                      ),
                    ] else ...[
                      if (conflict)
                        FilledButton(
                          onPressed: busy
                              ? null
                              : () =>
                                    act(() => security.prepare(replace: true)),
                          child: const Text('在此登入，登出同類型其他裝置'),
                        ),
                      if (!conflict)
                        OutlinedButton.icon(
                          onPressed: busy
                              ? null
                              : () => setState(() {
                                  confirming = true;
                                }),
                          icon: const Icon(Icons.lock_outline),
                          label: const Text('疑似帳號外流，緊急鎖定'),
                        ),
                      if (conflict) const Text('請從原本已登入的裝置操作緊急鎖定；新裝置尚未取得鎖定授權。'),
                      if (status == 'error')
                        TextButton(
                          onPressed: busy ? null : () => act(security.prepare),
                          child: const Text('重新檢查'),
                        ),
                      if (security.panelOpen && status == 'active')
                        TextButton(
                          onPressed: busy ? null : security.closePanel,
                          child: const Text('返回'),
                        ),
                      TextButton(
                        onPressed: busy ? null : () => act(security.leave),
                        child: const Text('返回登入'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class AccountRecoveryPage extends StatefulWidget {
  const AccountRecoveryPage({super.key, this.locked = false});
  final bool locked;
  @override
  State<AccountRecoveryPage> createState() => _AccountRecoveryPageState();
}

class _AccountRecoveryPageState extends State<AccountRecoveryPage> {
  final email = TextEditingController();
  final code = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();
  String? challenge;
  String? message;
  bool busy = false;
  DateTime? sentAt;
  @override
  void dispose() {
    email.dispose();
    code.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  Future<void> submit(bool verify) async {
    final mailbox = email.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(mailbox)) {
      setState(() {
        message = '請輸入有效的註冊信箱。';
      });
      return;
    }
    if (verify &&
        (!RegExp(r'^\d{6}$').hasMatch(code.text.trim()) ||
            password.text.length < 12 ||
            password.text.length > 128 ||
            password.text != confirmPassword.text)) {
      setState(() {
        message = '請輸入六位數驗證碼，以及兩次相同、12 至 128 個字元的新密碼。';
      });
      return;
    }
    if (!verify &&
        sentAt != null &&
        DateTime.now().difference(sentAt!).inSeconds < 60) {
      setState(() {
        message = '請等待 60 秒後再重新寄送。';
      });
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final result = await AccountSecurityService.instance.call(
        'recoverAccount',
        {
          'action': verify ? 'verify' : 'send',
          'email': mailbox,
          if (verify) ...{
            'challengeId': challenge,
            'code': code.text.trim(),
            'newPassword': password.text,
          },
        },
      );
      if (!mounted) return;
      if (verify) {
        password.clear();
        confirmPassword.clear();
        code.clear();
        await AccountSecurityService.instance.leave();
        if (!mounted) return;
        if (!widget.locked) Navigator.of(context).pop();
      } else {
        setState(() {
          challenge = result['challengeId'] as String;
          sentAt = DateTime.now();
          message = '若此信箱有可復原的鎖定帳號，將收到驗證信。驗證碼 5 分鐘內有效，請勿提供給他人。';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          message = AccountSecurityService.friendlyError(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 52),
                const SizedBox(height: 16),
                Text(
                  widget.locked ? '帳號已鎖定' : '帳號解鎖與復原',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                const Text(
                  '使用原本已驗證的註冊信箱收取驗證碼，設定新密碼後解鎖。解鎖後所有裝置都需重新登入。若信箱無法使用，請聯絡客服。Google／Apple 帳號也請至原服務檢查安全設定。',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: email,
                  enabled: !busy,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: '註冊信箱'),
                  onChanged: (_) {
                    if (challenge != null) {
                      setState(() {
                        challenge = null;
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: busy ? null : () => submit(false),
                  child: const Text('寄送解鎖驗證碼'),
                ),
                if (challenge != null) ...[
                  TextField(
                    controller: code,
                    enabled: !busy,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(labelText: '六位數驗證碼'),
                  ),
                  TextField(
                    controller: password,
                    enabled: !busy,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: '新密碼（12 至 128 個字元）',
                    ),
                  ),
                  TextField(
                    controller: confirmPassword,
                    enabled: !busy,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: '再次輸入新密碼'),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: busy ? null : () => submit(true),
                    child: const Text('驗證信箱並設定新密碼解鎖'),
                  ),
                ],
                if (message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(message!),
                  ),
                if (busy)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () async {
                          await AccountSecurityService.instance.leave();
                          if (!context.mounted || widget.locked) return;
                          Navigator.of(context).pop();
                        },
                  child: const Text('返回登入'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
