import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/gemini_service.dart';
import '../models/food_result.dart';
import '../theme/app_colors.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  String _selectedTab = 'Comida';
  bool _isScanning = false;
  FoodResult? _result;
  double _portionSize = 1.0;

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, maxWidth: 1024);
    if (picked == null) return;

    setState(() {
      _isScanning = true;
      _result = null;
      _portionSize = 1.0;
    });

    try {
      final bytes = await picked.readAsBytes();
      final analysis = await GeminiService.instance.analyzeFoodImage(bytes);
      if (mounted) {
        setState(() {
          _result = analysis;
          _isScanning = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isScanning = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al analizar la imagen. Inténtalo de nuevo.'),
            backgroundColor: iosRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Dark Translucent Viewfinder Backdrop
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.4),
            ),
          ),

          // Central Scanning Target Zone
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Focused Frame with Brackets Custom Painter
                CustomPaint(
                  painter: _ScannerOverlayPainter(),
                  child: Container(
                    width: 280,
                    height: 280,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(24),
                    child: _isScanning
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CupertinoActivityIndicator(radius: 16, color: pureWhite),
                              SizedBox(height: 16),
                              Text(
                                'Analizando plato...',
                                style: TextStyle(color: pureWhite, fontWeight: FontWeight.bold, fontSize: 15),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          )
                        : Text(
                            _selectedTab == 'Comida'
                                ? 'Enfoca el plato para análisis IA'
                                : _selectedTab == 'Código'
                                    ? 'Centra el código de barras aquí'
                                    : _selectedTab == 'Etiqueta'
                                        ? 'Enfoca la información nutricional'
                                        : 'Selecciona imagen de galería',
                            style: TextStyle(color: pureWhite.withValues(alpha: 0.8), fontSize: 14, fontWeight: FontWeight.w500),
                            textAlign: TextAlign.center,
                          ),
                  ),
                ),
              ],
            ),
          ),

          // Top Navigation Bar
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(CupertinoIcons.xmark, color: Colors.white, size: 22),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black.withValues(alpha: 0.5),
                    shape: const CircleBorder(),
                  ),
                ),
                const Text(
                  'Escáner Inteligente',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(width: 48), // Balancing spacer
              ],
            ),
          ),

          // Bottom Controls & Tab Selector (if not displaying results)
          if (_result == null)
            Positioned(
              bottom: 40,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  // Tab Selector
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        children: [
                          _scanOption('Comida', CupertinoIcons.sparkles, _selectedTab == 'Comida'),
                          _scanOption('Código', CupertinoIcons.barcode_viewfinder, _selectedTab == 'Código'),
                          _scanOption('Etiqueta', CupertinoIcons.doc_text_viewfinder, _selectedTab == 'Etiqueta'),
                          _scanOption('Galería', CupertinoIcons.photo, _selectedTab == 'Galería'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Circular Trigger Button
                  GestureDetector(
                    onTap: () {
                      if (_selectedTab == 'Galería') {
                        _pickImage(ImageSource.gallery);
                      } else {
                        _pickImage(ImageSource.camera);
                      }
                    },
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                      ),
                      padding: const EdgeInsets.all(6),
                      child: Container(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                        child: _isScanning
                            ? const Center(
                                child: CupertinoActivityIndicator(color: Colors.black),
                              )
                            : Icon(
                                _selectedTab == 'Galería' ? CupertinoIcons.photo : CupertinoIcons.camera_fill,
                                color: Colors.black,
                                size: 28,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Slide-up results overlay panel
          if (_result != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildResultsPanel(),
            ),
        ],
      ),
    );
  }

  Widget _scanOption(String label, IconData icon, bool selected) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTab = label;
            _result = null;
          });
          if (label == 'Galería') {
            _pickImage(ImageSource.gallery);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: selected ? Colors.black : Colors.white.withValues(alpha: 0.8),
                size: 20,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: selected ? Colors.black : Colors.white.withValues(alpha: 0.8),
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultsPanel() {
    final f = _result!;
    final baseCals = f.calories;
    final baseP = f.protein;
    final baseC = f.carbs;
    final baseF = f.fat;

    final currentCals = (baseCals * _portionSize).toInt();
    final currentP = (baseP * _portionSize).toInt();
    final currentC = (baseC * _portionSize).toInt();
    final currentF = (baseF * _portionSize).toInt();

    return Container(
      decoration: const BoxDecoration(
        color: iosBgLight,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).padding.bottom + 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(CupertinoIcons.sparkles, color: iosBlue, size: 20),
                  SizedBox(width: 6),
                  Text(
                    'Análisis completado',
                    style: TextStyle(color: iosBlue, fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => setState(() => _result = null),
                child: const Icon(CupertinoIcons.clear_circled_solid, color: mediumGray, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            f.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: darkText, letterSpacing: -0.5),
          ),
          const SizedBox(height: 16),

          // Macros Summary Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _resultPill('Calorías', '$currentCals', 'kcal', colorCalories),
              _resultPill('Proteínas', '${currentP}g', 'P', macroProtein),
              _resultPill('Carbs', '${currentC}g', 'C', macroCarbs),
              _resultPill('Grasas', '${currentF}g', 'G', macroFat),
            ],
          ),
          const SizedBox(height: 20),

          // Portion Picker Card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: iosCardLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Ajustar Porciones',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: darkText),
                ),
                Row(
                  children: [
                    GestureDetector(
                      onTap: _portionSize > 0.5 ? () => setState(() => _portionSize -= 0.5) : null,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: _portionSize > 0.5 ? lightGraySurface : lightGraySurface.withValues(alpha: 0.3),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          CupertinoIcons.minus,
                          color: _portionSize > 0.5 ? darkText : mediumGray,
                          size: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _portionSize.toStringAsFixed(1),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: darkText),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => setState(() => _portionSize += 0.5),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: lightGraySurface,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          CupertinoIcons.add,
                          color: darkText,
                          size: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: OutlinedButton(
                    onPressed: () => setState(() => _result = null),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: darkText,
                      side: BorderSide(color: pureBlack.withValues(alpha: 0.1)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      backgroundColor: iosCardLight,
                    ),
                    child: const Text('Descartar', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      context.read<AppProvider>().addFood(f.name, currentCals, currentP, currentC, currentF);
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('"${f.name}" agregado al registro'),
                          backgroundColor: iosGreen,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: iosBlue,
                      foregroundColor: pureWhite,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Agregar', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _resultPill(String label, String value, String unit, Color color) {
    return Container(
      width: 78,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: iosCardLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: secondaryDarkText, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = iosBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    const radius = 24.0;
    const lineLength = 32.0;

    final path = Path();
    
    // Top-Left corner
    path.moveTo(0, lineLength);
    path.lineTo(0, radius);
    path.arcToPoint(const Offset(radius, 0), radius: const Radius.circular(radius));
    path.lineTo(lineLength, 0);

    // Top-Right corner
    path.moveTo(size.width - lineLength, 0);
    path.lineTo(size.width - radius, 0);
    path.arcToPoint(Offset(size.width, radius), radius: const Radius.circular(radius));
    path.lineTo(size.width, lineLength);

    // Bottom-Right corner
    path.moveTo(size.width, size.height - lineLength);
    path.lineTo(size.width, size.height - radius);
    path.arcToPoint(Offset(size.width - radius, size.height), radius: const Radius.circular(radius));
    path.lineTo(size.width - lineLength, size.height);

    // Bottom-Left corner
    path.moveTo(lineLength, size.height);
    path.lineTo(radius, size.height);
    path.arcToPoint(Offset(0, size.height - radius), radius: const Radius.circular(radius));
    path.lineTo(0, size.height - lineLength);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
