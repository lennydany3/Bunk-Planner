import 'package:flutter/foundation.dart';

import '../models/customer.dart';
import '../services/admin_service.dart';
import '../utils/customer_facts.dart' as facts;

enum AdminStage { starting, signedOut, signingIn, loading, notAdmin, ready }

/// Who is looking, and what they may see.
class AdminProvider extends ChangeNotifier {
  AdminProvider({required this._service, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AdminService _service;
  final DateTime Function() _clock;

  AdminStage _stage = AdminStage.starting;
  String? _problem;
  String? _refused;
  String _words = '';
  String? _chosen;
  List<Customer> _all = const [];

  AdminStage get stage => _stage;
  DateTime get now => _clock();

  /// What went wrong, in words. Null if nothing did.
  String? get problem => _problem;

  /// The account that is not the admin.
  String? get refused => _refused;

  int get count => _all.length;
  int get lowCount => _all.where(facts.isBelowMinimum).length;
  List<Customer> get found => facts.search(_all, _words);
  Customer? get chosen => _all.where((c) => c.uid == _chosen).firstOrNull;

  Future<void> start() => _try(AdminStage.signedOut, () async {
    if (await _service.start()) return _load();
    _show(AdminStage.signedOut);
  });

  Future<void> signIn() async {
    if (_stage == AdminStage.signingIn || _stage == AdminStage.loading) return;
    _show(AdminStage.signingIn);
    await _try(AdminStage.signedOut, () async {
      if (await _service.signIn()) return _load();
      _show(AdminStage.signedOut);
    });
  }

  /// Reads everything again. The old list stays if that does not work.
  Future<void> refresh() async {
    if (_stage != AdminStage.ready) return;
    await _try(AdminStage.ready, _load);
  }

  Future<void> signOut() async {
    _forget();
    _show(AdminStage.signedOut);
    await _try(AdminStage.signedOut, _service.signOut);
  }

  void search(String words) {
    if (words == _words) return;
    _words = words;
    notifyListeners();
  }

  /// Null goes back to the list.
  void choose(String? uid) {
    _chosen = uid;
    notifyListeners();
  }

  Future<void> _load() async {
    _show(AdminStage.loading);
    try {
      _all = facts.newestFirst(await _service.customers());
      _show(AdminStage.ready);
    } on NotAdmin {
      _forget();
      _refused = _service.email;
      await _service.signOut();
      _show(AdminStage.notAdmin);
    }
  }

  void _forget() {
    _all = const [];
    _words = '';
    _chosen = null;
  }

  Future<void> _try(AdminStage after, Future<void> Function() action) async {
    try {
      await action();
    } on PopupBlocked {
      _show(after, problem: 'Your browser blocked the window. Allow popups.');
    } catch (error) {
      debugPrint('admin: $error');
      _show(after, problem: 'That did not work. Check your internet.');
    }
  }

  void _show(AdminStage stage, {String? problem}) {
    _stage = stage;
    _problem = problem;
    notifyListeners();
  }
}
