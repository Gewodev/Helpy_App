import 'dart:async';

import 'package:camera/camera.dart' as native;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/food_search_service.dart';
import '../theme/app_colors.dart';

enum NutritionCaptureMode {
  food('Foto de comida'),
  barcode('Código de barras'),
  label('Etiqueta nutricional');

  const NutritionCaptureMode(this.title);
  final String title;

  IconData get icon => switch (this) {
    food => Icons.camera_alt_outlined,
    barcode => Icons.qr_code_scanner_rounded,
    label => Icons.document_scanner_outlined,
  };
}

class NutritionCamera extends StatefulWidget {
  const NutritionCamera({
    super.key,
    required this.onPhoto,
    required this.onBarcode,
    required this.onManualCode,
    this.onRecoveredPhoto,
    this.onLabelFallback = false,
    this.status,
    this.busyMessage,
  });

  final Future<void> Function(
    NutritionCaptureMode mode,
    ImageSource source,
    XFile? file,
  )
  onPhoto;
  final Future<void> Function(String code) onBarcode;
  final Future<void> Function() onManualCode;
  final Future<void> Function()? onRecoveredPhoto;
  final bool onLabelFallback;
  final String? status;
  final String? busyMessage;

  @override
  State<NutritionCamera> createState() => _NutritionCameraState();
}

class _NutritionCameraState extends State<NutritionCamera>
    with WidgetsBindingObserver {
  static const _formats = [
    BarcodeFormat.ean13,
    BarcodeFormat.ean8,
    BarcodeFormat.upcA,
    BarcodeFormat.upcE,
    BarcodeFormat.code128,
  ];

  final _picker = ImagePicker();
  NutritionCaptureMode _mode = NutritionCaptureMode.food;
  native.CameraController? _photo;
  MobileScannerController? _barcode;
  Future<void> _previewWork = Future<void>.value();
  int _request = 0;
  bool _foreground = true;
  bool _currentRoute = false;
  bool _inAction = false;
  bool _loading = false;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentRoute = ModalRoute.isCurrentOf(context) ?? true;
    if (currentRoute == _currentRoute) return;
    _currentRoute = currentRoute;
    _refreshPreview();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (_foreground == foreground) return;
    _foreground = foreground;
    _refreshPreview();
  }

  Future<void> _release(
    native.CameraController? camera,
    MobileScannerController? scanner,
  ) async {
    try {
      await camera?.dispose();
    } catch (_) {
      // Some devices release their controller before the route is closed.
    }
    try {
      await scanner?.dispose();
    } catch (_) {
      // The scanner may already have lost its platform view.
    }
  }

  void _refreshPreview() {
    final request = ++_request;
    final photo = _photo;
    final barcode = _barcode;
    final useScanner = _mode == NutritionCaptureMode.barcode;
    final start = _foreground && _currentRoute;
    setState(() {
      _photo = null;
      _barcode = null;
      _loading = start;
      _cameraError = null;
    });
    _previewWork = _previewWork.then((_) async {
      await _release(photo, barcode);
      if (!mounted || !start || _request != request) return;
      native.CameraController? camera;
      MobileScannerController? scanner;
      try {
        if (useScanner) {
          scanner = MobileScannerController(
            autoStart: false,
            formats: _formats,
            detectionSpeed: DetectionSpeed.noDuplicates,
          );
          setState(() => _barcode = scanner);
          await WidgetsBinding.instance.endOfFrame;
          if (!mounted || _request != request) return;
          await scanner.start();
        } else {
          final cameras = await native.availableCameras();
          if (!mounted || _request != request) return;
          if (cameras.isEmpty) throw StateError('Cámara no disponible.');
          final selected = cameras.firstWhere(
            (camera) => camera.lensDirection == native.CameraLensDirection.back,
            orElse: () => cameras.first,
          );
          camera = native.CameraController(
            selected,
            native.ResolutionPreset.high,
            enableAudio: false,
          );
          await camera.initialize();
          if (!mounted || _request != request) {
            await _release(camera, null);
            return;
          }
          setState(() => _photo = camera);
        }
      } catch (_) {
        await _release(camera, null);
        if (mounted && _request == request) {
          setState(
            () =>
                _cameraError = 'Cámara no disponible. Puedes usar la galería.',
          );
        }
      } finally {
        if (mounted && _request == request) setState(() => _loading = false);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _request++;
    final photo = _photo;
    final barcode = _barcode;
    unawaited(_previewWork.whenComplete(() => _release(photo, barcode)));
    super.dispose();
  }

  void _switchMode(NutritionCaptureMode mode) {
    if (_inAction || _mode == mode) return;
    final switchingScanner =
        mode == NutritionCaptureMode.barcode ||
        _mode == NutritionCaptureMode.barcode;
    setState(() => _mode = mode);
    if (switchingScanner) _refreshPreview();
  }

  String? _readBarcode(BarcodeCapture? capture) {
    for (final barcode in capture?.barcodes ?? const <Barcode>[]) {
      final raw = barcode.rawValue ?? '';
      final code = barcode.format == BarcodeFormat.upcE
          ? extractBarcodeFromScan(raw, upce: true) ??
                extractBarcodeFromScan(raw)
          : extractBarcodeFromScan(raw);
      if (code != null) return code;
    }
    return null;
  }

  Future<void> _act(Future<void> Function() action) async {
    if (_inAction) return;
    setState(() => _inAction = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        setState(
          () => _cameraError =
              'No se pudo completar la captura. Inténtalo otra vez.',
        );
      }
    } finally {
      if (mounted) setState(() => _inAction = false);
    }
  }

  Future<void> _shutter() async {
    final camera = _photo;
    if (camera == null) {
      await widget.onPhoto(_mode, ImageSource.camera, null);
      return;
    }
    final file = await camera.takePicture();
    if (mounted) await widget.onPhoto(_mode, ImageSource.camera, file);
  }

  Future<void> _gallery() async {
    if (_mode != NutritionCaptureMode.barcode) {
      await widget.onPhoto(_mode, ImageSource.gallery, null);
      return;
    }
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
    );
    if (!mounted || file == null) return;
    final code = _readBarcode(
      await MobileScannerPlatform.instance.analyzeImage(
        file.path,
        formats: _formats,
      ),
    );
    if (!mounted) return;
    if (code != null) {
      await widget.onBarcode(code);
    } else {
      setState(
        () => _cameraError = 'No se detectó un código de barras válido.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    const cameraBackground = Color(0xff141819);
    final camera = _photo;
    final scanner = _barcode;
    final scanning = _mode == NutritionCaptureMode.barcode;
    final busy = _inAction || widget.busyMessage != null;
    final status = widget.busyMessage ?? widget.status ?? _cameraError;
    return Column(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: ColoredBox(
              color: cameraBackground,
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final scanWindow = Rect.fromCenter(
                    center: Offset(bounds.maxWidth / 2, bounds.maxHeight / 2),
                    width: bounds.maxWidth * .8,
                    height: (bounds.maxHeight * .45).clamp(0, 132),
                  );
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      if (camera != null && !scanning)
                        Center(child: native.CameraPreview(camera))
                      else if (scanner != null && scanning)
                        MobileScanner(
                          controller: scanner,
                          scanWindow: scanWindow,
                          useAppLifecycleState: false,
                          onDetect: (capture) {
                            if (busy) return;
                            final code = _readBarcode(capture);
                            if (code != null) {
                              unawaited(_act(() => widget.onBarcode(code)));
                            }
                          },
                          errorBuilder: (_, _) => const SizedBox.expand(),
                        ),
                      if (_loading)
                        const Center(child: CircularProgressIndicator())
                      else if (scanning)
                        IgnorePointer(
                          child: Center(
                            child: Container(
                              width: scanWindow.width,
                              height: scanWindow.height,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        )
                      else if (camera == null)
                        const Icon(
                          Icons.photo_camera_outlined,
                          color: Color(0xffC7CFCC),
                          size: 36,
                        ),
                      if (status != null)
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: double.infinity,
                            color: cameraBackground.withValues(alpha: .87),
                            padding: const EdgeInsets.all(12),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                status,
                                style: const TextStyle(color: Colors.white),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          children: [
            for (final mode in NutritionCaptureMode.values)
              ChoiceChip(
                label: Text(mode.title, textAlign: TextAlign.center),
                selected: mode == _mode,
                showCheckmark: false,
                selectedColor: c.accent,
                labelStyle: TextStyle(
                  color: mode == _mode ? c.onAccent : c.ink,
                ),
                onSelected: busy ? null : (_) => _switchMode(mode),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.outlined(
              tooltip: 'Elegir de la galería',
              onPressed: busy ? null : () => _act(_gallery),
              icon: const Icon(Icons.photo_library_outlined),
            ),
            const SizedBox(width: 18),
            IconButton.filled(
              tooltip: scanning ? 'Volver a escanear' : 'Tomar foto',
              style: IconButton.styleFrom(minimumSize: const Size.square(62)),
              onPressed: busy || _loading
                  ? null
                  : scanning
                  ? _refreshPreview
                  : () => _act(_shutter),
              icon: Icon(_mode.icon, size: 28),
            ),
            const SizedBox(width: 18),
            if (scanning)
              IconButton.outlined(
                tooltip: 'Escribir código',
                onPressed: busy ? null : () => _act(widget.onManualCode),
                icon: const Icon(Icons.keyboard_outlined),
              )
            else
              const SizedBox(width: 48),
          ],
        ),
        if (widget.onLabelFallback && scanning)
          TextButton(
            onPressed: busy
                ? null
                : () => _switchMode(NutritionCaptureMode.label),
            child: const Text('Leer etiqueta nutricional'),
          )
        else if (widget.onRecoveredPhoto != null && !scanning)
          TextButton(
            onPressed: busy ? null : () => _act(widget.onRecoveredPhoto!),
            child: const Text('Registrar con esta foto'),
          ),
      ],
    );
  }
}
