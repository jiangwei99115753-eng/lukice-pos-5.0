import 'package:sqflite/sqflite.dart';
import '../../../core/services/database/database_service.dart';
import '../../../domain/entities/technician_entity.dart';
import '../../models/technician_model.dart';

abstract class TechnicianLocalDatasource {
  Future<List<TechnicianEntity>> getTechnicians();
  Future<List<TechnicianEntity>> getActiveTechnicians();
  Future<void> saveTechnician(TechnicianEntity technician);
  Future<void> deleteTechnician(String id);
  Future<void> toggleTechnicianActive(String id, bool isActive);
  Future<TechnicianStoreSettings> getStoreSettings();
  Future<void> saveStoreSettings(TechnicianStoreSettings settings);
}

class TechnicianLocalDatasourceImpl implements TechnicianLocalDatasource {
  final DatabaseService _databaseService;

  TechnicianLocalDatasourceImpl({DatabaseService? databaseService})
      : _databaseService = databaseService ?? DatabaseService.instance;

  Database get _db => _databaseService.database;

  @override
  Future<List<TechnicianEntity>> getTechnicians() async {
    final rows = await _db.query(
      'Technicians',
      orderBy: 'CAST(techNo AS INTEGER) ASC, techNo ASC',
    );
    return rows.map((r) => TechnicianModel.fromJson(r)).toList(growable: false);
  }

  @override
  Future<List<TechnicianEntity>> getActiveTechnicians() async {
    final rows = await _db.query(
      'Technicians',
      where: 'isActive = 1',
      orderBy: 'CAST(techNo AS INTEGER) ASC, techNo ASC',
    );
    return rows.map((r) => TechnicianModel.fromJson(r)).toList(growable: false);
  }

  @override
  Future<void> saveTechnician(TechnicianEntity technician) async {
    final model = TechnicianModel.fromEntity(technician);
    await _db.insert(
      'Technicians',
      model.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteTechnician(String id) async {
    await _db.delete(
      'Technicians',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> toggleTechnicianActive(String id, bool isActive) async {
    await _db.update(
      'Technicians',
      {'isActive': isActive ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<TechnicianStoreSettings> getStoreSettings() async {
    final rows = await _db.query(
      'TechnicianStoreSettings',
      where: "id = 'store_default'",
      limit: 1,
    );
    if (rows.isEmpty) {
      return const TechnicianStoreSettings();
    }
    final r = rows.first;
    return TechnicianStoreSettings(
      defaultMode: CommissionMode.fromJson(r['defaultMode'] as String?),
      defaultRate: (r['defaultRate'] as num?)?.toDouble() ?? 30.0,
      requestBonus: (r['requestBonus'] as num?)?.toDouble() ?? 0.0,
    );
  }

  @override
  Future<void> saveStoreSettings(TechnicianStoreSettings settings) async {
    await _db.insert(
      'TechnicianStoreSettings',
      {
        'id': 'store_default',
        'defaultMode': settings.defaultMode.jsonValue,
        'defaultRate': settings.defaultRate,
        'requestBonus': settings.requestBonus,
        'updatedAt': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
