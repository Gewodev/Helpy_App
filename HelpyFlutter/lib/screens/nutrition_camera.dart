import 'dart:async';

import 'package:camera/camera.dart' as native;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/food_search_service.dart';

enum NutritionCaptureMode {
  barcode('Código de barras', 'Código'),
  food('Comida', 'Comida'),
  label('Etiqueta nutricional', 'Etiqueta');

  const NutritionCaptureMode(this.title, this.shortTitle);
  final String title;
  final String shortTitle;

  String get hint => switch (this) {
    food => 'Encuadra el plato',
    barcode => 'Centra el código de barras',
    label => 'Enfoca la tabla nutricional',
  };

  IconData get icon => switch (this) {
    food => Icons.restaurant_rounded,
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
    this.onGalleryAutoDetect,
    this.onManualFood,
    this.onManualLabel,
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
  final Future<void> Function(XFile file)? onGalleryAutoDetect;
  final Future<void> Function(String code) onBarcode;
  final Future<void> Function() onManualCode;
  final Future<void> Function()? onManualFood;
  final Future<void> Function()? onManualLabel;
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
    BarcodeFormat.itf14,
    BarcodeFormat.qrCode,
    BarcodeFormat.dataMatrix,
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
  bool _pickingGallery = false;
  bool _torchOn = false;
  double _zoomScale = 1.0;
  String? _cameraError;
  String? _lastScannedCode;
  DateTime? _lastScanAt;
  String? _pendingCode;
  int _pendingHits = 0;
  DateTime? _pendingAt;

  static bool _isGs1Mod10Valid(String digits) {
    if (!RegExp(r'^(?:\d{8}|\d{12}|\d{13}|\d{14})$').hasMatch(digits)) {
      return false;
    }
    var total = 0;
    final bodyLen = digits.length - 1;
    for (var i = bodyLen - 1, pos = 0; i >= 0; i--, pos++) {
      final d = digits.codeUnitAt(i) - 48;
      total += d * (pos.isEven ? 3 : 1);
    }
    final check = (10 - (total % 10)) % 10;
    return check == (digits.codeUnitAt(bodyLen) - 48);
  }

  Future<void> _cycleZoom() async {
    final next = _zoomScale < 1.3 ? 1.5 : (_zoomScale < 1.8 ? 2.0 : 1.0);
    setState(() => _zoomScale = next);
    try {
      await _barcode?.setZoomScale(((next - 1.0) / 2.0).clamp(0.0, 1.0));
    } catch (_) {}
  }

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
    if (_pickingGallery) return;
    _refreshPreview();
  }

  Future<void> _release(
    native.CameraController? camera,
    MobileScannerController? scanner,
  ) async {
    try {
      await camera?.dispose();
    } catch (_) {}
    try {
      await scanner?.dispose();
    } catch (_) {}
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
      _torchOn = false;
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
            autoStart: true,
            formats: _formats,
            detectionSpeed: DetectionSpeed.unrestricted,
            // En Android, más píxeles y acercamiento solo para códigos chicos.
            cameraResolution: const Size(1920, 1080),
            autoZoom: true,
          );
          _pendingCode = null;
          _pendingHits = 0;
          _zoomScale = 1.0;
          setState(() => _barcode = scanner);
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
            native.ResolutionPreset.veryHigh,
            enableAudio: false,
          );
          try {
            await camera.initialize();
          } catch (_) {
            await _release(camera, null);
            camera = native.CameraController(
              selected,
              native.ResolutionPreset.high,
              enableAudio: false,
            );
            await camera.initialize();
          }
          unawaited(
            camera.setFocusMode(native.FocusMode.auto).catchError((_) {}),
          );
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
    HapticFeedback.selectionClick();
    final switchingScanner =
        mode == NutritionCaptureMode.barcode ||
        _mode == NutritionCaptureMode.barcode;
    setState(() => _mode = mode);
    if (switchingScanner) _refreshPreview();
  }

  Future<void> _toggleTorch() async {
    final next = !_torchOn;
    try {
      if (_mode == NutritionCaptureMode.barcode) {
        await _barcode?.toggleTorch();
      } else {
        await _photo?.setFlashMode(
          next ? native.FlashMode.torch : native.FlashMode.off,
        );
      }
      if (mounted) setState(() => _torchOn = next);
    } catch (_) {}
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
    HapticFeedback.mediumImpact();
    final camera = _photo;
    if (camera == null) {
      await widget.onPhoto(_mode, ImageSource.camera, null);
      return;
    }
    final file = await camera.takePicture();
    if (mounted) await widget.onPhoto(_mode, ImageSource.camera, file);
  }

  Future<void> _gallery() async {
    _pickingGallery = true;
    XFile? file;
    try {
      try {
        file = await _picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        );
      } on PlatformException catch (e) {
        if (!mounted) return;
        final denied =
            e.code.toLowerCase().contains('denied') ||
            e.code.toLowerCase().contains('permission');
        setState(
          () => _cameraError = denied
              ? 'Permite acceso a fotos para elegir imágenes de tu galería.'
              : 'No se pudo abrir la galería. Inténtalo de nuevo.',
        );
        return;
      }
      if (!mounted || file == null) return;
      final autoDetect = widget.onGalleryAutoDetect;
      if (autoDetect != null) {
        await autoDetect(file);
        return;
      }
      if (_mode == NutritionCaptureMode.barcode) {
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
        return;
      }
      await widget.onPhoto(_mode, ImageSource.gallery, file);
    } finally {
      _pickingGallery = false;
      if (mounted &&
          _foreground &&
          _currentRoute &&
          _photo == null &&
          _barcode == null) {
        _refreshPreview();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const cameraBackground = Color(0xFF0A0A0B);
    final camera = _photo;
    final scanner = _barcode;
    final scanning = _mode == NutritionCaptureMode.barcode;
    final busy = _inAction || widget.busyMessage != null;
    final status = widget.status ?? _cameraError;

    return ColoredBox(
      color: cameraBackground,
      child: LayoutBuilder(
        builder: (context, bounds) {
          final double frameWidth;
          final double frameHeight;
          switch (_mode) {
            case NutritionCaptureMode.food:
              frameWidth = (bounds.maxWidth * 0.78).clamp(210.0, 340.0);
              frameHeight = (bounds.maxHeight * 0.38).clamp(210.0, 330.0);
            case NutritionCaptureMode.barcode:
              frameWidth = (bounds.maxWidth * 0.84).clamp(230.0, 360.0);
              frameHeight = (bounds.maxHeight * 0.18).clamp(108.0, 150.0);
            case NutritionCaptureMode.label:
              frameWidth = (bounds.maxWidth * 0.76).clamp(210.0, 330.0);
              frameHeight = (bounds.maxHeight * 0.46).clamp(250.0, 390.0);
          }

          return Stack(
            fit: StackFit.expand,
            children: [
              // Live full-bleed camera or barcode scanner
              if (camera != null && !scanning)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    final nx = (details.localPosition.dx / bounds.maxWidth)
                        .clamp(0.0, 1.0);
                    final ny = (details.localPosition.dy / bounds.maxHeight)
                        .clamp(0.0, 1.0);
                    unawaited(
                      camera.setFocusPoint(Offset(nx, ny)).catchError((_) {}),
                    );
                  },
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width:
                          camera.value.previewSize?.height ?? bounds.maxWidth,
                      height:
                          camera.value.previewSize?.width ?? bounds.maxHeight,
                      child: native.CameraPreview(camera),
                    ),
                  ),
                )
              else if (scanner != null && scanning)
                MobileScanner(
                  controller: scanner,
                  useAppLifecycleState: false,
                  onDetect: (capture) {
                    if (busy) return;
                    final code = _readBarcode(capture);
                    final now = DateTime.now();
                    if (code != null) {
                      if (!_isGs1Mod10Valid(code)) return;
                      if (_lastScannedCode == code &&
                          _lastScanAt != null &&
                          now.difference(_lastScanAt!).inSeconds < 8) {
                        return;
                      }
                      // Require 2 consistent reads within 800 ms to suppress blurry false triggers.
                      if (_pendingCode == code &&
                          _pendingAt != null &&
                          now.difference(_pendingAt!).inMilliseconds <= 800) {
                        _pendingHits++;
                      } else {
                        _pendingCode = code;
                        _pendingHits = 1;
                      }
                      _pendingAt = now;
                      if (_pendingHits < 2) return;
                      _pendingCode = null;
                      _pendingHits = 0;
                      _lastScannedCode = code;
                      _lastScanAt = now;
                      HapticFeedback.mediumImpact();
                      unawaited(_act(() => widget.onBarcode(code)));
                      return;
                    }
                    final hasNonFoodQr = capture.barcodes.any(
                      (b) => (b.rawValue ?? '').trim().isNotEmpty,
                    );
                    if (hasNonFoodQr && mounted) {
                      setState(
                        () => _cameraError =
                            'Código QR detectado (no es un código de barras de alimento).',
                      );
                    }
                  },
                  errorBuilder: (_, _) => const SizedBox.expand(),
                ),

              // Loading or unavailable state
              if (_loading)
                const Center(
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.4,
                  ),
                )
              else if (camera == null && !scanning)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.photo_camera_outlined,
                        color: Color(0xFF71717A),
                        size: 38,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _mode.hint,
                        style: const TextStyle(
                          color: Color(0xFFA1A1AA),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

              // Minimalist adaptive corner focus brackets
              IgnorePointer(
                child: Align(
                  alignment: const Alignment(0, -0.12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    width: frameWidth,
                    height: frameHeight,
                    child: CustomPaint(
                      painter: _CornerReticlePainter(
                        color: Colors.white,
                        cornerLength: scanning ? 22 : 28,
                      ),
                    ),
                  ),
                ),
              ),

              // Top scrim & floating controls (Back + Flash)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.56),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
                      child: Row(
                        children: [
                          _GlassIconButton(
                            tooltip: 'Volver',
                            icon: Icons.close_rounded,
                            onPressed: busy
                                ? null
                                : () => Navigator.of(context).maybePop(),
                          ),
                          const Spacer(),
                          if (scanning) ...[
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Material(
                                color: Colors.black.withValues(alpha: 0.45),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                  side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.25),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: busy ? null : _cycleZoom,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 11,
                                      vertical: 7,
                                    ),
                                    child: Text(
                                      '${_zoomScale == _zoomScale.roundToDouble() ? _zoomScale.round() : _zoomScale}×',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          _GlassIconButton(
                            tooltip: _torchOn
                                ? 'Apagar flash'
                                : 'Encender flash',
                            icon: _torchOn
                                ? Icons.flash_on_rounded
                                : Icons.flash_off_rounded,
                            active: _torchOn,
                            onPressed: busy ? null : _toggleTorch,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Bottom scrim & controls (hint + mode bar + Gallery / Shutter / Options)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.88),
                        Colors.black.withValues(alpha: 0.45),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 28, 18, 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (status != null)
                            Semantics(
                              liveRegion: true,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  status,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Color(0xFFE4E4E7),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          if (scanning) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              alignment: WrapAlignment.center,
                              children: [
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    backgroundColor: Colors.white.withValues(
                                      alpha: 0.14,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                  onPressed: busy
                                      ? null
                                      : () => _act(widget.onManualCode),
                                  icon: const Icon(
                                    Icons.keyboard_outlined,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Escribir código',
                                    style: TextStyle(fontSize: 12.5),
                                  ),
                                ),
                                if (widget.onLabelFallback)
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: busy
                                        ? null
                                        : () => _switchMode(
                                            NutritionCaptureMode.label,
                                          ),
                                    icon: const Icon(
                                      Icons.document_scanner_outlined,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Leer etiqueta',
                                      style: TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                              ],
                            ),
                          ] else if (widget.onRecoveredPhoto != null &&
                              !scanning) ...[
                            const SizedBox(height: 8),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                              ),
                              onPressed: busy
                                  ? null
                                  : () => _act(widget.onRecoveredPhoto!),
                              icon: const Icon(
                                Icons.check_circle_outline_rounded,
                                size: 17,
                              ),
                              label: const Text('Registrar con esta foto'),
                            ),
                          ],
                          const SizedBox(height: 14),
                          // Compact translucent mode selector pills
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.14),
                              ),
                            ),
                            child: Row(
                              children: [
                                for (final mode in NutritionCaptureMode.values)
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: busy
                                          ? null
                                          : () => _switchMode(mode),
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 180,
                                        ),
                                        curve: Curves.easeOutCubic,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _mode == mode
                                              ? Colors.white
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          mode.shortTitle,
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: _mode == mode
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: _mode == mode
                                                ? const Color(0xFF111113)
                                                : const Color(0xFFE4E4E7),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          // Bottom shutter bar: Gallery (left) · Shutter (center) · Options / Manual code (right)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _GlassIconButton(
                                tooltip: 'Elegir de la galería',
                                icon: Icons.photo_library_outlined,
                                size: 52,
                                onPressed: busy ? null : () => _act(_gallery),
                              ),
                              Tooltip(
                                message: scanning
                                    ? 'Volver a escanear'
                                    : 'Tomar foto',
                                child: Semantics(
                                  button: true,
                                  label: scanning
                                      ? 'Volver a escanear'
                                      : 'Tomar foto',
                                  child: GestureDetector(
                                    onTap: busy || _loading
                                        ? null
                                        : scanning
                                        ? _refreshPreview
                                        : () => _act(_shutter),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 160,
                                      ),
                                      width: 74,
                                      height: 74,
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: busy ? 0.35 : 0.95,
                                          ),
                                          width: 3,
                                        ),
                                      ),
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: busy
                                              ? Colors.white.withValues(
                                                  alpha: 0.35,
                                                )
                                              : Colors.white,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Center(
                                          child: AnimatedSwitcher(
                                            duration: const Duration(
                                              milliseconds: 200,
                                            ),
                                            child: Icon(
                                              scanning
                                                  ? Icons.refresh_rounded
                                                  : _mode ==
                                                        NutritionCaptureMode
                                                            .label
                                                  ? Icons
                                                        .document_scanner_outlined
                                                  : Icons.camera_alt_rounded,
                                              key: ValueKey(_mode),
                                              size: 26,
                                              color: const Color(0xFF111113),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              _GlassIconButton(
                                tooltip: switch (_mode) {
                                  NutritionCaptureMode.barcode =>
                                    'Escribir código',
                                  NutritionCaptureMode.food =>
                                    'Buscar o crear alimento',
                                  NutritionCaptureMode.label =>
                                    'Ingresar macros manualmente',
                                },
                                icon: switch (_mode) {
                                  NutritionCaptureMode.barcode =>
                                    Icons.keyboard_outlined,
                                  NutritionCaptureMode.food =>
                                    Icons.search_rounded,
                                  NutritionCaptureMode.label =>
                                    Icons.edit_note_rounded,
                                },
                                size: 52,
                                onPressed: busy
                                    ? null
                                    : () => _act(switch (_mode) {
                                        NutritionCaptureMode.barcode =>
                                          widget.onManualCode,
                                        NutritionCaptureMode.food =>
                                          widget.onManualFood ??
                                              widget.onManualCode,
                                        NutritionCaptureMode.label =>
                                          widget.onManualLabel ??
                                              widget.onManualCode,
                                      }),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Minimalist processing overlay (Helpy emblem + spinner + "Procesando imagen…")
              if (widget.busyMessage != null)
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.78),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 72,
                            height: 72,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const SizedBox.square(
                                  dimension: 72,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.6,
                                    color: Colors.white,
                                    backgroundColor: Color(0x33FFFFFF),
                                  ),
                                ),
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: const Text(
                                    'H',
                                    style: TextStyle(
                                      color: Color(0xFF111113),
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Helpy está analizando tu imagen…',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.active = false,
    this.size = 44,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool active;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? Colors.white : Colors.black.withValues(alpha: 0.48),
      shape: CircleBorder(
        side: BorderSide(
          color: Colors.white.withValues(alpha: active ? 1 : 0.18),
        ),
      ),
      child: IconButton(
        tooltip: tooltip,
        style: IconButton.styleFrom(minimumSize: Size.square(size)),
        onPressed: onPressed,
        icon: Icon(
          icon,
          size: 21,
          color: active ? const Color(0xFF111113) : Colors.white,
        ),
      ),
    );
  }
}

class _CornerReticlePainter extends CustomPainter {
  const _CornerReticlePainter({
    required this.color,
    required this.cornerLength,
  });

  final Color color;
  final double cornerLength;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    const r = 16.0;
    final len = cornerLength;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, r)
        ..quadraticBezierTo(0, 0, r, 0)
        ..lineTo(len, 0),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, 0)
        ..lineTo(size.width - r, 0)
        ..quadraticBezierTo(size.width, 0, size.width, r)
        ..lineTo(size.width, len),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - len)
        ..lineTo(0, size.height - r)
        ..quadraticBezierTo(0, size.height, r, size.height)
        ..lineTo(len, size.height),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, size.height)
        ..lineTo(size.width - r, size.height)
        ..quadraticBezierTo(
          size.width,
          size.height,
          size.width,
          size.height - r,
        )
        ..lineTo(size.width, size.height - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerReticlePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.cornerLength != cornerLength;
}
