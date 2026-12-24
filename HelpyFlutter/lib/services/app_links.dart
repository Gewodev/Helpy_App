import 'package:flutter/material.dart';

/// Lo que necesitan los avisos y widgets para abrir una pantalla.
final helpyNavigatorKey = GlobalKey<NavigatorState>();

/// Pestaña que pide un aviso o un widget. [MainShell] la atiende y la borra.
final helpyTabRequest = ValueNotifier<int?>(null);
