import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'totp_verification_dialog.dart';
import '../services/owner_mfa_errors.dart';

class OwnerMfaProof {
  const OwnerMfaProof({this.idToken, this.enrolled = false});
  final String? idToken;
  final bool enrolled;
}

class OwnerMfaDialog extends StatefulWidget {
  const OwnerMfaDialog({
    super.key,
    required this.auth,
    required this.owner,
    this.setupOnly = false,
    this.requestOnly = false,
  });
  final FirebaseAuth auth;
  final User owner;
  final bool setupOnly;
  final bool requestOnly;
  @override
  State<OwnerMfaDialog> createState() => _OwnerMfaState();
}

class _OwnerMfaState extends State<OwnerMfaDialog> {
  final _password = TextEditingController(), _code = TextEditingController();
  bool _busy = false;
  String? _error;
  TotpSecret? _secret;
  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _start(String method) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    var stage = 'first-factor';
    try {
      UserCredential credential;
      try {
        if (method == 'password') {
          credential = await widget.auth.signInWithEmailAndPassword(
            email: widget.owner.email!,
            password: _password.text,
          );
        } else if (method == 'google.com') {
          if (kIsWeb) {
            credential = await widget.auth.signInWithPopup(
              GoogleAuthProvider(),
            );
          } else {
            final google = await GoogleSignIn().signIn();
            if (google == null) {
              throw FirebaseAuthException(code: 'user-cancelled');
            }
            final tokens = await google.authentication;
            credential = await widget.auth.signInWithCredential(
              GoogleAuthProvider.credential(
                idToken: tokens.idToken,
                accessToken: tokens.accessToken,
              ),
            );
          }
        } else {
          credential = kIsWeb
              ? await widget.auth.signInWithPopup(AppleAuthProvider())
              : await widget.auth.signInWithProvider(AppleAuthProvider());
        }
      } on FirebaseAuthMultiFactorException catch (error) {
        if (!mounted) return;
        credential = await resolveTotpLogin(context, error);
      }
      if (credential.user?.uid != widget.owner.uid) {
        throw FirebaseAuthException(code: 'user-mismatch');
      }
      final user = credential.user!;
      final token = await user.getIdTokenResult(true);
      if ((token.claims?['firebase'] as Map?)?['sign_in_second_factor'] ==
          'totp') {
        if (mounted) {
          Navigator.pop(context, OwnerMfaProof(idToken: token.token));
        }
        return;
      }
      if (!user.emailVerified) {
        throw FirebaseAuthException(code: 'email-not-verified');
      }
      stage = 'totp-setup';
      final factors = await user.multiFactor.getEnrolledFactors();
      if (factors.isNotEmpty) {
        throw FirebaseAuthException(code: 'second-factor-required');
      }
      final secret = await TotpMultiFactorGenerator.generateSecret(
        await user.multiFactor.getSession(),
      );
      if (mounted) setState(() => _secret = secret);
    } catch (error) {
      if (mounted) {
        setState(() => _error = ownerMfaErrorText(error, stage: stage));
      }
    } finally {
      _password.clear();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _enroll() async {
    if (_code.text.length != 6) {
      setState(() => _error = '請輸入驗證器的六位代碼');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final assertion =
          await TotpMultiFactorGenerator.getAssertionForEnrollment(
            _secret!,
            _code.text,
          );
      await widget.auth.currentUser!.multiFactor.enroll(
        assertion,
        displayName: 'PetNest 驗證器',
      );
      if (mounted) Navigator.pop(context, const OwnerMfaProof(enrolled: true));
    } catch (error) {
      if (mounted) {
        setState(() => _error = ownerMfaErrorText(error, stage: 'enrollment'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final providers = widget.owner.providerData
        .map((p) => p.providerId)
        .toSet();
    return AlertDialog(
      title: Text(
        _secret == null
            ? (widget.setupOnly ? '設定／確認驗證器' : '確認店主身分')
            : '首次設定驗證器',
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.owner.email ?? '店主帳號'),
              const SizedBox(height: 12),
              if (_secret == null) ...[
                Text(
                  widget.setupOnly
                      ? '此處只設定或確認手機驗證器，不會儲存店家資料。請先重新驗證登入帳號。'
                      : widget.requestOnly
                      ? '完成帳號與手機驗證器驗證後，才會送出修改申請；平台核准前原資料不變。'
                      : '重新驗證身分及手機驗證器後，才會儲存本次修改並立即通知平台。',
                ),
                if (providers.contains('password')) ...[
                  TextField(
                    controller: _password,
                    enabled: !_busy,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: '店主密碼'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _busy ? null : () => _start('password'),
                    child: const Text('繼續雙重驗證'),
                  ),
                ],
                if (providers.contains('google.com'))
                  OutlinedButton(
                    onPressed: _busy ? null : () => _start('google.com'),
                    child: const Text('使用 Google 驗證店主'),
                  ),
                if (providers.contains('apple.com'))
                  OutlinedButton(
                    onPressed: _busy ? null : () => _start('apple.com'),
                    child: const Text('使用 Apple 驗證店主'),
                  ),
              ] else ...[
                const Text('在手機驗證器選擇「手動輸入設定金鑰」，帳號名稱填 PetNest，類型選依時間。'),
                const SizedBox(height: 12),
                SelectableText(
                  _secret!.secretKey,
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
                TextButton.icon(
                  onPressed: () => Clipboard.setData(
                    ClipboardData(text: _secret!.secretKey),
                  ),
                  icon: const Icon(Icons.copy),
                  label: const Text('複製設定金鑰'),
                ),
                const Text('請安全備份驗證器。設定完成後須重新登入；本次資料尚未儲存。手機遺失須聯絡平台核實身分。'),
                TextField(
                  controller: _code,
                  enabled: !_busy,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: const InputDecoration(labelText: '手機驗證器的六位代碼'),
                ),
              ],
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        if (_secret != null)
          FilledButton(
            onPressed: _busy ? null : _enroll,
            child: const Text('啟用並重新登入'),
          ),
      ],
    );
  }
}
