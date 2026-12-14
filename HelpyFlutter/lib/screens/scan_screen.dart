import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/food_result.dart';
import '../services/food_search_service.dart';
import '../services/gemini_service.dart';
import '../services/label_reader.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'food_editor.dart';
import 'profile_screen.dart';

enum ScanEntryAction { hub, camera, gallery, barcode }

class ScanScreen extends StatefulWidget {
  const ScanScreen({
    super.key,
    required this.day,
    this.initialAction = ScanEntryAction.hub,
  });

  final DateTime day;
  final ScanEntryAction initialAction;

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
    if (widget.initialAction == ScanEntryAction.camera ||
        widget.initialAction == ScanEntryAction.gallery) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _photo(
          meal: true,
          direct: widget.initialAction == ScanEntryAction.camera
              ? ImageSource.camera
              : ImageSource.gallery,
        );
      });
    }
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

  Future<({ImageSource source, bool useAi})?> _askPhotoConsent({
    required bool canEstimate,
    ImageSource? fixedSource,
  }) => showModalBottomSheet<({ImageSource source, bool useAi})>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 6, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Analizar plato con IA',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: 'Cerrar',
                  onPressed: () => Navigator.pop(sheet),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              canEstimate
                  ? 'Si aceptas, se enviará una copia reducida de la foto para estimar ingredientes y gramos. Podrás revisar y corregir todo antes de guardar.'
                  : 'Elige de dónde tomar la imagen para adjuntarla en tu diario.',
              style: Theme.of(sheet).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            if (canEstimate && fixedSource != null) ...[
              FilledButton.icon(
                onPressed: () =>
                    Navigator.pop(sheet, (source: fixedSource, useAi: true)),
                icon: const Icon(Icons.auto_awesome_outlined),
                label: const Text('Continuar con IA'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () =>
                    Navigator.pop(sheet, (source: fixedSource, useAi: false)),
                icon: const Icon(Icons.photo_outlined),
                label: const Text('Usar foto sin IA'),
              ),
            ] else ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Tomar foto'),
                onTap: () => Navigator.pop(sheet, (
                  source: ImageSource.camera,
                  useAi: canEstimate,
                )),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Elegir de la galería'),
                onTap: () => Navigator.pop(sheet, (
                  source: ImageSource.gallery,
                  useAi: canEstimate,
                )),
              ),
              if (canEstimate)
                TextButton(
                  onPressed: () => Navigator.pop(sheet, (
                    source: ImageSource.camera,
                    useAi: false,
                  )),
                  child: const Text('Usar cámara sin IA'),
                ),
            ],
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.pop(sheet),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _photo({bool meal = false, ImageSource? direct}) async {
    final canEstimate = meal && GeminiService.instance.isConfigured;
    final ImageSource source;
    final bool useAi;

    if (canEstimate) {
      final decision = await _askPhotoConsent(
        canEstimate: true,
        fixedSource: direct,
      );
      if (!mounted || decision == null) return;
      source = decision.source;
      useAi = decision.useAi;
    } else if (direct != null) {
      source = direct;
      useAi = false;
    } else {
      final decision = await _askPhotoConsent(canEstimate: false);
      if (!mounted || decision == null) return;
      source = decision.source;
      useAi = false;
    }

    if (!mounted || _busy) return;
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
        maxWidth: useAi ? 960 : 1800,
        maxHeight: useAi ? 960 : 1800,
        imageQuality: useAi ? 72 : 90,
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
    if (useAi) {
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
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final focusBarcode = widget.initialAction == ScanEntryAction.barcode;
    final barcodeCard = AppCard(
      color: focusBarcode ? fill : surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.qr_code_scanner_rounded, color: accent),
              const SizedBox(width: 8),
              Expanded(child: Text('Código de barras', style: text.titleLarge)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Escanea un envase con la cámara o escribe su código EAN / UPC.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _busy ? null : _camera,
            icon: const Icon(Icons.qr_code_scanner_rounded),
            label: const Text('Abrir escáner'),
          ),
          const SizedBox(height: 12),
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
    );

    final photoCard = ValueListenableBuilder<int>(
      valueListenable: GeminiService.instance.configRevision,
      builder: (context, _, _) {
        final aiReady = GeminiService.instance.isConfigured;
        return AppCard(
          color: focusBarcode ? surface : fill,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.photo_camera_outlined, color: accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Foto de tu comida', style: text.titleLarge),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                aiReady
                    ? 'Captura tu plato para estimar ingredientes y confirmar tus macros.'
                    : 'Guarda una foto privada en tu dispositivo junto con tus valores.',
                style: text.bodyMedium,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _busy
                          ? null
                          : () =>
                                _photo(meal: true, direct: ImageSource.camera),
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
                        : () => _photo(meal: true, direct: ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(50),
                      backgroundColor: surface,
                      side: const BorderSide(color: line),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
              if (!aiReady) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _busy
                        ? null
                        : () => showPhotoAiConfigDialog(context),
                    icon: const Icon(Icons.auto_awesome_outlined, size: 17),
                    label: const Text('Conectar IA de fotos'),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Cámara y escáner')),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              if (focusBarcode) ...[
                barcodeCard,
                const SizedBox(height: 12),
                photoCard,
              ] else ...[
                photoCard,
                const SizedBox(height: 12),
                barcodeCard,
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _photo(),
                icon: const Icon(Icons.document_scanner_outlined),
                label: const Text('Leer etiqueta nutricional'),
              ),
              if (_pendingPhoto case final photo?) ...[
                const SizedBox(height: 12),
                AppCard(
                  padding: const EdgeInsets.all(10),
                  onTap: _busy ? null : () => _confirm(photo: photo),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          photo,
                          width: 54,
                          height: 54,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(child: Text('Registrar con esta foto')),
                      const Icon(Icons.arrow_forward_rounded, color: accent),
                    ],
                  ),
                ),
              ],
              if (_busy) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              if (_status case final status?)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: AppCard(
                      color: warningFill,
                      borderColor: line,
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        status,
                        style: const TextStyle(color: warning),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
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
    appBar: AppBar(
      title: const Text('Escanear código'),
      backgroundColor: forestDeep,
      foregroundColor: surface,
      actions: [
        IconButton(
          tooltip: 'Cambiar cámara',
          onPressed: _scanner.switchCamera,
          icon: const Icon(Icons.cameraswitch_outlined),
        ),
        IconButton(
          tooltip: 'Linterna',
          onPressed: _scanner.toggleTorch,
          icon: const Icon(Icons.flash_on_rounded),
        ),
      ],
    ),
    backgroundColor: Colors.black,
    body: Stack(
      children: [
        Positioned.fill(
          child: MobileScanner(
            controller: _scanner,
            onDetect: (capture) {
              if (_reported) return;
              for (final barcode in capture.barcodes) {
                final raw = barcode.rawValue ?? '';
                final code = barcode.format == BarcodeFormat.upcE
                    ? (normalizeRetailBarcode(raw, upce: true) ??
                          normalizeRetailBarcode(raw))
                    : normalizeRetailBarcode(raw);
                if (code == null) continue;
                _reported = true;
                HapticFeedback.mediumImpact();
                Navigator.pop(context, code);
                return;
              }
            },
            errorBuilder: (_, _) => const Center(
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
              widthFactor: .78,
              child: SizedBox(
                height: 146,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.fromBorderSide(
                      BorderSide(width: 2.5, color: lime),
                    ),
                    borderRadius: BorderRadius.all(Radius.circular(20)),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 40,
          child: IgnorePointer(
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: forestDeep.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Text(
                    'Centra el código de barras dentro del recuadro',
                    style: TextStyle(color: surface, fontSize: 13),
                    textAlign: TextAlign.center,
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
