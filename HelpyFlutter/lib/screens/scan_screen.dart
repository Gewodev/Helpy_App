import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../models/food_log.dart';
import '../models/food_result.dart';
import '../providers/auth_provider.dart';
import '../services/food_rag_engine.dart';
import '../services/food_search_service.dart';
import '../services/gemini_service.dart';
import '../services/label_reader.dart';
import '../services/supabase_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'food_editor.dart';
import 'search_screen.dart';

enum _CaptureMode { food, barcode, label }

Future<Uint8List> encodeFoodThumbnail(Uint8List bytes) async {
  const maximumSide = 192;
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  try {
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    try {
      final width = descriptor.width;
      final height = descriptor.height;
      final longest = width > height ? width : height;
      final codec = await descriptor.instantiateCodec(
        targetWidth: longest > maximumSide
            ? (width * maximumSide / longest).round().clamp(1, maximumSide)
            : width,
        targetHeight: longest > maximumSide
            ? (height * maximumSide / longest).round().clamp(1, maximumSide)
            : height,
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
      descriptor.dispose();
    }
  } finally {
    buffer.dispose();
  }
}

enum ScanEntryAction { hub, camera, gallery, barcode }

class ScanScreen extends StatefulWidget {
  const ScanScreen({
    super.key,
    required this.day,
    this.initialAction = ScanEntryAction.hub,
    this.gemini,
    this.initialMealType,
  });

  final DateTime day;
  final ScanEntryAction initialAction;
  final GeminiService? gemini;
  final String? initialMealType;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _code = TextEditingController();
  final _prompt = TextEditingController();
  final _picker = ImagePicker();
  bool _busy = false;
  bool _barcodeNotFound = false;
  String? _lastMissedGtin13;
  String? _lastPrefillName;
  String? _lastPrefillBrand;
  String? _busyMessage;
  String? _status;
  Uint8List? _pendingPhoto;
  late _CaptureMode _mode = widget.initialAction == ScanEntryAction.barcode
      ? _CaptureMode.barcode
      : _CaptureMode.food;

  GeminiService get _gemini => widget.gemini ?? GeminiService.instance;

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
      final thumbnail = await encodeFoodThumbnail(await file.readAsBytes());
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
    _prompt.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<FoodResult?> Function() lookup,
    String notFound, {
    Uint8List? photo,
    String busyMessage = 'Procesando…',
    bool offerLabelOcrOnMiss = false,
  }) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _busyMessage = busyMessage;
      _status = null;
      _barcodeNotFound = false;
    });
    try {
      final food = await lookup();
      if (!mounted) return;
      if (food == null) {
        setState(() {
          _status = notFound;
          _barcodeNotFound = offerLabelOcrOnMiss;
        });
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
      if (mounted) {
        setState(() {
          _busy = false;
          _busyMessage = null;
        });
      }
    }
  }

  Future<void> _confirm({
    FoodResult? food,
    String? initialName,
    Uint8List? photo,
  }) async {
    if (await openFoodEditor(
          context,
          widget.day,
          food: food,
          initialName: initialName,
          photo: photo,
          initialMealType: widget.initialMealType,
        ) &&
        mounted) {
      Navigator.pop(context, true);
    }
  }

  Future<void> _estimatePrompt([String? rawPrompt]) async {
    if (_busy) return;
    final text = (rawPrompt ?? _prompt.text).trim();
    if (text.length < 2) {
      setState(() => _status = 'Describe tu plato o sus ingredientes.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _busyMessage = 'Analizando ingredientes en catálogo…';
      _status = null;
    });
    try {
      final estimate = await FoodRagEngine.instance.analyzePrompt(text);
      if (!mounted) return;
      await _confirm(
        food: estimate,
        initialName: estimate == null ? text : null,
        photo: _pendingPhoto,
      );
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyMessage = null;
        });
      }
    }
  }

  Future<void> _openLocalPlatePicker(Uint8List photo) async {
    final choice =
        await showModalBottomSheet<
          ({FoodResult? food, String? name, bool open})
        >(
          context: context,
          isScrollControlled: true,
          builder: (_) => _LocalPlatePickerSheet(photo: photo),
        );
    if (!mounted || choice == null || !choice.open) return;
    await _confirm(food: choice.food, initialName: choice.name, photo: photo);
  }

  Future<void> _findCode([String? scanned]) async {
    final ean = extractBarcodeFromScan(_code.text);
    final upc = normalizeRetailBarcode(_code.text, upce: true);
    final code = scanned ?? ean ?? upc;
    if (code == null) {
      setState(
        () =>
            _status = 'Verifica el código de barras. Usa un EAN o UPC válido.',
      );
      return;
    }
    await _run(
      () async {
        final catalog = FoodSearchService.instance;
        final outcome = await catalog.byBarcodeDetailed(code);
        if (outcome.food != null) {
          _lastMissedGtin13 = null;
          _lastPrefillName = null;
          _lastPrefillBrand = null;
          return outcome.food;
        }
        if (scanned == null && upc != null && upc != code) {
          final upcOutcome = await catalog.byBarcodeDetailed(upc);
          if (upcOutcome.food != null) {
            _lastMissedGtin13 = null;
            return upcOutcome.food;
          }
          _lastMissedGtin13 = upcOutcome.gtin13;
          _lastPrefillName = upcOutcome.prefillName;
          _lastPrefillBrand = upcOutcome.prefillBrand;
          return null;
        }
        _lastMissedGtin13 = outcome.gtin13;
        _lastPrefillName = outcome.prefillName;
        _lastPrefillBrand = outcome.prefillBrand;
        return null;
      },
      'No encontramos información completa para este código. Puedes fotografiar la tabla nutricional.',
      busyMessage: 'Consultando código de barras…',
      offerLabelOcrOnMiss: true,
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
  }) {
    final host = _gemini.configuredHost;
    return showModalBottomSheet<({ImageSource source, bool useAi})>(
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
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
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
                canEstimate && host != null
                    ? 'Si aceptas, se enviará una copia reducida de la foto a $host para estimar ingredientes y gramos. Podrás revisar y corregir todo antes de guardar.'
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
  }

  Future<void> _photo({bool meal = false, ImageSource? direct}) async {
    final canEstimate = meal && _gemini.isConfigured;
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
      _busyMessage = 'Preparando imagen…';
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
      if (file != null) {
        photo = await encodeFoodThumbnail(await file.readAsBytes());
      }
    } catch (_) {
      if (mounted) {
        setState(() => _status = 'No se pudo abrir la cámara o galería.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyMessage = null;
        });
      }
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
          return _gemini.analyzeFoodImage(
            bytes,
            jpeg ? 'image/jpeg' : 'image/png',
          );
        },
        'No se pudo estimar el plato. Puedes guardarlo con esta foto.',
        photo: photo,
        busyMessage: 'Analizando plato con IA…',
      );
    } else if (!meal) {
      await _run(
        () async {
          FoodResult? parsed;
          try {
            parsed = await readFoodLabel(image.path);
          } catch (_) {
            parsed = null;
          }
          if (parsed == null && _gemini.isConfigured) {
            try {
              final rawBytes = await image.readAsBytes();
              final isJpeg =
                  rawBytes.length >= 3 &&
                  rawBytes[0] == 0xff &&
                  rawBytes[1] == 0xd8 &&
                  rawBytes[2] == 0xff;
              const pngSig = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
              var isPng = rawBytes.length >= 8;
              for (var i = 0; i < 8 && isPng; i++) {
                isPng = rawBytes[i] == pngSig[i];
              }
              if (isJpeg || isPng) {
                parsed = await _gemini.analyzeLabelImage(
                  rawBytes,
                  isJpeg ? 'image/jpeg' : 'image/png',
                  gtin13: _lastMissedGtin13,
                );
              }
            } catch (_) {
              // Keep offline error message cleanly.
            }
          }
          if (parsed != null && _lastMissedGtin13 != null) {
            final gtin = _lastMissedGtin13!;
            final named =
                (parsed.name == 'Producto de la etiqueta' &&
                    _lastPrefillName != null &&
                    _lastPrefillName!.trim().isNotEmpty)
                ? FoodResult(
                    name: _lastPrefillName!.trim(),
                    brand: _lastPrefillBrand ?? parsed.brand,
                    serving: parsed.serving,
                    source: parsed.source,
                    description: parsed.description,
                    calories: parsed.calories,
                    protein: parsed.protein,
                    carbs: parsed.carbs,
                    fat: parsed.fat,
                  )
                : parsed;
            unawaited(FoodSearchService.instance.cacheResolvedFood(gtin, named));
            if (mounted) {
              AuthProvider? auth;
              try {
                auth = context.read<AuthProvider>();
              } catch (_) {}
              final supaSession = auth?.supabaseSession;
              if (supaSession != null) {
                unawaited(
                  SupabaseService.instance.submitScanToAdd(
                    supaSession,
                    gtin13: gtin,
                    canonicalName: named.name,
                    brandName: named.brand,
                    servingSize: named.serving,
                    baseUnit: named.serving?.toLowerCase().contains('ml') == true
                        ? 'ml'
                        : 'g',
                    energyKcal: named.calories,
                    proteinG: named.protein,
                    carbsG: named.carbs,
                    fatG: named.fat,
                  ),
                );
              }
            }
            _lastMissedGtin13 = null;
            _lastPrefillName = null;
            _lastPrefillBrand = null;
            return named;
          }
          return parsed;
        },
        'No pudimos leer los valores por 100 g o 100 ml de la etiqueta.',
        photo: photo,
        busyMessage: 'Leyendo etiqueta nutricional…',
      );
    } else {
      FoodResult? ocrMatch;
      try {
        ocrMatch = await readFoodLabel(image.path);
      } catch (_) {
        ocrMatch = null;
      }
      if (!mounted) return;
      if (ocrMatch != null) {
        await _confirm(food: ocrMatch, photo: photo);
      } else {
        await _openLocalPlatePicker(photo);
      }
    }
  }

  Future<void> _scanBarcodeFromGallery() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _busyMessage = 'Leyendo código de barras…';
      _status = null;
      _barcodeNotFound = false;
    });
    String? detected;
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked == null || !mounted) return;
      final scanner = MobileScannerController(autoStart: false);
      try {
        final capture = await scanner.analyzeImage(
          picked.path,
          formats: const [
            BarcodeFormat.ean13,
            BarcodeFormat.ean8,
            BarcodeFormat.upcA,
            BarcodeFormat.upcE,
            BarcodeFormat.code128,
          ],
        );
        for (final barcode in capture?.barcodes ?? const <Barcode>[]) {
          final raw = barcode.rawValue ?? '';
          final code = barcode.format == BarcodeFormat.upcE
              ? (extractBarcodeFromScan(raw, upce: true) ??
                    extractBarcodeFromScan(raw))
              : extractBarcodeFromScan(raw);
          if (code != null) {
            detected = code;
            break;
          }
        }
      } finally {
        await scanner.dispose();
      }
      if (detected == null && mounted) {
        setState(
          () => _status =
              'No se detectó ningún código de barras válido en la imagen.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _status = 'No se pudo leer esa imagen de la galería.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyMessage = null;
        });
      }
    }
    if (detected != null && mounted) {
      _code.text = detected;
      await _findCode(detected);
    }
  }

  Future<void> _triggerShutter() async {
    switch (_mode) {
      case _CaptureMode.food:
        await _photo(meal: true, direct: ImageSource.camera);
      case _CaptureMode.barcode:
        await _camera();
      case _CaptureMode.label:
        await _photo(meal: false, direct: ImageSource.camera);
    }
  }

  Future<void> _triggerGallery() async {
    switch (_mode) {
      case _CaptureMode.food:
        await _photo(meal: true, direct: ImageSource.gallery);
      case _CaptureMode.barcode:
        await _scanBarcodeFromGallery();
      case _CaptureMode.label:
        await _photo(meal: false, direct: ImageSource.gallery);
    }
  }

  void _openManualEntrySheet() {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            22,
            8,
            22,
            22 + MediaQuery.viewInsetsOf(sheet).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Entrada manual',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.pop(sheet),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Describir plato (catálogo local)', style: text.titleSmall),
                const SizedBox(height: 6),
                TextField(
                  controller: _prompt,
                  maxLength: 160,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) {
                    Navigator.pop(sheet);
                    _estimatePrompt();
                  },
                  decoration: const InputDecoration(
                    labelText: 'Ej. 2 huevos con pan y palta',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final preset in const [
                      'Ají de gallina',
                      'Lomo saltado',
                      '2 huevos con pan y palta',
                    ])
                      ActionChip(
                        label: Text(preset),
                        onPressed: () {
                          Navigator.pop(sheet);
                          _prompt.text = preset;
                          _estimatePrompt(preset);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(sheet);
                    _estimatePrompt();
                  },
                  icon: const Icon(Icons.calculate_outlined),
                  label: const Text('Calcular porciones'),
                ),
                const SizedBox(height: 16),
                Divider(height: 1, color: c.border),
                const SizedBox(height: 14),
                Text('Código de barras EAN / UPC', style: text.titleSmall),
                const SizedBox(height: 6),
                TextField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) {
                    Navigator.pop(sheet);
                    _findCode();
                  },
                  decoration: InputDecoration(
                    labelText: 'Escribir código',
                    suffixIcon: IconButton(
                      tooltip: 'Buscar código',
                      onPressed: () {
                        Navigator.pop(sheet);
                        _findCode();
                      },
                      icon: const Icon(Icons.arrow_forward_rounded),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const studioBg = Color(0xFF0B0D12);
    const studioCard = Color(0xFF181C26);
    const studioCardActive = Color(0xFFF6F7FA);
    final slot = widget.initialMealType == null
        ? null
        : mealSlotFor(widget.initialMealType!);
    final modeHint = switch (_mode) {
      _CaptureMode.food => 'Enfoca tu plato completo',
      _CaptureMode.barcode => 'Alinea el código de barras',
      _CaptureMode.label => 'Enfoca la tabla por 100 g o porción',
    };

    return Scaffold(
      backgroundColor: studioBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Volver',
                    onPressed: _busy ? null : () => Navigator.pop(context),
                    style: IconButton.styleFrom(
                      backgroundColor: studioCard,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.square(42),
                    ),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: studioCard,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.auto_awesome_rounded,
                                size: 15,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  slot != null
                                      ? slot.label
                                      : (_gemini.isConfigured
                                            ? 'IA nutricional'
                                            : 'Modo local'),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Escribir o describir plato',
                    onPressed: _busy ? null : _openManualEntrySheet,
                    style: IconButton.styleFrom(
                      backgroundColor: studioCard,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.square(42),
                    ),
                    icon: const Icon(Icons.edit_note_rounded, size: 21),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: SizedBox(
                            width: 248,
                            height: 248,
                            child: CustomPaint(
                              painter: const _CaptureFocusPainter(),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        switch (_mode) {
                                          _CaptureMode.food =>
                                            Icons.restaurant_rounded,
                                          _CaptureMode.barcode =>
                                            Icons.qr_code_scanner_rounded,
                                          _CaptureMode.label =>
                                            Icons.article_outlined,
                                        },
                                        size: 38,
                                        color: Colors.white70,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        modeHint,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (_mode == _CaptureMode.food &&
                                          _gemini.configuredHost != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          'Destino: ${_gemini.configuredHost} (con permiso)',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: Colors.white54,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (_pendingPhoto case final photo?) ...[
                          const SizedBox(height: 14),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: studioCard,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              children: [
                                ListTile(
                                  onTap: _busy
                                      ? null
                                      : () => _confirm(photo: photo),
                                  leading: ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Image.memory(
                                      photo,
                                      width: 48,
                                      height: 48,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  title: const Text(
                                    'Registrar con esta foto',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  trailing: const Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: TextButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : () async {
                                            final navigator = Navigator.of(
                                              context,
                                            );
                                            final saved = await navigator
                                                .push<bool>(
                                                  MaterialPageRoute(
                                                    builder: (_) =>
                                                        SearchScreen(
                                                          day: widget.day,
                                                          initialMealType:
                                                              widget
                                                                  .initialMealType,
                                                        ),
                                                  ),
                                                );
                                            if (saved == true && mounted) {
                                              navigator.pop(true);
                                            }
                                          },
                                    icon: const Icon(
                                      Icons.search_rounded,
                                      size: 17,
                                    ),
                                    label: const Text(
                                      'Buscar plato para esta foto',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (_busy) ...[
                          const SizedBox(height: 14),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: studioCard,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (_busyMessage case final msg?) ...[
                                    Text(
                                      msg,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  const LinearProgressIndicator(),
                                ],
                              ),
                            ),
                          ),
                        ],
                        if (_status case final status?)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Semantics(
                              liveRegion: true,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2B1E14),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFF59E0B),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        status,
                                        style: const TextStyle(
                                          color: Color(0xFFFCD34D),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      if (_barcodeNotFound) ...[
                                        const SizedBox(height: 10),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: [
                                            OutlinedButton.icon(
                                              onPressed: _busy
                                                  ? null
                                                  : () => _photo(
                                                      meal: false,
                                                      direct:
                                                          ImageSource.camera,
                                                    ),
                                              icon: const Icon(
                                                Icons.document_scanner_outlined,
                                                size: 18,
                                              ),
                                              label: const Text(
                                                'Fotografiar tabla nutricional (OCR)',
                                              ),
                                            ),
                                            TextButton.icon(
                                              onPressed: _busy
                                                  ? null
                                                  : () async {
                                                      final nav = Navigator.of(
                                                        context,
                                                      );
                                                      final added = await nav
                                                          .push<bool>(
                                                            MaterialPageRoute(
                                                              builder: (_) =>
                                                                  SearchScreen(
                                                                    day: widget
                                                                        .day,
                                                                    initialMealType:
                                                                        widget
                                                                            .initialMealType,
                                                                  ),
                                                            ),
                                                          );
                                                      if (added == true &&
                                                          mounted) {
                                                        nav.pop(true);
                                                      }
                                                    },
                                              icon: const Icon(
                                                Icons.search_rounded,
                                                size: 18,
                                              ),
                                              label: const Text(
                                                'Buscar por nombre',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ] else if (_pendingPhoto != null) ...[
                                        const SizedBox(height: 10),
                                        OutlinedButton.icon(
                                          onPressed: _busy
                                              ? null
                                              : () => _openLocalPlatePicker(
                                                  _pendingPhoto!,
                                                ),
                                          icon: const Icon(
                                            Icons.restaurant_menu_rounded,
                                            size: 18,
                                          ),
                                          label: const Text(
                                            'Elegir plato sin IA (local)',
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _StudioModeTile(
                      icon: Icons.center_focus_strong_rounded,
                      label: 'Foto a comida',
                      selected: _mode == _CaptureMode.food,
                      activeColor: studioCardActive,
                      idleColor: studioCard,
                      onTap: _busy
                          ? null
                          : () => setState(() => _mode = _CaptureMode.food),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StudioModeTile(
                      icon: Icons.qr_code_2_rounded,
                      label: 'Código de barras',
                      selected: _mode == _CaptureMode.barcode,
                      activeColor: studioCardActive,
                      idleColor: studioCard,
                      onTap: _busy
                          ? null
                          : () => setState(() => _mode = _CaptureMode.barcode),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StudioModeTile(
                      icon: Icons.article_outlined,
                      label: 'Tabla nutricional',
                      selected: _mode == _CaptureMode.label,
                      activeColor: studioCardActive,
                      idleColor: studioCard,
                      onTap: _busy
                          ? null
                          : () => setState(() => _mode = _CaptureMode.label),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StudioModeTile(
                      icon: Icons.photo_library_outlined,
                      label: 'Galería',
                      selected: false,
                      activeColor: studioCardActive,
                      idleColor: studioCard,
                      onTap: _busy ? null : _triggerGallery,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Escribir o describir',
                      onPressed: _busy ? null : _openManualEntrySheet,
                      style: IconButton.styleFrom(
                        backgroundColor: studioCard,
                        foregroundColor: Colors.white70,
                        minimumSize: const Size.square(44),
                      ),
                      icon: const Icon(Icons.keyboard_alt_outlined, size: 20),
                    ),
                    const SizedBox(width: 24),
                    Tooltip(
                      message: switch (_mode) {
                        _CaptureMode.food => 'Tomar foto a comida',
                        _CaptureMode.barcode => 'Abrir escáner',
                        _CaptureMode.label => 'Fotografiar tabla nutricional',
                      },
                      child: GestureDetector(
                        onTap: _busy ? null : _triggerShutter,
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white54,
                              width: 3,
                            ),
                          ),
                          padding: const EdgeInsets.all(5),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: _busy ? Colors.white38 : Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    IconButton(
                      tooltip: 'Elegir de la galería',
                      onPressed: _busy ? null : _triggerGallery,
                      style: IconButton.styleFrom(
                        backgroundColor: studioCard,
                        foregroundColor: Colors.white70,
                        minimumSize: const Size.square(44),
                      ),
                      icon: const Icon(Icons.photo_library_outlined, size: 20),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudioModeTile extends StatelessWidget {
  const _StudioModeTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.idleColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color activeColor;
  final Color idleColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? const Color(0xFF0F131A) : Colors.white;
    return Material(
      color: selected ? activeColor : idleColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: fg),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: fg,
                  fontSize: 10.5,
                  height: 1.15,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CaptureFocusPainter extends CustomPainter {
  const _CaptureFocusPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const corner = 26.0;
    const stroke = 3.0;
    final paint = Paint()
      ..color = Colors.white70
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, corner)
      ..lineTo(0, 0)
      ..lineTo(corner, 0)
      ..moveTo(w - corner, 0)
      ..lineTo(w, 0)
      ..lineTo(w, corner)
      ..moveTo(w, h - corner)
      ..lineTo(w, h)
      ..lineTo(w - corner, h)
      ..moveTo(corner, h)
      ..lineTo(0, h)
      ..lineTo(0, h - corner);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
      BarcodeFormat.code128,
    ],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final _picker = ImagePicker();
  bool _reported = false;
  bool _zoomed = false;
  bool _analyzingImage = false;
  double _scanProgress = 0.2;
  bool _movingDown = true;
  Timer? _scanTimer;

  @override
  void initState() {
    super.initState();
    _scanTimer = Timer.periodic(const Duration(milliseconds: 36), (_) {
      if (!mounted) return;
      setState(() {
        if (_movingDown) {
          _scanProgress += 0.025;
          if (_scanProgress >= 1.0) {
            _scanProgress = 1.0;
            _movingDown = false;
          }
        } else {
          _scanProgress -= 0.025;
          if (_scanProgress <= 0.0) {
            _scanProgress = 0.0;
            _movingDown = true;
          }
        }
      });
    });
  }

  @override
  void dispose() {
    _scanTimer?.cancel();
    _scanner.dispose();
    super.dispose();
  }

  Future<void> _toggleZoom() async {
    final next = !_zoomed;
    try {
      await _scanner.setZoomScale(next ? 0.5 : 0.0);
    } catch (_) {
      // Ignore camera devices without zoom support.
    }
    if (mounted) setState(() => _zoomed = next);
  }

  Future<void> _pickBarcodeFromGallery() async {
    if (_reported || _analyzingImage) return;
    setState(() => _analyzingImage = true);
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked == null || !mounted || _reported) return;
      final capture = await _scanner.analyzeImage(
        picked.path,
        formats: const [
          BarcodeFormat.ean13,
          BarcodeFormat.ean8,
          BarcodeFormat.upcA,
          BarcodeFormat.upcE,
          BarcodeFormat.code128,
        ],
      );
      if (!mounted || _reported) return;
      for (final barcode in capture?.barcodes ?? const <Barcode>[]) {
        final raw = barcode.rawValue ?? '';
        final code = barcode.format == BarcodeFormat.upcE
            ? (extractBarcodeFromScan(raw, upce: true) ??
                  extractBarcodeFromScan(raw))
            : extractBarcodeFromScan(raw);
        if (code == null) continue;
        _reported = true;
        HapticFeedback.mediumImpact();
        Navigator.pop(context, code);
        return;
      }
      showToast(
        context,
        'No se detectó ningún código de barras válido en la imagen.',
        error: true,
      );
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          'No pudimos leer esa imagen desde tu galería.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _analyzingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    const cameraBg = Color(0xFF0A0A0C);
    const cameraInk = Color(0xFFF5F5F7);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Escanear código'),
        backgroundColor: cameraBg,
        foregroundColor: cameraInk,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        actions: [
          IconButton(
            tooltip: 'Elegir foto de código de barras',
            onPressed: _analyzingImage ? null : _pickBarcodeFromGallery,
            icon: const Icon(Icons.photo_library_outlined),
          ),
          TextButton(
            onPressed: _toggleZoom,
            style: TextButton.styleFrom(foregroundColor: cameraInk),
            child: Text(
              _zoomed ? '2×' : '1×',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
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
      body: LayoutBuilder(
        builder: (context, constraints) {
          final boxW = constraints.maxWidth * 0.78;
          const boxH = 156.0;
          final scanRect = Rect.fromCenter(
            center: Offset(constraints.maxWidth / 2, constraints.maxHeight / 2),
            width: boxW,
            height: boxH,
          );
          return Stack(
            children: [
              Positioned.fill(
                child: MobileScanner(
                  controller: _scanner,
                  scanWindow: scanRect,
                  onDetect: (capture) {
                    if (_reported) return;
                    for (final barcode in capture.barcodes) {
                      final raw = barcode.rawValue ?? '';
                      final code = barcode.format == BarcodeFormat.upcE
                          ? (extractBarcodeFromScan(raw, upce: true) ??
                                extractBarcodeFromScan(raw))
                          : extractBarcodeFromScan(raw);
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
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _ScannerViewfinderPainter(
                      tokens: c,
                      scanProgress: _scanProgress,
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
                        color: cameraBg.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Text(
                          'Centra el código de barras dentro del recuadro',
                          style: TextStyle(color: cameraInk, fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                      ),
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

class _ScannerViewfinderPainter extends CustomPainter {
  const _ScannerViewfinderPainter({
    required this.tokens,
    required this.scanProgress,
  });

  final HelpyTokens tokens;
  final double scanProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * 0.78;
    const h = 156.0;
    final box = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: w,
      height: h,
    );
    final rbox = RRect.fromRectAndRadius(box, const Radius.circular(20));

    final mask = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(rbox)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      mask,
      Paint()..color = const Color(0xFF0A0A0C).withValues(alpha: 0.58),
    );

    canvas.drawRRect(
      rbox,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final scanY = box.top + 14 + (box.height - 28) * scanProgress;
    canvas.drawLine(
      Offset(box.left + 16, scanY),
      Offset(box.right - 16, scanY),
      Paint()
        ..color = tokens.lime.withValues(alpha: 0.85)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    const c = 26.0;
    const r = 18.0;
    final p = Paint()
      ..color = tokens.lime
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    final corners = Path()
      ..moveTo(box.left, box.top + c)
      ..lineTo(box.left, box.top + r)
      ..quadraticBezierTo(box.left, box.top, box.left + r, box.top)
      ..lineTo(box.left + c, box.top)
      ..moveTo(box.right - c, box.top)
      ..lineTo(box.right - r, box.top)
      ..quadraticBezierTo(box.right, box.top, box.right, box.top + r)
      ..lineTo(box.right, box.top + c)
      ..moveTo(box.right, box.bottom - c)
      ..lineTo(box.right, box.bottom - r)
      ..quadraticBezierTo(box.right, box.bottom, box.right - r, box.bottom)
      ..lineTo(box.right - c, box.bottom)
      ..moveTo(box.left + c, box.bottom)
      ..lineTo(box.left + r, box.bottom)
      ..quadraticBezierTo(box.left, box.bottom, box.left, box.bottom - r)
      ..lineTo(box.left, box.bottom - c);
    canvas.drawPath(corners, p);
  }

  @override
  bool shouldRepaint(covariant _ScannerViewfinderPainter oldDelegate) =>
      oldDelegate.tokens != tokens || oldDelegate.scanProgress != scanProgress;
}

class _LocalPlatePickerSheet extends StatefulWidget {
  const _LocalPlatePickerSheet({required this.photo});

  final Uint8List photo;

  @override
  State<_LocalPlatePickerSheet> createState() => _LocalPlatePickerSheetState();
}

class _LocalPlatePickerSheetState extends State<_LocalPlatePickerSheet> {
  final _controller = TextEditingController();
  List<FoodResult> _dishes = const [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await FoodRagEngine.instance.suggestDishes();
    if (mounted) setState(() => _dishes = items.take(8).toList());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _calculate() async {
    final query = _controller.text.trim();
    if (query.isEmpty || _loading) return;
    setState(() => _loading = true);
    final result = await FoodRagEngine.instance.analyzePrompt(query);
    if (!mounted) return;
    setState(() => _loading = false);
    Navigator.pop(context, (
      food: result,
      name: result == null ? query : null,
      open: true,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.memory(
                      widget.photo,
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Foto lista para registrar',
                          style: text.titleLarge,
                        ),
                        Text(
                          'Describe el plato o elige una referencia local sin enviar tu imagen.',
                          style: text.bodyMedium?.copyWith(color: c.inkSoft),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      maxLength: 160,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _calculate(),
                      decoration: const InputDecoration(
                        labelText: 'Ej. Pollo con arroz y aguacate',
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _loading ? null : _calculate,
                    child: const Text('Calcular'),
                  ),
                ],
              ),
              if (_dishes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Platos rápidos (offline)', style: text.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final dish in _dishes)
                      ActionChip(
                        label: Text(
                          '${dish.name} · ${dish.calories.round()} kcal',
                        ),
                        onPressed: () => Navigator.pop(context, (
                          food: dish,
                          name: null,
                          open: true,
                        )),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(context, (
                  food: null,
                  name: null,
                  open: true,
                )),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Ingresar valores manualmente'),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
