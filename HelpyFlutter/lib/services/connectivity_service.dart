import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;

/// Lightweight zero-dependency connectivity state tracker.
/// Distinguishes transient offline states from real server/auth errors without
/// adding native plugin overhead.
class ConnectivityService {
  ConnectivityService._();
  static final ConnectivityService instance = ConnectivityService._();

  bool _isOnline = true;
  DateTime? _lastChecked;

  bool get isOnline => _isOnline;

  void markOnline() {
    _isOnline = true;
    _lastChecked = DateTime.now();
  }

  void markOffline() {
    _isOnline = false;
    _lastChecked = DateTime.now();
  }

  static bool isNetworkError(Object error) {
    if (error is SocketException || error is TimeoutException) return true;
    final msg = error.toString().toLowerCase();
    return msg.contains('socketexception') ||
        msg.contains('failed host lookup') ||
        msg.contains('network is unreachable') ||
        msg.contains('connection refused') ||
        msg.contains('connection reset') ||
        msg.contains('connection closed') ||
        msg.contains('handshake') ||
        msg.contains('timed out') ||
        msg.contains('clientexception');
  }

  Future<bool> checkOnline({bool force = false}) async {
    if (kIsWeb) {
      _isOnline = true;
      _lastChecked = DateTime.now();
      return true;
    }
    final last = _lastChecked;
    if (!force &&
        last != null &&
        DateTime.now().difference(last) < const Duration(seconds: 12)) {
      return _isOnline;
    }
    for (final host in const [
      'helpy-photo.maxcerronbarrial.workers.dev',
      'gcczueebdtrasvsfpihu.supabase.co',
    ]) {
      try {
        final result = await InternetAddress.lookup(
          host,
        ).timeout(const Duration(seconds: 3));
        if (result.isNotEmpty && result.first.rawAddress.isNotEmpty) {
          _isOnline = true;
          _lastChecked = DateTime.now();
          return true;
        }
      } catch (_) {
        // Try fallback host before marking offline.
      }
    }
    _isOnline = false;
    _lastChecked = DateTime.now();
    return _isOnline;
  }
}
