import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/food_result.dart';
import '../services/food_search_service.dart';
import '../services/gemini_service.dart';
import '../services/label_reader.dart';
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

  @override
  void initState() {
    super.initState();
    _recoverImage();
  }

  Future<void> _recoverImage() async {
    try {
      final response = await _picker.retrieveLostData();
      final file = response.files?.firstOrNull;
      if (mounted && file != null) {
        await _run(
          () => readFoodLabel(file.path),
          'No pudimos leer la etiqueta. Puedes capturarla otra vez o registrar el producto manualmente.',
        );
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
    String notFound,
  ) async {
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
      } else if (await openFoodEditor(context, widget.day, food) && mounted) {
        Navigator.pop(context, true);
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

  Future<void> _photo({bool estimate = false}) async {
    final source = await showModalBottomSheet<ImageSource>(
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
    setState(() => _busy = true);
    XFile? file;
    try {
      file = await _picker.pickImage(
        source: source,
        maxWidth: estimate ? 960 : 1800,
        maxHeight: estimate ? 960 : 1800,
        imageQuality: estimate ? 72 : 90,
        requestFullMetadata: false,
      );
    } catch (_) {
      if (mounted) {
        setState(() => _status = 'No se pudo abrir la cámara o galería.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    final image = file;
    if (!mounted || image == null) return;
    if (estimate) {
      await _run(
        () async {
          final bytes = await image.readAsBytes();
          final jpeg = bytes.length > 2 && bytes[0] == 0xff && bytes[1] == 0xd8;
          final png = bytes.length > 8 && bytes[0] == 0x89 && bytes[1] == 0x50;
          if (!jpeg && !png) {
            throw const FormatException('Elige una imagen JPG o PNG.');
          }
          return GeminiService.instance.analyzeFoodImage(
            bytes,
            jpeg ? 'image/jpeg' : 'image/png',
          );
        },
        'No se pudo estimar el plato. Puedes ingresar los alimentos manualmente.',
      );
    } else {
      await _run(
        () => readFoodLabel(image.path),
        'No pudimos leer una tabla completa. Usa una etiqueta con valores por 100 g o 100 ml, o ingresa los datos.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Escanear alimento')),
    body: SafeArea(
      top: false,
      child: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const PageTitle(
                    'Código de barras',
                    subtitle: 'Busca el producto en Open Food Facts.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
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
            if (GeminiService.instance.isConfigured) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _photo(estimate: true),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Estimar plato con IA'),
              ),
            ],
            const SizedBox(height: 12),
            TextButton(
              onPressed: _busy
                  ? null
                  : () async {
                      if (await openFoodEditor(context, widget.day) &&
                          context.mounted) {
                        Navigator.pop(context, true);
                      }
                    },
              child: const Text('Ingresar manualmente'),
            ),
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
