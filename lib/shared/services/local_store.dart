import 'package:hive_flutter/hive_flutter.dart';

/// Central Hive bootstrap. All boxes store plain `Map`s (JSON-shaped) so no
/// codegen adapters are needed and schema evolution stays painless.
abstract final class LocalStore {
  static const String profileBox = 'profile';
  static const String contentBox = 'content';
  static const String progressBox = 'progress';
  static const String syncQueueBox = 'sync_queue';
  static const String usageBox = 'usage';

  static Future<void> init() async {
    await Hive.initFlutter('learniverse');
    await Future.wait([
      Hive.openBox<Map>(profileBox),
      Hive.openBox<Map>(contentBox),
      Hive.openBox<Map>(progressBox),
      Hive.openBox<Map>(syncQueueBox),
      Hive.openBox<Map>(usageBox),
    ]);
  }

  static Box<Map> box(String name) => Hive.box<Map>(name);
}
