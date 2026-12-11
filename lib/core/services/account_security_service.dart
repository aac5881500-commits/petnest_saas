import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Server-issued session claims distinguish one phone and one computer slot.
/// The device label is a compatibility grouping, not proof of device identity.
class AccountSecurityService extends ChangeNotifier {
  AccountSecurityService._();
  static final instance = AccountSecurityService._();
  final _auth = FirebaseAuth.instance;
  final _functions = FirebaseFunctions.instanceFor(region: 'asia-east1');
  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _stateSub;
  Future<void>? _preparing;
  String? _preparingUid;
  String status = 'idle';
  String? error;
  String? _uid;
  String? _ticket;
  String? _session;
  String? _slot;
  bool panelOpen = false;
  bool _started = false;
  int _generation = 0;
  Future<FirebaseApp>? _publicApp;

  static String deviceGroup({required TargetPlatform platform}) =>
      platform == TargetPlatform.android || platform == TargetPlatform.iOS
      ? 'phone'
      : 'computer';

  void start() {
    if (_started) return;
    _started = true;
    _authSub = _auth.idTokenChanges().listen((user) {
      if (user == null || user.isAnonymous) {
        _generation++;
        _uid = null;
        _stateSub?.cancel();
        if (!['locked', 'displaced'].contains(status)) status = 'idle';
        notifyListeners();
        return;
      }
      if (_uid != user.uid) {
        _uid = user.uid;
        _generation++;
        _session = null;
        _slot = null;
        _ticket = null;
        panelOpen = false;
        _stateSub?.cancel();
      }
      unawaited(prepare());
    });
  }

  Future<Map<String, dynamic>> call(
    String name,
    Map<String, dynamic> data,
  ) async {
    var functions = _functions;
    if (name == 'recoverAccount' || name == 'lockAccount') {
      // Recovery must work even when the default user's token was revoked.
      _publicApp ??= Firebase.initializeApp(
        name: 'account-security-recovery',
        options: Firebase.app().options,
      );
      functions = FirebaseFunctions.instanceFor(
        app: await _publicApp!,
        region: 'asia-east1',
      );
    }
    final result = await functions.httpsCallable(name).call(data);
    return Map<String, dynamic>.from(result.data as Map);
  }

  Future<void> prepare({bool replace = false}) {
    final pending = _preparing;
    final uid = _auth.currentUser?.uid;
    if (pending != null && _preparingUid == uid) return pending;
    _preparingUid = uid;
    final future = _prepare(replace: replace);
    _preparing = future;
    return future.whenComplete(() {
      if (identical(_preparing, future)) _preparing = null;
    });
  }

  Future<void> _prepare({required bool replace}) async {
    final user = _auth.currentUser;
    if (user == null || user.isAnonymous || !user.emailVerified) return;
    if (_uid != user.uid) {
      _uid = user.uid;
      _generation++;
      _session = null;
      _slot = null;
      _ticket = null;
      panelOpen = false;
      await _stateSub?.cancel();
    }
    // Preserve the navigator when only refreshing the same signed session.
    if (!replace &&
        status == 'active' &&
        _session != null &&
        _stateSub != null) {
      try {
        final token = await user.getIdTokenResult();
        if (token.claims?['petnestSession'] == _session &&
            token.claims?['petnestDevice'] == _slot) {
          return;
        }
      } catch (_) {
        // Continue to the guarded check, which reports revoked/expired auth.
      }
    }
    if (_auth.currentUser?.uid != user.uid) return;
    final generation = _generation;
    status = 'checking';
    error = null;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      _ticket = prefs.getString('account_lock_ticket_${user.uid}');
      final result = await call('accountSession', {
        'device': deviceGroup(platform: defaultTargetPlatform),
        'clientPlatform': kIsWeb ? 'web' : defaultTargetPlatform.name,
        'replace': replace,
        'renewTicket': _ticket == null,
      });
      if (generation != _generation || _auth.currentUser?.uid != user.uid) {
        return;
      }
      status = result['status'] as String;
      if (result['lockTicket'] case final String ticket) {
        _ticket = ticket;
        await prefs.setString('account_lock_ticket_${user.uid}', ticket);
      }
      if (status == 'enrolled') {
        await _auth.signInWithCustomToken(result['customToken'] as String);
        if (_auth.currentUser?.uid != user.uid) return;
        status = 'active';
      }
      if (status == 'active') {
        final token = await _auth.currentUser!.getIdTokenResult();
        _session = token.claims?['petnestSession'] as String?;
        _slot = token.claims?['petnestDevice'] as String?;
        await _stateSub?.cancel();
        _stateSub = FirebaseFirestore.instance
            .doc('account_security/${user.uid}')
            .snapshots(includeMetadataChanges: true)
            .listen(
              (snapshot) {
                if (_auth.currentUser?.uid != user.uid) return;
                final state = snapshot.data();
                if (state == null || snapshot.metadata.isFromCache) return;
                if (state['locked'] == true) {
                  status = 'locked';
                } else {
                  final sessions = state['sessions'] as Map?;
                  if ((sessions?[_slot] as Map?)?['id'] != _session) {
                    status = 'displaced';
                  }
                }
                notifyListeners();
                if (status == 'locked' || status == 'displaced') {
                  // Keep the local emergency receipt, but end Firebase login.
                  unawaited(_auth.signOut().catchError((_) {}));
                }
              },
              onError: (_) {
                // Fail closed: a network/permission error never restores app access.
                status = 'error';
                error = '無法確認帳號安全狀態，請連線後重試。';
                notifyListeners();
              },
            );
      }
    } catch (e) {
      if (generation != _generation) return;
      status = 'error';
      error = friendlyError(e);
    }
    notifyListeners();
  }

  static String friendlyError(Object e) {
    if (e is FirebaseFunctionsException) {
      return e.message ?? '暫時無法完成帳號安全操作，請稍後重試。';
    }
    return '無法完成帳號安全操作，請檢查網路後重試。';
  }

  void openPanel() {
    panelOpen = true;
    notifyListeners();
  }

  void closePanel() {
    panelOpen = false;
    notifyListeners();
  }

  Future<void> lock() async {
    await call('lockAccount', {'lockTicket': _ticket ?? ''});
    status = 'locked';
    panelOpen = false;
    await _stateSub?.cancel();
    notifyListeners();
    try {
      await _auth.signOut();
    } catch (_) {
      /* State already blocks access. */
    }
  }

  Future<void> leave() async {
    await _stateSub?.cancel();
    if (_auth.currentUser != null && !_auth.currentUser!.isAnonymous) {
      try {
        await call('endAccountSession', {});
      } catch (_) {
        // Local sign-out must still work if the device is offline or displaced.
      }
    }
    await _auth.signOut();
    status = 'idle';
    panelOpen = false;
    notifyListeners();
  }

  Future<void> stop() async {
    await _authSub?.cancel();
    await _stateSub?.cancel();
    _started = false;
  }
}
