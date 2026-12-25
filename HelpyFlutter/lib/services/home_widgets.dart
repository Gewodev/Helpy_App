import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

/// Proveedores declarados en el manifiesto de Android.
const _providers = [
  'StreakWidgetProvider',
  'MacrosWidgetProvider',
  'TodayWidgetProvider',
];

/// Widgets de WidgetKit en iPhone (`ios/HelpyWidgets`).
const _iosKinds = ['StreakWidget', 'MacrosWidget', 'TodayWidget'];

/// Grupo que comparten la app y sus widgets en iPhone.
const widgetAppGroup = 'group.com.example.helpyFlutter';

/// Día como `20261224`, el formato que leen los widgets.
int dayNumber(DateTime day) => day.year * 10000 + day.month * 100 + day.day;

/// Guarda [values] y vuelve a dibujar los tres widgets.
Future<void> saveHomeWidgets(Map<String, Object> values) async {
  final ios = defaultTargetPlatform == TargetPlatform.iOS;
  if (ios) await HomeWidget.setAppGroupId(widgetAppGroup);
  for (final MapEntry(:key, :value) in values.entries) {
    await HomeWidget.saveWidgetData<Object>(key, value);
  }
  if (ios) {
    for (final name in _iosKinds) {
      await HomeWidget.updateWidget(iOSName: name);
    }
    return;
  }
  for (final name in _providers) {
    await HomeWidget.updateWidget(
      qualifiedAndroidName: 'com.example.helpy_flutter.$name',
    );
  }
}
