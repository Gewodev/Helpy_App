import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/food_log.dart';
import '../models/food_result.dart';
import '../services/connectivity_service.dart';
import '../services/food_rag_engine.dart';
import '../services/food_search_service.dart';
import '../services/gemini_service.dart';
import '../services/label_reader.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'food_editor.dart';
import 'nutrition_camera.dart';
import 'search_screen.dart';

Future<Uint8List> encodeFoodThumbnail(Uint8List bytes) =>
    _boundedFoodPng(bytes, 192);

Future<Uint8List> _boundedFoodPng(Uint8List bytes, int maximumSide) async {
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

/// Rotates decoded image bytes 90 degrees clockwise to help ML Kit decode
/// vertical barcodes on gallery photos shot sideways.
Future<Uint8List?> _rotate90Png(Uint8List bytes) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  try {
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    try {
      final w = descriptor.width;
      final h = descriptor.height;
      if (w < 60 || h < 60) return null;
      final longest = w > h ? w : h;
      const maxDim = 1600;
      final codec = await descriptor.instantiateCodec(
        targetWidth: longest > maxDim ? (w * maxDim / longest).round() : w,
        targetHeight: longest > maxDim ? (h * maxDim / longest).round() : h,
      );
      try {
        final image = (await codec.getNextFrame()).image;
        try {
          final cw = image.width.toDouble();
          final ch = image.height.toDouble();
          final recorder = ui.PictureRecorder();
          final canvas = ui.Canvas(recorder, Rect.fromLTWH(0, 0, ch, cw));
          canvas.translate(ch, 0);
          canvas.rotate(1.5707963267948966); // pi / 2
          canvas.drawImage(image, ui.Offset.zero, ui.Paint());
          final picture = recorder.endRecording();
          final rotated = await picture.toImage(ch.round(), cw.round());
          picture.dispose();
          try {
            final png = await rotated.toByteData(
              format: ui.ImageByteFormat.png,
            );
            return png?.buffer.asUint8List();
          } finally {
            rotated.dispose();
          }
        } finally {
          image.dispose();
        }
      } finally {
        codec.dispose();
      }
    } finally {
      descriptor.dispose();
    }
  } catch (_) {
    return null;
  } finally {
    buffer.dispose();
  }
}

bool _isGs1Mod10Valid(String digits) {
  if (!RegExp(r'^(?:\d{8}|\d{12}|\d{13}|\d{14})$').hasMatch(digits)) {
    return false;
  }
  var total = 0;
  final bodyLen = digits.length - 1;
  for (var i = bodyLen - 1, pos = 0; i >= 0; i--, pos++) {
    total += (digits.codeUnitAt(i) - 48) * (pos.isEven ? 3 : 1);
  }
  return ((10 - (total % 10)) % 10) == (digits.codeUnitAt(bodyLen) - 48);
}

String? _extractPrintedBarcodeFromOcr(String rawText) {
  final compact = rawText.replaceAll(RegExp(r'[\u00A0\s-]+'), ' ');
  final patterns = [
    RegExp(r'(?<!\d)(\d{13})(?!\d)'),
    RegExp(r'(?<!\d)(\d{12})(?!\d)'),
    RegExp(r'(?<!\d)(\d{1}\s?\d{6}\s?\d{6})(?!\d)'),
    RegExp(r'(?<!\d)(\d{8})(?!\d)'),
  ];
  for (final re in patterns) {
    for (final m in re.allMatches(compact)) {
      final candidate = (m.group(1) ?? '').replaceAll(RegExp(r'\D+'), '');
      if (_isGs1Mod10Valid(candidate)) return candidate;
    }
  }
  return null;
}

/// Crops the central square/rectangle (e.g. 72%) and re-encodes to PNG so small
/// barcodes photographed from farther away become readable for MLKit.
Future<Uint8List?> _centerCropPng(
  Uint8List bytes, {
  double ratio = 0.72,
}) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  try {
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    try {
      final w = descriptor.width;
      final h = descriptor.height;
      if (w < 120 || h < 120) return null;
      final longest = w > h ? w : h;
      final maxDim = 1800;
      final codec = await descriptor.instantiateCodec(
        targetWidth: longest > maxDim ? (w * maxDim / longest).round() : w,
        targetHeight: longest > maxDim ? (h * maxDim / longest).round() : h,
      );
      try {
        final image = (await codec.getNextFrame()).image;
        try {
          final cw = image.width.toDouble();
          final ch = image.height.toDouble();
          final cropW = cw * ratio;
          final cropH = ch * ratio;
          final src = Rect.fromLTWH(
            (cw - cropW) / 2,
            (ch - cropH) / 2,
            cropW,
            cropH,
          );
          final dst = Rect.fromLTWH(0, 0, cropW, cropH);
          final recorder = ui.PictureRecorder();
          final canvas = ui.Canvas(recorder, dst);
          canvas.drawImageRect(image, src, dst, ui.Paint());
          final picture = recorder.endRecording();
          final cropped = await picture.toImage(cropW.round(), cropH.round());
          picture.dispose();
          try {
            final png = await cropped.toByteData(
              format: ui.ImageByteFormat.png,
            );
            return png?.buffer.asUint8List(
              png.offsetInBytes,
              png.lengthInBytes,
            );
          } finally {
            cropped.dispose();
          }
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

/// Fast on-device lighting/contrast check (32x32 sample) before spending AI quota.
Future<({bool tooDark, bool lowContrast})> _assessPhotoQuality(
  Uint8List bytes,
) async {
  try {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      try {
        final codec = await descriptor.instantiateCodec(
          targetWidth: 32,
          targetHeight: 32,
        );
        try {
          final image = (await codec.getNextFrame()).image;
          try {
            final rgba = await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            );
            if (rgba == null) return (tooDark: false, lowContrast: false);
            final data = rgba.buffer.asUint8List(
              rgba.offsetInBytes,
              rgba.lengthInBytes,
            );
            var sum = 0.0;
            var sumSq = 0.0;
            final pixels = data.length ~/ 4;
            if (pixels == 0) return (tooDark: false, lowContrast: false);
            for (var i = 0; i < data.length; i += 4) {
              final luma =
                  0.2126 * data[i] +
                  0.7152 * data[i + 1] +
                  0.0722 * data[i + 2];
              sum += luma;
              sumSq += luma * luma;
            }
            final mean = sum / pixels;
            final variance = (sumSq / pixels) - (mean * mean);
            return (tooDark: mean < 28, lowContrast: variance < 110);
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
  } catch (_) {
    return (tooDark: false, lowContrast: false);
  }
}

enum ScanEntryAction { hub, camera, gallery, barcode, capture }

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
  String? _lastMissedBarcode;
  String? _busyMessage;
  String? _status;
  Uint8List? _pendingPhoto;

  static const _autoBarcodeFormats = [
    BarcodeFormat.ean13,
    BarcodeFormat.ean8,
    BarcodeFormat.upcA,
    BarcodeFormat.upcE,
    BarcodeFormat.code128,
    BarcodeFormat.code39,
    BarcodeFormat.code93,
    BarcodeFormat.itf14,
    BarcodeFormat.qrCode,
    BarcodeFormat.dataMatrix,
  ];

  static bool _isJpegBytes(Uint8List bytes) =>
      bytes.length >= 3 &&
      bytes[0] == 0xff &&
      bytes[1] == 0xd8 &&
      bytes[2] == 0xff;

  static bool _isPngBytes(Uint8List bytes) {
    const sig = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
    if (bytes.length < 8) return false;
    for (var i = 0; i < 8; i++) {
      if (bytes[i] != sig[i]) return false;
    }
    return true;
  }

  /// Prepares guaranteed upload-ready bytes (<= 1.45 MB JPEG for food, up to 1.9 MB / 1600px for labels).
  Future<({Uint8List bytes, String mime})> _normalizeForAi(
    Uint8List raw, {
    bool highDetail = false,
  }) async {
    final maxJpegBytes = highDetail ? 1900000 : 1450000;
    final maxPngBytes = highDetail ? 1800000 : 1200000;
    if (_isJpegBytes(raw) && raw.length <= maxJpegBytes) {
      return (bytes: raw, mime: 'image/jpeg');
    }
    if (_isPngBytes(raw) && raw.length <= maxPngBytes) {
      return (bytes: raw, mime: 'image/png');
    }
    final sides = highDetail
        ? const [1600, 1280, 1024, 800]
        : const [1280, 960, 768, 576];
    for (final side in sides) {
      final png = await _boundedFoodPng(raw, side);
      if (png.length <= maxPngBytes) {
        return (bytes: png, mime: 'image/png');
      }
    }
    final smallest = await _boundedFoodPng(raw, 480);
    return (bytes: smallest, mime: 'image/png');
  }

  Future<File?> _writeTempImage(Uint8List bytes, String ext) async {
    try {
      final file = File(
        '${Directory.systemTemp.path}/helpy_scan_${DateTime.now().microsecondsSinceEpoch}.$ext',
      );
      await file.writeAsBytes(bytes, flush: true);
      return file;
    } catch (_) {
      return null;
    }
  }

  String? _extractBarcode(BarcodeCapture? capture) {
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

  Future<void> _pickAndAutoDetectFromGallery() async {
    if (_busy) return;
    XFile? file;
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
        () => _status = denied
            ? 'Permite acceso a fotos para elegir imágenes de tu galería.'
            : 'No se pudo abrir la galería. Inténtalo de nuevo.',
      );
      return;
    } catch (_) {
      if (mounted) {
        setState(
          () => _status = 'No se pudo abrir la galería. Inténtalo de nuevo.',
        );
      }
      return;
    }
    if (!mounted || file == null) return;
    await _handleGalleryAutoDetect(file);
  }

  /// Unified gallery auto-detect: Barcode -> Nutrition Label (with serving prompt
  /// + OCR fallback) -> AI Food Vision RAG. Zero manual mode questions.
  Future<void> _handleGalleryAutoDetect(XFile file) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _busyMessage = 'Analizando imagen…';
      _status = null;
      _barcodeNotFound = false;
    });
    File? tempFile;
    try {
      final rawBytes = await file.readAsBytes();
      Uint8List? thumb;
      try {
        thumb = await encodeFoodThumbnail(rawBytes);
        if (mounted) setState(() => _pendingPhoto = thumb);
      } catch (_) {
        // Keep analysis running even if thumbnail decoding fails for exotic codecs.
      }

      final normalized = await _normalizeForAi(rawBytes);
      String scanPath = file.path;
      if (!kIsWeb) {
        final lowerPath = file.path.toLowerCase();
        final hasStandardExt =
            lowerPath.endsWith('.jpg') ||
            lowerPath.endsWith('.jpeg') ||
            lowerPath.endsWith('.png');
        final needsTempCopy =
            file.path.isEmpty ||
            !hasStandardExt ||
            (!_isJpegBytes(rawBytes) && !_isPngBytes(rawBytes));
        if (needsTempCopy) {
          tempFile = await _writeTempImage(
            normalized.bytes,
            normalized.mime == 'image/jpeg' ? 'jpg' : 'png',
          );
          if (tempFile != null) scanPath = tempFile.path;
        }
      }

      // Step A: 4-pass barcode / QR detection before OCR or food vision using
      // a dedicated temporary controller: 1) original full-res path, 2) 1800px PNG,
      // 3) 72% center crop, 4) 90°-rotated PNG.
      String? detectedCode;
      bool sawNonFoodQr = false;
      MobileScannerController? tempScanner;
      Future<bool> probePath(
        String path, {
        List<BarcodeFormat> formats = const [],
      }) async {
        try {
          final capture = tempScanner != null
              ? await tempScanner.analyzeImage(path, formats: formats)
              : await MobileScannerPlatform.instance.analyzeImage(
                  path,
                  formats: formats,
                );
          final code = _extractBarcode(capture);
          if (code != null) {
            detectedCode = code;
            return true;
          }
          if ((capture?.barcodes ?? const <Barcode>[]).any(
            (b) => (b.rawValue ?? '').trim().isNotEmpty,
          )) {
            sawNonFoodQr = true;
          }
        } catch (_) {}
        return false;
      }

      if (!kIsWeb) {
        try {
          tempScanner = MobileScannerController(
            autoStart: false,
            formats: _autoBarcodeFormats,
          );
        } catch (_) {}
        final candidatePaths = <String>{
          if (file.path.isNotEmpty) file.path,
          if (scanPath.isNotEmpty) scanPath,
        };
        File? highResFile;
        File? cropFile;
        File? rotFile;
        try {
          for (final path in candidatePaths) {
            if (await probePath(path, formats: _autoBarcodeFormats)) break;
          }
          if (detectedCode == null && !sawNonFoodQr) {
            final hiPng = await _boundedFoodPng(rawBytes, 1800);
            highResFile = await _writeTempImage(hiPng, 'png');
            if (highResFile != null) {
              await probePath(highResFile.path, formats: _autoBarcodeFormats);
              if (detectedCode == null && !sawNonFoodQr) {
                await probePath(highResFile.path);
              }
            }
          }
          if (detectedCode == null && !sawNonFoodQr) {
            final cropped = await _centerCropPng(rawBytes, ratio: 0.72);
            if (cropped != null) {
              cropFile = await _writeTempImage(cropped, 'png');
              if (cropFile != null) {
                await probePath(cropFile.path, formats: _autoBarcodeFormats);
                if (detectedCode == null && !sawNonFoodQr) {
                  await probePath(cropFile.path);
                }
              }
            }
          }
          if (detectedCode == null && !sawNonFoodQr) {
            final rotated = await _rotate90Png(rawBytes);
            if (rotated != null) {
              rotFile = await _writeTempImage(rotated, 'png');
              if (rotFile != null) {
                await probePath(rotFile.path, formats: _autoBarcodeFormats);
              }
            }
          }
        } catch (_) {
          // Non-fatal: continue gracefully to label / dish detection.
        } finally {
          for (final f in [highResFile, cropFile, rotFile]) {
            try {
              if (f != null && f.existsSync()) f.deleteSync();
            } catch (_) {}
          }
          try {
            await tempScanner?.dispose();
          } catch (_) {}
        }
      }
      if (!mounted) return;
      final foundCode = detectedCode;
      if (foundCode != null) {
        setState(() {
          _busy = false;
          _busyMessage = null;
        });
        _code.text = foundCode;
        await _findCode(foundCode);
        return;
      }
      if (sawNonFoodQr) {
        setState(() {
          _busy = false;
          _busyMessage = null;
          _status =
              'Detectamos un código QR que no corresponde a un producto alimenticio. Prueba con el código de barras del envase o una foto del plato.';
        });
        return;
      }

      // Step B: Try on-device nutrition label OCR (native only).
      LabelReadOutcome? outcome;
      var looksLikeLabel = false;
      if (!kIsWeb && scanPath.isNotEmpty) {
        try {
          final recognizer = TextRecognizer(
            script: TextRecognitionScript.latin,
          );
          try {
            final recognized = await recognizer.processImage(
              InputImage.fromFilePath(scanPath),
            );
            final ocrCode = _extractPrintedBarcodeFromOcr(recognized.text);
            if (ocrCode != null) {
              if (mounted) {
                setState(() {
                  _busy = false;
                  _busyMessage = null;
                });
                _code.text = ocrCode;
                await _findCode(ocrCode);
                return;
              }
            }
            final rawText = recognized.text.toLowerCase();
            outcome = parseFoodLabelDetailed(recognized.text);
            looksLikeLabel = RegExp(
              r'informacion nutricional|información nutricional|nutrition facts|por porcion|por porción|por 100\s*(?:g|ml)|carbohidratos|proteinas|proteínas|valor energetico|valor energético',
            ).hasMatch(rawText);
          } finally {
            await recognizer.close();
          }
        } catch (_) {}
      }
      if (!mounted) return;

      if (outcome != null) {
        setState(() {
          _busy = false;
          _busyMessage = null;
        });
        final resolved = await _resolveLabelOutcome(outcome);
        if (resolved != null && mounted) {
          if (_lastMissedBarcode != null) {
            unawaited(
              FoodSearchService.instance.saveScannedBarcodeProduct(
                _lastMissedBarcode!,
                resolved,
              ),
            );
            _lastMissedBarcode = null;
          }
          await _confirm(food: resolved, photo: thumb);
        }
        return;
      }

      var online = await ConnectivityService.instance.checkOnline();
      if (!online) {
        online = await ConnectivityService.instance.checkOnline(force: true);
      }
      if (looksLikeLabel && online && _gemini.isConfigured) {
        final labelNormalized = await _normalizeForAi(
          rawBytes,
          highDetail: true,
        );
        final aiLabel = await _gemini.analyzeLabelImage(
          labelNormalized.bytes,
          labelNormalized.mime,
          gtin13: _lastMissedBarcode,
        );
        if (!mounted) return;
        if (aiLabel != null) {
          if (_lastMissedBarcode != null) {
            unawaited(
              FoodSearchService.instance.saveScannedBarcodeProduct(
                _lastMissedBarcode!,
                aiLabel,
              ),
            );
            _lastMissedBarcode = null;
          }
          setState(() {
            _busy = false;
            _busyMessage = null;
          });
          await _confirm(food: aiLabel, photo: thumb);
          return;
        }
      }

      // Step C: Treat as a food photo and analyze via Gemini Vision RAG.
      if (!online) {
        setState(() {
          _status =
              'Sin conexión a internet. Conéctate para que Helpy analice fotos de comida.';
        });
        return;
      }
      if (!_gemini.isConfigured) {
        setState(() {
          _busy = false;
          _busyMessage = null;
        });
        await _confirm(photo: thumb);
        return;
      }
      if (mounted) {
        setState(() => _busyMessage = 'Helpy está analizando tu plato…');
      }
      final food = await _gemini.analyzeFoodImage(
        normalized.bytes,
        normalized.mime,
      );
      if (!mounted) return;
      if (food == null) {
        setState(
          () => _status =
              'No pudimos identificar el plato en esta imagen. Toca «Usar foto» para registrarlo manualmente.',
        );
      } else {
        setState(() {
          _busy = false;
          _busyMessage = null;
        });
        await _confirm(food: food, photo: thumb);
      }
    } on FormatException catch (e) {
      if (mounted) setState(() => _status = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _status =
              'No pudimos analizar esta imagen. Prueba con una toma más nítida.',
        );
      }
    } finally {
      if (tempFile != null) {
        unawaited(tempFile.delete().catchError((_) => tempFile!));
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _busyMessage = null;
        });
      }
    }
  }

  GeminiService get _gemini => widget.gemini ?? GeminiService.instance;

  @override
  void initState() {
    super.initState();
    _recoverImage();
    if (widget.initialAction == ScanEntryAction.camera) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _photo(meal: true, direct: ImageSource.camera);
      });
    } else if (widget.initialAction == ScanEntryAction.gallery) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _pickAndAutoDetectFromGallery();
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
      if (!mounted) return;
      if (!_busy) {
        try {
          await _handleGalleryAutoDetect(file);
          return;
        } catch (_) {
          // Fallback to attaching recovered thumbnail if auto-detect fails.
        }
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
    String busyMessage = 'Helpy está procesando…',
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
        final result = await catalog.byBarcode(code);
        if (result != null || scanned != null || upc == null || upc == code) {
          if (result == null) {
            _lastMissedBarcode = code;
          } else {
            _lastMissedBarcode = null;
          }
          return result;
        }
        final alt = await catalog.byBarcode(upc);
        _lastMissedBarcode = alt == null ? code : null;
        return alt;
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

  Future<void> _askForCode() async {
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (ctx, setDialog) {
          final c = HelpyTokens.of(ctx);
          final digits = _code.text.replaceAll(RegExp(r'\D+'), '');
          final len = digits.length;
          String helperText;
          Color helperColor = c.inkSoft;
          var valid = false;
          if (len == 0) {
            helperText = 'Ingresa 8, 12 o 13 dígitos (EAN-8, UPC-A o EAN-13).';
          } else if (len < 8) {
            helperText =
                'Te faltan ${8 - len} dígitos para EAN-8 o ${13 - len} para EAN-13.';
          } else if (len == 8 || len == 12 || len == 13 || len == 14) {
            final std = len == 8
                ? 'EAN-8'
                : len == 12
                ? 'UPC-A'
                : len == 13
                ? 'EAN-13'
                : 'GTIN-14';
            if (_isGs1Mod10Valid(digits)) {
              helperText = 'Código válido ($std).';
              helperColor = c.success;
              valid = true;
            } else {
              helperText =
                  'Dígito verificador inválido para $std. Revisa los números.';
              helperColor = c.danger;
            }
          } else if (len < 12) {
            helperText =
                'Te faltan ${12 - len} dígitos para UPC-A o ${13 - len} para EAN-13.';
          } else {
            helperText = '$len dígitos ingresados.';
          }
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: const Text('Escribir código de barras'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _code,
                  autofocus: true,
                  maxLength: 14,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: 'Código EAN / UPC',
                    counterText: '$len/13',
                    helperText: helperText,
                    helperMaxLines: 2,
                    helperStyle: TextStyle(
                      color: helperColor,
                      fontWeight: valid ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  onChanged: (_) => setDialog(() {}),
                  onSubmitted: (_) => Navigator.pop(dialog, true),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(dialog),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Cancelar'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: len >= 8
                            ? () => Navigator.pop(dialog, true)
                            : null,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Buscar código'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
    if (mounted && submitted == true) await _findCode();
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
                      'Analizar plato con Helpy',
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
                    ? 'Se enviará una copia reducida de tu foto para que Helpy estime ingredientes y porciones. Podrás revisar y ajustar todo antes de guardar.'
                    : 'Elige de dónde tomar la imagen para adjuntarla en tu diario.',
                style: Theme.of(sheet).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              if (canEstimate && fixedSource != null) ...[
                FilledButton.icon(
                  onPressed: () =>
                      Navigator.pop(sheet, (source: fixedSource, useAi: true)),
                  icon: const Icon(Icons.center_focus_strong_rounded),
                  label: const Text('Continuar'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () =>
                      Navigator.pop(sheet, (source: fixedSource, useAi: false)),
                  icon: const Icon(Icons.photo_outlined),
                  label: const Text('Solo guardar foto'),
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
                    child: const Text('Tomar foto sin analizar'),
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

  Future<void> _photo({
    bool meal = false,
    ImageSource? direct,
    XFile? captured,
  }) async {
    final canEstimate = meal && _gemini.isConfigured;
    final ImageSource source;
    final bool useAi;

    if (direct != null) {
      source = direct;
      useAi = canEstimate;
    } else {
      final decision = await _askPhotoConsent(canEstimate: canEstimate);
      if (!mounted || decision == null) return;
      source = decision.source;
      useAi = decision.useAi;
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
      file =
          captured ??
          await _picker.pickImage(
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
      final quality = await _assessPhotoQuality(photo);
      if (mounted && (quality.tooDark || quality.lowContrast)) {
        final proceed = await showHelpyConfirmDialog(
          context,
          title: 'Foto con poca luz o contraste',
          message: quality.tooDark
              ? 'La imagen se ve muy oscura. Para mayor precisión espacial te recomendamos repetirla con flash o mejor iluminación.'
              : 'La imagen tiene muy poco contraste o está cubierta. ¿Deseas analizarla de todas formas?',
          confirmLabel: 'Analizar igual',
          cancelLabel: 'Repetir foto',
          icon: Icons.light_mode_outlined,
        );
        if (!mounted || proceed != true) return;
      }
      await _run(
        () async {
          final bytes = await image.readAsBytes();
          final normalized = await _normalizeForAi(bytes);
          return _gemini.analyzeFoodImage(normalized.bytes, normalized.mime);
        },
        'No se pudo identificar el plato. Puedes registrarlo manualmente.',
        photo: photo,
        busyMessage: 'Helpy está analizando tu plato…',
      );
    } else if (!meal) {
      await _readLabelWithServingPrompt(image.path, photo: photo);
    } else if (widget.initialAction == ScanEntryAction.capture) {
      await _confirm(photo: photo);
    } else {
      LabelReadOutcome? outcome;
      try {
        outcome = await readFoodLabelDetailed(image.path);
      } catch (_) {
        outcome = null;
      }
      if (!mounted) return;
      if (outcome != null) {
        final resolved = await _resolveLabelOutcome(outcome);
        if (resolved != null && mounted) {
          await _confirm(food: resolved, photo: photo);
        }
      } else {
        await _confirm(photo: photo);
      }
    }
  }

  Future<void> _readLabelWithServingPrompt(
    String imagePath, {
    Uint8List? photo,
  }) async {
    setState(() {
      _busy = true;
      _busyMessage = 'Leyendo tabla nutricional…';
      _status = null;
    });
    LabelReadOutcome? outcome;
    try {
      outcome = await readFoodLabelDetailed(imagePath);
    } catch (_) {
      outcome = null;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _busyMessage = null;
    });
    if (outcome == null) {
      var online = await ConnectivityService.instance.checkOnline();
      if (!online) {
        online = await ConnectivityService.instance.checkOnline(force: true);
      }
      if (online && _gemini.isConfigured) {
        if (mounted) {
          setState(() {
            _busy = true;
            _busyMessage = 'Analizando etiqueta nutricional…';
          });
        }
        try {
          final bytes = await File(imagePath).readAsBytes();
          final normalized = await _normalizeForAi(bytes, highDetail: true);
          final aiLabel = await _gemini.analyzeLabelImage(
            normalized.bytes,
            normalized.mime,
            gtin13: _lastMissedBarcode,
          );
          if (!mounted) return;
          if (aiLabel != null) {
            if (_lastMissedBarcode != null) {
              unawaited(
                FoodSearchService.instance.saveScannedBarcodeProduct(
                  _lastMissedBarcode!,
                  aiLabel,
                ),
              );
              _lastMissedBarcode = null;
            }
            setState(() {
              _busy = false;
              _busyMessage = null;
            });
            await _confirm(food: aiLabel, photo: photo);
            return;
          }
        } catch (_) {
          // Fall through to clear manual-entry guidance below.
        } finally {
          if (mounted && _busy) {
            setState(() {
              _busy = false;
              _busyMessage = null;
            });
          }
        }
      }
      if (!mounted) return;
      setState(
        () => _status =
            'No pudimos leer la tabla nutricional. Puedes ingresarla manualmente.',
      );
      return;
    }
    final resolved = await _resolveLabelOutcome(outcome);
    if (resolved != null && mounted) {
      if (_lastMissedBarcode != null) {
        unawaited(
          FoodSearchService.instance.saveScannedBarcodeProduct(
            _lastMissedBarcode!,
            resolved,
          ),
        );
        _lastMissedBarcode = null;
      }
      await _confirm(food: resolved, photo: photo);
    }
  }

  Future<FoodResult?> _resolveLabelOutcome(LabelReadOutcome outcome) async {
    if (!outcome.needsServingPrompt) return outcome.food;
    final ctrl = TextEditingController(text: '100');
    final grams = await showDialog<double>(
      context: context,
      builder: (dialog) {
        final c = HelpyTokens.of(dialog);
        return AlertDialog(
          title: const Text('Tenemos una pregunta'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Leímos ${outcome.food.calories.round()} kcal (P ${outcome.food.protein.round()}g · C ${outcome.food.carbs.round()}g · G ${outcome.food.fat.round()}g), pero no detectamos si corresponde a 100 ${outcome.unit} o a una porción. ¿De cuánto es la medida?',
                style: Theme.of(
                  dialog,
                ).textTheme.bodySmall?.copyWith(color: c.inkSoft),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Tamaño de porción (${outcome.unit})',
                  hintText: 'Ej. 30, 50 o 100',
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final preset in const [30, 50, 100, 200])
                    ActionChip(
                      label: Text('$preset ${outcome.unit}'),
                      onPressed: () => Navigator.pop(dialog, preset.toDouble()),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final parsed = double.tryParse(
                  ctrl.text.trim().replaceAll(',', '.'),
                );
                if (parsed != null && parsed >= 5 && parsed <= 1000) {
                  Navigator.pop(dialog, parsed);
                }
              },
              child: const Text('Continuar'),
            ),
          ],
        );
      },
    );
    ctrl.dispose();
    if (grams == null || grams <= 0) return null;
    final scale = 100.0 / grams;
    return FoodResult(
      name: outcome.food.name,
      serving: '100 ${outcome.unit}',
      source: 'Etiqueta (porción ${grams.round()} ${outcome.unit})',
      calories: (outcome.food.calories * scale).clamp(0, 950),
      protein: (outcome.food.protein * scale).clamp(0, 100),
      carbs: (outcome.food.carbs * scale).clamp(0, 100),
      fat: (outcome.food.fat * scale).clamp(0, 100),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    if (widget.initialAction == ScanEntryAction.capture) {
      return Scaffold(
        backgroundColor: const Color(0xFF0A0A0B),
        body: NutritionCamera(
          onPhoto: (mode, source, file) => _photo(
            meal: mode == NutritionCaptureMode.food,
            direct: source,
            captured: file,
          ),
          onGalleryAutoDetect: _handleGalleryAutoDetect,
          onBarcode: _findCode,
          onManualCode: _askForCode,
          onManualFood: () async {
            if (mounted) Navigator.of(context).pop(false);
          },
          onManualLabel: () async {
            final navigator = Navigator.of(context);
            final saved = await openFoodEditor(context, widget.day);
            if (saved && mounted) navigator.pop(true);
          },
          onLabelFallback: _barcodeNotFound,
          status: _status,
          busyMessage: _busyMessage,
          onRecoveredPhoto: _pendingPhoto == null
              ? null
              : () => _confirm(photo: _pendingPhoto),
        ),
      );
    }
    final focusBarcode = widget.initialAction == ScanEntryAction.barcode;
    final barcodeCard = AppCard(
      color: focusBarcode ? c.tint : c.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.qr_code_scanner_rounded, color: c.accent),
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

    final aiReady = _gemini.isConfigured;
    final photoCard = AppCard(
      color: focusBarcode ? c.surface : c.tint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.photo_camera_outlined, color: c.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Foto de tu comida', style: text.titleLarge),
              ),
              PillBadge(
                label: aiReady ? 'Helpy Visión' : 'Modo local',
                background: aiReady ? c.lime : c.surface,
                foreground: aiReady ? c.onAccent : c.ink,
                borderColor: aiReady ? c.lime : c.border,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            aiReady
                ? 'Captura tu plato para que Helpy estime ingredientes y macros al instante.'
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
                      : () => _photo(meal: true, direct: ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Tomar foto', textAlign: TextAlign.center),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Elegir de la galería',
                onPressed: _busy ? null : _pickAndAutoDetectFromGallery,
                icon: const Icon(Icons.photo_library_outlined),
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(50),
                  backgroundColor: c.surface,
                  side: BorderSide(color: c.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final slot = widget.initialMealType == null
        ? null
        : mealSlotFor(widget.initialMealType!);
    final ragCard = AppCard(
      color: c.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.restaurant_menu_rounded, color: c.accent),
              const SizedBox(width: 8),
              Expanded(child: Text('Describir plato', style: text.titleLarge)),
              PillBadge(
                label: 'Sin conexión',
                background: c.tint,
                foreground: c.accent,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Escribe los ingredientes o porciones para estimar calorías y macros offline.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _prompt,
            maxLength: 160,
            textInputAction: TextInputAction.done,
            onSubmitted: _busy ? null : (_) => _estimatePrompt(),
            decoration: const InputDecoration(
              labelText: 'Ej. 2 huevos con pan y aguacate',
              counterText: '',
            ),
          ),
          const SizedBox(height: 10),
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
                  onPressed: _busy
                      ? null
                      : () {
                          _prompt.text = preset;
                          _estimatePrompt(preset);
                        },
                ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : () => _estimatePrompt(),
            icon: const Icon(Icons.calculate_outlined),
            label: const Text('Calcular porciones'),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cámara y escáner'),
        actions: [
          if (slot != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: PillBadge(
                label: slot.label,
                background: c.tint,
                foreground: c.accent,
              ),
            ),
        ],
      ),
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
                const SizedBox(height: 12),
                ragCard,
              ] else ...[
                photoCard,
                const SizedBox(height: 12),
                barcodeCard,
                const SizedBox(height: 12),
                ragCard,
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
                      Icon(Icons.arrow_forward_rounded, color: c.accent),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _busy
                        ? null
                        : () async {
                            final navigator = Navigator.of(context);
                            final saved = await navigator.push<bool>(
                              MaterialPageRoute(
                                builder: (_) => SearchScreen(
                                  day: widget.day,
                                  initialMealType: widget.initialMealType,
                                ),
                              ),
                            );
                            if (saved == true && mounted) {
                              navigator.pop(true);
                            }
                          },
                    icon: const Icon(Icons.search_rounded, size: 18),
                    label: const Text('Buscar plato para esta foto'),
                  ),
                ),
              ],
              if (_busy) ...[
                const SizedBox(height: 12),
                AppCard(
                  color: c.tint,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_busyMessage case final msg?) ...[
                        Text(
                          msg,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: c.accent,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      const LinearProgressIndicator(),
                    ],
                  ),
                ),
              ],
              if (_status case final status?)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: AppCard(
                      color: c.warningFill,
                      borderColor: c.warning.withValues(alpha: 0.35),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(status, style: TextStyle(color: c.warning)),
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
                                          direct: ImageSource.camera,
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
                                          final nav = Navigator.of(context);
                                          final added = await nav.push<bool>(
                                            MaterialPageRoute(
                                              builder: (_) => SearchScreen(
                                                day: widget.day,
                                                initialMealType:
                                                    widget.initialMealType,
                                              ),
                                            ),
                                          );
                                          if (added == true && mounted) {
                                            nav.pop(true);
                                          }
                                        },
                                  icon: const Icon(
                                    Icons.search_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Buscar por nombre'),
                                ),
                              ],
                            ),
                          ] else if (_pendingPhoto != null) ...[
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _confirm(photo: _pendingPhoto),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: const Text(
                                'Registrar manualmente con foto',
                              ),
                            ),
                          ],
                        ],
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
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
      BarcodeFormat.code128,
      BarcodeFormat.code39,
      BarcodeFormat.code93,
      BarcodeFormat.itf14,
      BarcodeFormat.qrCode,
      BarcodeFormat.dataMatrix,
    ],
    cameraResolution: const Size(1920, 1080),
    detectionSpeed: DetectionSpeed.normal,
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
