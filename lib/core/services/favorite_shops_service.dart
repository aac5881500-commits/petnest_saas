import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Each account owns its favorite IDs; atomic array updates preserve other tabs.
class FavoriteShopsService extends ChangeNotifier {
  FavoriteShopsService({
    required Stream<String?> accounts,
    required Stream<Set<String>> Function(String) watch,
    required Future<void> Function(String, String, bool) write,
  }) : _watch = watch,
       _write = write {
    _auth = accounts.listen(_bind);
  }
  static final instance = FavoriteShopsService(
    accounts: FirebaseAuth.instance.authStateChanges().map(
      (user) => user == null || user.isAnonymous ? null : user.uid,
    ),
    watch: (uid) => FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((doc) => parseFavoriteShopIds(doc.data()?['favoriteShopIds'])),
    write: (uid, shopId, selected) =>
        FirebaseFirestore.instance.collection('users').doc(uid).set({
          'favoriteShopIds': selected
              ? FieldValue.arrayUnion([shopId])
              : FieldValue.arrayRemove([shopId]),
        }, SetOptions(merge: true)),
  );
  final Stream<Set<String>> Function(String) _watch;
  final Future<void> Function(String, String, bool) _write;
  late final StreamSubscription<String?> _auth;
  StreamSubscription<Set<String>>? _data;
  String? _uid, error;
  Set<String> _ids = {};
  final Set<String> _pending = {};
  bool loading = false;
  int _generation = 0;
  bool _disposed = false;
  Set<String> get ids => Set.unmodifiable(_ids);
  bool get signedIn => _uid != null;
  bool busy(String id) => _pending.contains(id);
  void _bind(String? uid) {
    final generation = ++_generation;
    _data?.cancel();
    _uid = uid;
    _ids = {};
    _pending.clear();
    error = null;
    loading = uid != null;
    notifyListeners();
    if (uid == null) return;
    _data = _watch(uid).listen(
      (value) {
        if (_disposed || generation != _generation) return;
        _ids = Set.of(value);
        loading = false;
        error = null;
        notifyListeners();
      },
      onError: (Object _) {
        if (_disposed || generation != _generation) return;
        loading = false;
        error = '收藏暫時無法載入，請確認網路後重試。';
        notifyListeners();
      },
    );
  }

  void retry() => _bind(_uid);
  Future<void> toggle(String id) async {
    final uid = _uid, generation = _generation;
    if (uid == null) throw StateError('請先登入後使用收藏');
    if (loading || error != null) throw StateError('請先等收藏載入完成，或重新載入');
    if (_pending.contains(id)) return;
    if (id.isEmpty || id.contains('/')) throw ArgumentError('店家編號不正確');
    final selected = !_ids.contains(id);
    _pending.add(id);
    notifyListeners();
    try {
      await _write(uid, id, selected);
      if (!_disposed && generation == _generation) {
        if (selected) {
          _ids.add(id);
        } else {
          _ids.remove(id);
        }
        notifyListeners();
      }
    } finally {
      if (!_disposed && generation == _generation) {
        _pending.remove(id);
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _auth.cancel();
    _data?.cancel();
    super.dispose();
  }
}

Set<String> parseFavoriteShopIds(Object? value) => value is List
    ? value
          .whereType<String>()
          .where((id) => id.isNotEmpty && !id.contains('/'))
          .toSet()
    : {};
