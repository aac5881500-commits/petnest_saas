import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<UserCredential> resolveTotpLogin(
  BuildContext context,
  FirebaseAuthMultiFactorException error,
) async {
  final factors = error.resolver.hints
      .where((factor) => factor.factorId == 'totp')
      .toList();
  if (factors.isEmpty) {
    throw FirebaseAuthException(
      code: 'unsupported-second-factor',
      message: '此帳號未設定驗證器，請使用原本的驗證方式或聯絡平台。',
    );
  }
  final result = await showDialog<UserCredential>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        TotpVerificationDialog(resolver: error.resolver, factors: factors),
  );
  if (result == null) {
    throw FirebaseAuthException(code: 'user-cancelled', message: '已取消驗證');
  }
  return result;
}

class TotpVerificationDialog extends StatefulWidget {
  const TotpVerificationDialog({
    super.key,
    required this.resolver,
    required this.factors,
  });
  final MultiFactorResolver resolver;
  final List<MultiFactorInfo> factors;
  @override
  State<TotpVerificationDialog> createState() => _TotpState();
}

class _TotpState extends State<TotpVerificationDialog> {
  final _code = TextEditingController();
  late String _factor = widget.factors.first.uid;
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_code.text.length != 6) {
      setState(() => _error = '請輸入六位驗證器代碼');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final assertion = await TotpMultiFactorGenerator.getAssertionForSignIn(
        _factor,
        _code.text,
      );
      final credential = await widget.resolver.resolveSignIn(assertion);
      if (mounted) Navigator.pop(context, credential);
    } catch (_) {
      if (mounted) setState(() => _error = '驗證未完成，請確認最新代碼後重試。');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('驗證器雙重驗證'),
    content: SizedBox(
      width: 360,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('請開啟手機驗證器，輸入 PetNest 的六位代碼。'),
            if (widget.factors.length > 1)
              DropdownButton<String>(
                value: _factor,
                isExpanded: true,
                items: widget.factors
                    .map(
                      (f) => DropdownMenuItem(
                        value: f.uid,
                        child: Text(f.displayName ?? '驗證器'),
                      ),
                    )
                    .toList(),
                onChanged: _busy
                    ? null
                    : (v) {
                        if (v != null) setState(() => _factor = v);
                      },
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _code,
              enabled: !_busy,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: InputDecoration(
                labelText: '驗證器代碼',
                errorText: _error,
              ),
              onSubmitted: (_) => _verify(),
            ),
            const SizedBox(height: 10),
            const Text(
              '手機遺失時請透過平台核實身分處理；不要把代碼提供給他人。',
              style: TextStyle(fontSize: 12),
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
      FilledButton(
        onPressed: _busy ? null : _verify,
        child: Text(_busy ? '驗證中…' : '確認驗證'),
      ),
    ],
  );
}
