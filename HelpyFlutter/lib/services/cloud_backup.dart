import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../database/database_helper.dart';

/// Lo que se sabe de una copia sin descargarla entera. Las copias hechas antes
/// de Helpy 4022 no llevan recuento y solo muestran la fecha.
class BackupInfo {
  const BackupInfo({
    required this.savedAt,
    this.foods,
    this.habits,
    this.workouts,
  });

  factory BackupInfo.fromRow(Map<String, dynamic> row) {
    final summary = row['summary'];
    int? count(String key) => summary is Map && summary[key] is num
        ? (summary[key] as num).toInt()
        : null;
    return BackupInfo(
      savedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
      foods: count('foods'),
      habits: count('habits'),
      workouts: count('workouts'),
    );
  }

  final DateTime savedAt;
  final int? foods;
  final int? habits;
  final int? workouts;
}

/// La copia de la nube no salió de este teléfono (o se cambió después). Nunca
/// se reemplaza sin unir antes: [CloudBackup.mergeAndSave].
class BackupFromOtherPhone implements Exception {
  const BackupFromOtherPhone(this.info);

  final BackupInfo info;
}

class CloudBackup {
  CloudBackup(this.client, this.localUserId, this.ownerId, {DatabaseHelper? db})
    : _db = db ?? DatabaseHelper.instance;

  final SupabaseClient client;
  final int localUserId;
  final String ownerId;
  final DatabaseHelper _db;

  static const _infoColumns = 'updated_at,summary:payload->summary';

  /// Versión de la nube que este teléfono ya contiene.
  String get _baseKey => 'user_${localUserId}_backup_base';
  String get _autoKey => 'user_${localUserId}_backup_auto';

  SupabaseQueryBuilder get _table => client.from('helpy_backups');

  void _requireOwner() {
    if (client.auth.currentUser?.id != ownerId) {
      throw StateError('Sign in again to access this backup');
    }
  }

  /// Última copia que este teléfono guardó o recuperó. No usa la red.
  Future<DateTime?> lastSavedAt() async {
    final base = await _db.getAppSetting(_baseKey);
    return base == null ? null : DateTime.tryParse(base)?.toLocal();
  }

  Future<bool> get automatic async =>
      await _db.getAppSetting(_autoKey) == 'true';

  Future<void> setAutomatic(bool value) =>
      _db.setAppSetting(_autoKey, '$value');

  /// Guarda como mucho una vez al día y solo si la persona lo activó. Si la
  /// copia es de otro teléfono la deja como está.
  Future<void> saveIfDue({DateTime? now}) async {
    if (!await automatic) return;
    final last = await lastSavedAt();
    final today = now ?? DateTime.now();
    if (last != null && today.difference(last) < const Duration(days: 1)) {
      return;
    }
    try {
      await save();
    } on BackupFromOtherPhone {
      return;
    }
  }

  /// Copia que hay en la nube, o `null` si la cuenta no tiene ninguna.
  Future<BackupInfo?> info() async {
    _requireOwner();
    final row = await _table
        .select(_infoColumns)
        .eq('owner_id', ownerId)
        .maybeSingle();
    return row == null ? null : BackupInfo.fromRow(row);
  }

  Future<BackupInfo> save() async {
    _requireOwner();
    final before = await _table
        .select(_infoColumns)
        .eq('owner_id', ownerId)
        .maybeSingle();
    if (before != null &&
        before['updated_at'] != await _db.getAppSetting(_baseKey)) {
      throw BackupFromOtherPhone(BackupInfo.fromRow(before));
    }
    final payload = await _db.makePrivateBackup(localUserId);
    if (utf8.encode(jsonEncode(payload)).length > 7 * 1024 * 1024) {
      throw const FormatException('Backup exceeds maximum size');
    }
    _requireOwner();
    final List<Map<String, dynamic>> written;
    if (before == null) {
      written = await _table
          .insert({'owner_id': ownerId, 'payload': payload})
          .select(_infoColumns);
    } else {
      written = await _table
          .update({
            'payload': payload,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('owner_id', ownerId)
          .eq('updated_at', before['updated_at'] as String)
          .select(_infoColumns);
    }
    if (written.isEmpty) throw StateError('The backup has changed. Retry.');
    await _db.setAppSetting(_baseKey, written.first['updated_at'] as String);
    return BackupInfo.fromRow(written.first);
  }

  /// Une la copia con lo que ya hay en el teléfono. No borra ni repite nada.
  /// Devuelve `null` si la cuenta no tiene copia.
  Future<BackupInfo?> restore() async {
    _requireOwner();
    final row = await _table
        .select('updated_at,payload')
        .eq('owner_id', ownerId)
        .maybeSingle();
    if (row == null) return null;
    _requireOwner();
    final payload = row['payload'] as Map<String, dynamic>;
    await _db.mergePrivateBackup(localUserId, payload);
    final savedAt = row['updated_at'] as String;
    await _db.setAppSetting(_baseKey, savedAt);
    return BackupInfo.fromRow({
      'updated_at': savedAt,
      'summary': payload['summary'],
    });
  }

  Future<BackupInfo> mergeAndSave() async {
    await restore();
    return save();
  }
}
