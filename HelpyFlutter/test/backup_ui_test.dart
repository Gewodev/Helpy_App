import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/providers/app_provider.dart';
import 'package:helpy_flutter/providers/auth_provider.dart';
import 'package:helpy_flutter/screens/backup_screen.dart';
import 'package:helpy_flutter/services/cloud_backup.dart';
import 'package:helpy_flutter/theme/app_theme.dart';
import 'package:provider/provider.dart';

void main() {
  Future<_App> pump(WidgetTester tester, _Backup? backup) async {
    final app = _App();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(create: (_) => _Auth(backup)),
          ChangeNotifierProvider<AppProvider>.value(value: app),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => context.watch<AppProvider>().hasOnboarded
                ? const Text('diario')
                : const BackupGate(child: Text('alta')),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    addTearDown(app.dispose);
    return app;
  }

  testWidgets('una cuenta con copia la ofrece antes del alta', (tester) async {
    final backup = _Backup(
      found: BackupInfo(savedAt: DateTime(2026, 12, 20, 10), foods: 418),
    );
    await pump(tester, backup);
    expect(find.text('Encontramos tu copia'), findsOneWidget);
    expect(find.text('418'), findsOneWidget);
    expect(find.text('alta'), findsNothing);
    await tester.tap(find.text('Recuperar mi copia'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(backup.restored, 1);
    expect(find.text('diario'), findsOneWidget);
  });

  testWidgets('se puede empezar de cero sin tocar la copia', (tester) async {
    final backup = _Backup(found: BackupInfo(savedAt: DateTime(2026, 12, 20)));
    await pump(tester, backup);
    await tester.tap(find.text('Empezar de cero'));
    await tester.pump();
    expect(find.text('alta'), findsOneWidget);
    expect(backup.restored, 0);
  });

  testWidgets('sin red avisa en vez de ocultar que puede haber una copia', (
    tester,
  ) async {
    final backup = _Backup(offline: true);
    await pump(tester, backup);
    expect(find.text('No pudimos buscar tu copia'), findsOneWidget);
    backup.offline = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('alta'), findsOneWidget);
  });

  testWidgets('sin cuenta en la nube va directo al alta', (tester) async {
    await pump(tester, null);
    expect(find.text('alta'), findsOneWidget);
  });
}

class _Auth extends AuthProvider {
  _Auth(this._backup);
  final _Backup? _backup;
  @override
  CloudBackup? get backup => _backup;
}

class _App extends AppProvider {
  bool _onboarded = false;
  @override
  bool get hasOnboarded => _onboarded;
  @override
  Future<void> refreshAll({DateTime? day}) async {
    _onboarded = true;
    notifyListeners();
  }
}

class _Backup extends Fake implements CloudBackup {
  _Backup({this.found, this.offline = false});
  final BackupInfo? found;
  bool offline;
  int restored = 0;
  @override
  Future<BackupInfo?> info() async =>
      offline ? throw Exception('sin red') : found;
  @override
  Future<BackupInfo?> restore() async {
    restored++;
    return found;
  }
}
