import 'package:hive_ce/hive.dart';

import 'cycle_log.dart';

class CycleRepository {
  CycleRepository(this._box);
  final Box<CycleLog> _box;

  /// Diurutkan menaik berdasarkan tanggal mulai.
  List<CycleLog> all() =>
      _box.values.toList()..sort((a, b) => a.startDate.compareTo(b.startDate));

  Future<void> save(CycleLog log) => _box.put(log.id, log);

  Future<void> delete(String id) => _box.delete(id);
}
