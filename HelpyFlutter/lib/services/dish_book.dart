import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

/// Receta estándar de un plato: gramos cocidos por porción de cada alimento
/// del catálogo.
class DishTemplate {
  const DishTemplate({
    required this.id,
    required this.name,
    required this.group,
    required this.aliases,
    required this.ingredients,
  });

  final String id;
  final String name;
  final String group;
  final List<String> aliases;
  final Map<String, double> ingredients;
}

/// Platos de `assets/nutrition_dishes.json`, compartidos con el Worker.
class DishBook {
  DishBook._();

  static List<DishTemplate> _dishes = const [];
  static Future<List<DishTemplate>>? _loading;

  /// Vacío hasta que termina [load]; `FoodSearchService.loadCatalog` lo espera.
  static List<DishTemplate> get dishes => _dishes;

  static Future<List<DishTemplate>> load() => _loading ??= _read();

  static Future<List<DishTemplate>> _read() async {
    try {
      final raw = await rootBundle.loadString('assets/nutrition_dishes.json');
      return _dishes = [
        for (final row
            in (jsonDecode(raw) as List).cast<Map<String, dynamic>>())
          DishTemplate(
            id: row['id'] as String,
            name: row['name'] as String,
            group: row['group'] as String,
            aliases: (row['aliases'] as List).cast<String>(),
            ingredients: {
              for (final item in (row['ingredients'] as Map).entries)
                item.key as String: (item.value as num).toDouble(),
            },
          ),
      ];
    } catch (_) {
      _loading = null;
      rethrow;
    }
  }
}
