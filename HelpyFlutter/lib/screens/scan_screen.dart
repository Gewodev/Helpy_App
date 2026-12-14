import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/food_result.dart';
import '../services/food_search_service.dart';
import '../services/gemini_service.dart';
import '../services/label_reader.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'food_editor.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, required this.day});
  final DateTime day;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _code = TextEditingController();
  final _picker = ImagePicker();
  bool _busy = false;
  String? _status;
  Uint8List? _pendingPhoto;

  @override
  void initState() {
    super.initState();
    _recoverImage();
  }

  Future<void> _recoverImage() async {
    try {
      final response = await _picker.retrieveLostData();
      final file = response.file ?? response.files?.firstOrNull;
      if (response.isEmpty || response.exception != null || file == null) {
        return;
      }
      final thumbnail = await _makeThumbnail(file);
      if (mounted && _pendingPhoto == null) {
        setState(() {
          _status = 'Recuperamos la última foto.';
          _pendingPhoto = thumbnail;
        });
      }
    } catch (_) {
      // Some platforms do not need to recover picker data.
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<FoodResult?> Function() lookup,
    String notFound, {
    Uint8List? photo,
  }) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      final food = await lookup();
      if (!mounted) return;
      if (food == null) {
        setState(() => _status = notFound);
      } else {
        await _confirm(food: food, photo: photo);
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _status = error is FormatException
              ? error.message
              : 'No pudimos completar la lectura. Inténtalo de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm({FoodResult? food, Uint8List? photo}) async {
    if (await openFoodEditor(context, widget.day, food: food, photo: photo) &&
        mounted) {
      Navigator.pop(context, true);
    }
  }

  Future<Uint8List> _makeThumbnail(XFile file) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(
      await file.readAsBytes(),
    );
    try {
      final codec = await ui.instantiateImageCodecWithSize(
        buffer,
        getTargetSize: (width, height) => width >= height && width > 192
            ? const ui.TargetImageSize(width: 192)
            : height > 192
            ? const ui.TargetImageSize(height: 192)
            : const ui.TargetImageSize(),
      );
      try {
        final image = (await codec.getNextFrame()).image;
        try {
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          if (png == null) {
            throw const FormatException('No pudimos preparar la foto.');
          }
          return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
        } finally {
          image.dispose();
        }
      } finally {
        codec.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }

  Future<void> _findCode([String? scanned]) async {
    final ean = normalizeRetailBarcode(_code.text);
    final upc = normalizeRetailBarcode(_code.text, upce: true);
    final code = scanned ?? ean ?? upc;
    if (code == null) {
      setState(() => _status = 'Verifica el código. Usa un EAN o UPC válido.');
      return;
    }
    await _run(
      () async {
        final catalog = FoodSearchService.instance;
        final result = await catalog.byBarcode(code);
        if (result != null || scanned != null || upc == null || upc == code) {
          return result;
        }
        return catalog.byBarcode(upc);
      },
      'No encontramos información completa para este código. Puedes fotografiar la etiqueta.',
    );
  }

  Future<void> _camera() async {
    final value = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const _BarcodeCamera()),
    );
    if (!mounted || value == null) return;
    _code.text = value;
    await _findCode(value);
  }

  Future<void> _photo({bool meal = false, ImageSource? direct}) async {
    final estimate = meal && GeminiService.instance.isConfigured;
    final source = !estimate && direct != null
        ? direct
        : await showModalBottomSheet<ImageSource>(
            context: context,
            builder: (sheet) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (estimate)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(24, 0, 24, 12),
                      child: Text(
                        'Se enviará una versión reducida de la foto al servicio de IA. Revisa la porción y los valores antes de guardar.',
                      ),
                    ),
                  ListTile(
                    leading: const Icon(Icons.photo_camera_outlined),
                    title: const Text('Tomar foto'),
                    onTap: () => Navigator.pop(sheet, ImageSource.camera),
                  ),
                  ListTile(
                    leading: const Icon(Icons.photo_library_outlined),
                    title: const Text('Elegir de la galería'),
                    onTap: () => Navigator.pop(sheet, ImageSource.gallery),
                  ),
                ],
              ),
            ),
          );
    if (!mounted || source == null || _busy) return;
    setState(() {
      _busy = true;
      _pendingPhoto = null;
      _status = null;
    });
    XFile? file;
    Uint8List? photo;
    try {
      file = await _picker.pickImage(
        source: source,
        maxWidth: estimate ? 960 : 1800,
        maxHeight: estimate ? 960 : 1800,
        imageQuality: estimate ? 72 : 90,
        requestFullMetadata: false,
      );
      if (file != null) photo = await _makeThumbnail(file);
    } catch (_) {
      if (mounted) {
        setState(() => _status = 'No se pudo abrir la cámara o galería.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    final image = file;
    if (!mounted || image == null || photo == null) return;
    setState(() => _pendingPhoto = photo);
    if (estimate) {
      await _run(
        () async {
          final bytes = await image.readAsBytes();
          final jpeg =
              bytes.length >= 3 &&
              bytes[0] == 0xff &&
              bytes[1] == 0xd8 &&
              bytes[2] == 0xff;
          const pngSig = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
          var png = bytes.length >= 8;
          for (var i = 0; i < 8 && png; i++) {
            png = bytes[i] == pngSig[i];
          }
          if (!jpeg && !png) {
            throw const FormatException('Elige una imagen JPG o PNG.');
          }
          return GeminiService.instance.analyzeFoodImage(
            bytes,
            jpeg ? 'image/jpeg' : 'image/png',
          );
        },
        'No se pudo estimar el plato. Puedes guardarlo con esta foto.',
        photo: photo,
      );
    } else if (!meal) {
      await _run(
        () => readFoodLabel(image.path),
        'No pudimos leer los valores por 100 g o 100 ml de la etiqueta.',
        photo: photo,
      );
    } else {
      await _confirm(photo: photo);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cámara y escáner')),
    body: SafeArea(
      top: false,
      child: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
          children: [
            AppCard(
              color: fill,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const PageTitle('Foto de tu comida'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _busy
                              ? null
                              : () => _photo(
                                  meal: true,
                                  direct: ImageSource.camera,
                                ),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: const Text(
                            'Tomar foto',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.outlined(
                        tooltip: 'Elegir de la galería',
                        onPressed: _busy
                            ? null
                            : () => _photo(
                                meal: true,
                                direct: ImageSource.gallery,
                              ),
                        icon: const Icon(Icons.photo_library_outlined),
                        style: IconButton.styleFrom(
                          minimumSize: const Size.square(52),
                          side: const BorderSide(color: line),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (GeminiService.instance.isConfigured)
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text(
                        'Puedes confirmar la estimación antes de guardar.',
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const PageTitle('Código de barras'),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _camera,
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    label: const Text('Abrir escáner'),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _busy ? null : (_) => _findCode(),
                    decoration: InputDecoration(
                      labelText: 'Escribir código',
                      suffixIcon: IconButton(
                        tooltip: 'Buscar código',
                        onPressed: _busy ? null : () => _findCode(),
                        icon: const Icon(Icons.arrow_forward_rounded),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _photo(),
              icon: const Icon(Icons.document_scanner_outlined),
              label: const Text('Leer etiqueta nutricional'),
            ),
            if (_pendingPhoto case final photo?) ...[
              const SizedBox(height: 12),
              ListTile(
                leading: Image.memory(
                  photo,
                  width: 52,
                  height: 52,
                  fit: BoxFit.cover,
                ),
                title: const Text('Registrar con esta foto'),
                trailing: const Icon(Icons.arrow_forward_rounded),
                onTap: _busy ? null : () => _confirm(photo: photo),
              ),
            ],
            if (_busy) const LinearProgressIndicator(),
            if (_status case final status?)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Semantics(liveRegion: true, child: Text(status)),
              ),
          ],
        ),
      ),
    ),
  );
}

class _BarcodeCamera extends StatefulWidget {
  const _BarcodeCamera();
  @override
  State<_BarcodeCamera> createState() => _BarcodeCameraState();
}

class _BarcodeCameraState extends State<_BarcodeCamera> {
  final _scanner = MobileScannerController(
    formats: [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
    ],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _reported = false;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Escanear código')),
    backgroundColor: Colors.black,
    body: Stack(
      children: [
        Positioned.fill(
          child: MobileScanner(
            controller: _scanner,
            onDetect: (capture) {
              if (_reported) return;
              for (final barcode in capture.barcodes) {
                final code = normalizeRetailBarcode(
                  barcode.rawValue ?? '',
                  upce: barcode.format == BarcodeFormat.upcE,
                );
                if (code == null) continue;
                _reported = true;
                Navigator.pop(context, code);
                return;
              }
            },
            errorBuilder: (_, error) => const Center(
              child: Padding(
                padding: EdgeInsets.all(22),
                child: Text(
                  'La cámara no está disponible. Vuelve para escribir el código.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
        const IgnorePointer(
          child: Center(
            child: FractionallySizedBox(
              widthFactor: .76,
              child: SizedBox(
                height: 132,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.fromBorderSide(
                      BorderSide(width: 2, color: Colors.white),
                    ),
                    borderRadius: BorderRadius.all(Radius.circular(18)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
