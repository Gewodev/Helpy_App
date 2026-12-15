import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../database/database_helper.dart';

class CloudBackup {
  CloudBackup(this.client, this.localUserId, this.ownerId);

  final SupabaseClient client;
  final int localUserId;
  final String ownerId;

  void _requireOwner() {
    if (client.auth.currentUser?.id != ownerId) {
      throw StateError('Sign in again to access this backup');
    }
  }

  Future<void> save() async {
    _requireOwner();
    final table = client.from('helpy_backups');
    final before = await table
        .select('updated_at')
        .eq('owner_id', ownerId)
        .maybeSingle();
    final payload = await DatabaseHelper.instance.makePrivateBackup(
      localUserId,
    );
    if (utf8.encode(jsonEncode(payload)).length > 7 * 1024 * 1024) {
      throw const FormatException('Backup exceeds maximum size');
    }
    _requireOwner();
    if (before == null) {
      await table.insert({'owner_id': ownerId, 'payload': payload});
      return;
    }
    final updated = await table
        .update({
          'payload': payload,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('owner_id', ownerId)
        .eq('updated_at', before['updated_at'] as String)
        .select('owner_id');
    if (updated.isEmpty) throw StateError('The backup has changed. Retry.');
  }

  Future<bool> restore() async {
    _requireOwner();
    final row = await client
        .from('helpy_backups')
        .select('payload')
        .eq('owner_id', ownerId)
        .maybeSingle();
    if (row == null) return false;
    _requireOwner();
    await DatabaseHelper.instance.restorePrivateBackup(
      localUserId,
      row['payload'] as Map<String, dynamic>,
    );
    return true;
  }
}
