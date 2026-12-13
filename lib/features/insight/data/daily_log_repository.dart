import 'package:hive_ce/hive.dart';

import 'daily_log_model.dart';

class DailyLogRepository {
  DailyLogRepository(this._box);
  final Box<DailyLog> _box;

  Map<String, DailyLog> all() => {
        for (final k in _box.keys) k as String: _box.get(k)!,
      };

  DailyLog? get(String dateKey) => _box.get(dateKey);

  Future<void> save(DailyLog log) => _box.put(log.dateKey, log);

  Future<void> delete(String dateKey) => _box.delete(dateKey);
}
