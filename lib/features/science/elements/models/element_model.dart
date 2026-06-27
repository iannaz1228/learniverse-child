import 'package:flutter/material.dart';

class ElementModel {
  const ElementModel({
    required this.number,
    required this.symbol,
    required this.name,
    required this.mass,
    required this.category,
    required this.phase,
    required this.xpos,
    required this.ypos,
    required this.shells,
  });

  final int number;
  final String symbol;
  final String name;
  final double mass;
  final String category;
  final String phase;
  final int xpos;
  final int ypos;
  final List<int> shells;

  factory ElementModel.fromJson(Map<String, dynamic> j) => ElementModel(
        number: j['n'] as int,
        symbol: j['sym'] as String,
        name: j['name'] as String,
        mass: (j['mass'] as num).toDouble(),
        category: j['cat'] as String,
        phase: j['phase'] as String,
        xpos: j['x'] as int,
        ypos: j['y'] as int,
        shells: List<int>.from(j['shells'] as List),
      );

  // ── Category color ─────────────────────────────────────────────────────────

  static const _categoryColors = <String, Color>{
    'alkali metal':          Color(0xFFEF4444),
    'alkaline earth metal':  Color(0xFFF97316),
    'transition metal':      Color(0xFF3B82F6),
    'post-transition metal': Color(0xFF06B6D4),
    'metalloid':             Color(0xFF8B5CF6),
    'nonmetal':              Color(0xFF22C55E),
    'halogen':               Color(0xFFEAB308),
    'noble gas':             Color(0xFFEC4899),
    'lanthanide':            Color(0xFF14B8A6),
    'actinide':              Color(0xFFA855F7),
    'unknown':               Color(0xFF9CA3AF),
  };

  Color get color => _categoryColors[category] ?? const Color(0xFF9CA3AF);

  String get categoryLabel {
    if (category.isEmpty) return 'Unknown';
    return category[0].toUpperCase() + category.substring(1);
  }

  // ── Fun facts (hardcoded for famous elements) ──────────────────────────────

  String get funFact {
    switch (number) {
      case 1:  return 'The most common element in the universe — and it makes water!';
      case 2:  return 'Breathe it and your voice goes squeaky! Used in party balloons.';
      case 3:  return 'So light it floats on water! Used in phone batteries.';
      case 6:  return 'All living things are made of carbon — it\'s the element of life!';
      case 7:  return '78% of the air you breathe is nitrogen!';
      case 8:  return 'You need it to breathe and fire needs it to burn!';
      case 9:  return 'The most reactive element — it reacts with almost everything!';
      case 10: return 'Inside neon signs it glows bright red-orange!';
      case 11: return 'Sodium + Chlorine together make table salt!';
      case 12: return 'Your bones and muscles need magnesium to work properly.';
      case 13: return 'Used in soda cans and airplane wings — light and strong!';
      case 14: return 'Computer chips are made from silicon — your phone runs on it!';
      case 16: return 'Pure sulfur smells like rotten eggs!';
      case 17: return 'Used to keep swimming pools clean and safe.';
      case 18: return 'Fills light bulbs to stop the wire from burning out.';
      case 19: return 'Bananas are rich in potassium — great for muscles!';
      case 20: return 'Milk is full of calcium — it builds strong bones!';
      case 22: return 'Super strong and light — used in rockets and jet engines.';
      case 24: return 'Makes shiny chrome car parts that never rust.';
      case 26: return 'Iron makes your blood red and carries oxygen around your body!';
      case 29: return 'Used in wires to carry electricity — and in pennies!';
      case 30: return 'Zinc is in sunscreen to protect your skin from the sun.';
      case 47: return 'Silver is used in jewelry and also kills bacteria!';
      case 50: return 'Used in tin cans to preserve food. It squeaks when bent!';
      case 74: return 'Tungsten has the highest melting point of all metals!';
      case 79: return 'Gold never rusts or tarnishes — that\'s why it\'s so valuable!';
      case 80: return 'The only metal that is liquid at room temperature!';
      case 82: return 'One of the heaviest common metals. Used in car batteries.';
      case 92: return 'Used in nuclear power plants to make clean electricity.';
      default:
        if (ypos == 8) return 'A rare earth lanthanide element used in high-tech devices.';
        if (ypos == 9) return 'A radioactive actinide element used in nuclear research.';
        if (number > 103) return 'A super-heavy element made in a laboratory!';
        return 'A fascinating ${categoryLabel.toLowerCase()} element to discover!';
    }
  }

  String get phaseEmoji {
    switch (phase) {
      case 'gas':    return '💨';
      case 'liquid': return '💧';
      default:       return '🪨';
    }
  }
}
