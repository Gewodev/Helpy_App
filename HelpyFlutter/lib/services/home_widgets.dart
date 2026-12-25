import 'package:home_widget/home_widget.dart';

/// Proveedores declarados en el manifiesto de Android.
const _providers = [
  'StreakWidgetProvider',
  'MacrosWidgetProvider',
  'TodayWidgetProvider',
];

/// Día como `20261224`, el formato que leen los widgets.
int dayNumber(DateTime day) => day.year * 10000 + day.month * 100 + day.day;

/// Guarda [values] y vuelve a dibujar los tres widgets.
Future<void> saveHomeWidgets(Map<String, Object> values) async {
  for (final MapEntry(:key, :value) in values.entries) {
    await HomeWidget.saveWidgetData<Object>(key, value);
  }
  for (final name in _providers) {
    await HomeWidget.updateWidget(
      qualifiedAndroidName: 'com.example.helpy_flutter.$name',
    );
  }
}
