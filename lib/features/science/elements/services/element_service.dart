import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/element_model.dart';

abstract final class ElementService {
  static List<ElementModel>? _cache;

  static Future<List<ElementModel>> loadAll() async {
    _cache ??= await _parse();
    return _cache!;
  }

  static Future<List<ElementModel>> _parse() async {
    final raw = await rootBundle.loadString('assets/data/elements.json');
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final list = map['elements'] as List<dynamic>;
    return list
        .map((e) => ElementModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
