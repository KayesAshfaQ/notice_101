import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/exceptions/app_exception.dart';
import '../models/notice.dart';
import '../../../core/utils/connectivity_checker.dart';
import '../../../core/utils/shared_preferences_provider.dart';

/// The only way the rest of the app reaches notice data.
/// Every failure leaves here as an [AppException], never a raw error.
abstract interface class NoticesRepository {
  Future<NoticeFeed> fetchNotices();
  Future<void> setRead(String id, bool isRead);
  Future<void> markAllRead();
}

/// Reads the bundled notice JSON and persists per-notice read overrides in
/// [SharedPreferences] so read state survives app restarts.
class LocalNoticesRepository implements NoticesRepository {
  LocalNoticesRepository({
    required this._prefs,
    required this._connectivity,
    required this._loadJson,
    this.loadDelay = const Duration(milliseconds: 500),
    this.saveDelay = const Duration(milliseconds: 400),
  });

  static const _flagsKey = 'read_flags_v1';

  final SharedPreferences _prefs;
  final ConnectivityChecker _connectivity;
  final Future<String> Function() _loadJson;
  final Duration loadDelay;
  final Duration saveDelay;

  final List<Notice> _notices = [];
  Map<String, bool> _flags = {};
  late DateTime _serverTime;
  bool _loaded = false;
  Future<void>? _loadFuture;

  Future<void> _ensureLoaded() {
    if (_loaded) return Future<void>.value();
    return _reload();
  }

  Future<void> _reload() {
    return _loadFuture ??= _loadFromSource().whenComplete(() {
      _loadFuture = null;
    });
  }

  Future<void> _loadFromSource() async {
    final data = jsonDecode(await _loadJson()) as Map<String, dynamic>;
    final serverTime = DateTime.parse(data['server_time'] as String);
    final flags = _loadFlags();
    final notices =
        (data['notices'] as List<dynamic>).map((raw) {
            final notice = Notice.fromJson(raw as Map<String, dynamic>);
            return notice.copyWith(isRead: flags[notice.id] ?? notice.isRead);
          }).toList()
          ..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));

    _serverTime = serverTime;
    _flags = flags;
    _notices
      ..clear()
      ..addAll(notices);
    _loaded = true;
  }

  Map<String, bool> _loadFlags() {
    final raw = _prefs.getString(_flagsKey);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((id, value) => MapEntry(id, value as bool));
    } on Object {
      return {};
    }
  }

  Future<void> _saveFlags() => _prefs.setString(_flagsKey, jsonEncode(_flags));

  @override
  Future<NoticeFeed> fetchNotices() async {
    if (!await _connectivity.isOnline()) throw const OfflineException();
    try {
      if (loadDelay > Duration.zero) await Future<void>.delayed(loadDelay);
      await _reload();
      return NoticeFeed(
        serverTime: _serverTime,
        notices: List<Notice>.unmodifiable(_notices),
      );
    } on AppException {
      rethrow;
    } on Object {
      throw const NoticesLoadException();
    }
  }

  @override
  Future<void> setRead(String id, bool isRead) => _save(() async {
    await _ensureLoaded();
    final index = _notices.indexWhere((n) => n.id == id);
    if (index == -1) throw StateError('Notice not found: $id');

    _notices[index] = _notices[index].copyWith(isRead: isRead);
    _flags[id] = isRead;
    await _saveFlags();
  });

  @override
  Future<void> markAllRead() => _save(() async {
    await _ensureLoaded();
    var updated = false;
    for (var i = 0; i < _notices.length; i++) {
      final notice = _notices[i];
      if (!notice.isRead) {
        _notices[i] = notice.copyWith(isRead: true);
        _flags[notice.id] = true;
        updated = true;
      }
    }
    if (updated) await _saveFlags();
  });

  Future<void> _save(Future<void> Function() action) async {
    if (!await _connectivity.isOnline()) throw const OfflineException();
    try {
      if (saveDelay > Duration.zero) await Future<void>.delayed(saveDelay);
      await action();
    } on AppException {
      rethrow;
    } on Object {
      throw const NoticesSaveException();
    }
  }
}

final noticesRepositoryProvider = Provider<NoticesRepository>(
  (ref) => LocalNoticesRepository(
    prefs: ref.watch(sharedPreferencesProvider),
    connectivity: ref.watch(connectivityCheckerProvider),
    loadJson: () => rootBundle.loadString('assets/data/notices.json'),
  ),
);
