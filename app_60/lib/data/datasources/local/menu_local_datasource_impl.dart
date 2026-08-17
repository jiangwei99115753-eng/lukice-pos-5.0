import 'package:sqflite/sqflite.dart';

import '../../models/menu_category_model.dart';
import '../../models/menu_group_model.dart';
import '../../models/menu_snapshot_model.dart';
import '../../models/product_model.dart';
import '../interfaces/menu_datasource.dart';

class MenuLocalDatasourceImpl implements MenuLocalDatasource {
  static const _resource = 'menu';

  final Database _database;

  MenuLocalDatasourceImpl(this._database);

  @override
  Future<MenuSnapshotModel?> getMenu(String userId) async {
    await _ensureAutomaticSettlementRules(userId);
    final metadata = await _database.query('SyncMetadata',
        where: 'resource = ?', whereArgs: [_resource], limit: 1);
    if (metadata.isEmpty) {
      return null;
    }

    final results = await Future.wait([
      _database.query('MenuGroup', orderBy: 'sortOrder, name'),
      _database.query('MenuCategory', orderBy: 'sortOrder, name'),
      _database.query('Product', orderBy: 'sortOrder, name'),
      _database.query('UserMenuPreference',
          where: 'userId = ? AND selected = 1', whereArgs: [userId]),
      _database
          .query('LocalProductPrice', where: 'userId = ?', whereArgs: [userId]),
      _database.query('LocalProductSettlement',
          where: 'userId = ?', whereArgs: [userId]),
      _database.query('LocalProductStopSale',
          where: 'userId = ?', whereArgs: [userId]),
    ]);
    final customPrices = {
      for (final row in results[4])
        row['productId'] as String: (row['customPrice'] as num).toDouble(),
    };
    final settlementOverrides = {
      for (final row in results[5]) row['productId'] as String: row,
    };
    final stoppedIds = {
      for (final row in results[6]) row['productId'] as String,
    };
    // Local ledger only — clearing sales must zero these; Sheet stats must not return.
    final groupSalesQuantities = await _groupSalesQuantitiesFromLedger(userId);

    return MenuSnapshotModel(
      version: metadata.first['version'] as int,
      syncedAt: DateTime.parse(metadata.first['syncedAt'] as String).toUtc(),
      groups: results[0].map(MenuGroupModel.fromJson).toList(growable: false),
      categories:
          results[1].map(MenuCategoryModel.fromJson).toList(growable: false),
      products: results[2]
          .map(
            (row) => ProductModel.fromJson({
              ...row,
              'customPrice': customPrices[row['id']],
              'isStoppedSale': stoppedIds.contains(row['id']),
              ...?_settlementFields(settlementOverrides[row['id']]),
            }),
          )
          .toList(growable: false),
      selectedGroupIds:
          results[3].map((row) => row['groupId'] as String).toSet(),
      groupSalesQuantities: groupSalesQuantities,
    );
  }

  /// Aggregate sold qty by menu group from this device’s SalesLedger (sale − refund).
  Future<Map<String, double>> _groupSalesQuantitiesFromLedger(String userId) async {
    final rows = await _database.rawQuery(
      '''
      SELECT c.groupId AS groupId,
             SUM(
               CASE
                 WHEN l.eventType = 'sale' THEN i.quantity
                 WHEN l.eventType = 'refund' THEN -i.quantity
                 ELSE 0
               END
             ) AS qty
      FROM SalesLedgerItem i
      INNER JOIN SalesLedger l ON l.id = i.ledgerId
      INNER JOIN Product p ON p.id = i.productId
      INNER JOIN MenuCategory c ON c.id = p.categoryId
      WHERE l.userId = ?
        AND i.productId IS NOT NULL
        AND i.productId != ''
      GROUP BY c.groupId
      ''',
      [userId],
    );
    final result = <String, double>{};
    for (final row in rows) {
      final groupId = row['groupId'] as String?;
      if (groupId == null || groupId.isEmpty) {
        continue;
      }
      final qty = (row['qty'] as num?)?.toDouble() ?? 0;
      if (qty > 0) {
        result[groupId] = qty;
      }
    }
    return result;
  }

  @override
  Future<void> replaceMenu({
    required String userId,
    required MenuSnapshotModel menu,
  }) async {
    await _database.transaction((transaction) async {
      final now = menu.syncedAt.toUtc().toIso8601String();
      final groupIds = menu.groups.map((group) => group.id).toList(growable: false);
      final categoryIds =
          menu.categories.map((category) => category.id).toList(growable: false);
      final productIds = menu.products.map((product) => product.id).toList(growable: false);
      final productIdSet = productIds.toSet();

      for (final group in menu.groups) {
        await transaction.insert(
          'MenuGroup',
          MenuGroupModel.fromEntity(group).toDatabase(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final category in menu.categories) {
        await transaction.insert(
          'MenuCategory',
          MenuCategoryModel.fromEntity(category).toDatabase(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final product in menu.products) {
        await transaction.insert(
          'Product',
          ProductModel.fromEntity(product).toDatabase(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await _deleteRowsNotIn(transaction, 'Product', 'id', productIds);
      await _deleteRowsNotIn(transaction, 'MenuCategory', 'id', categoryIds);
      await _deleteRowsNotIn(transaction, 'MenuGroup', 'id', groupIds);

      await _mergeUserMenuPreferences(transaction, userId: userId, menu: menu, now: now);

      // Do not import Sheet UserMenuStats — group totals come from local SalesLedger.
      await transaction.delete('UserMenuStats', where: 'userId = ?', whereArgs: [userId]);

      await _pruneLocalProductOverrides(
        transaction,
        userId: userId,
        productIds: productIdSet,
      );

      await transaction.insert(
        'SyncMetadata',
        {
          'resource': _resource,
          'version': menu.version,
          'syncedAt': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  /// Upsert selected groups from server; drop prefs for groups no longer in catalog.
  Future<void> _mergeUserMenuPreferences(
    Transaction transaction, {
    required String userId,
    required MenuSnapshotModel menu,
    required String now,
  }) async {
    final catalogGroupIds = menu.groups.map((group) => group.id).toSet();
    if (catalogGroupIds.isEmpty) {
      await transaction.delete('UserMenuPreference', where: 'userId = ?', whereArgs: [userId]);
      return;
    }

    await _deleteRowsNotIn(
      transaction,
      'UserMenuPreference',
      'groupId',
      catalogGroupIds.toList(growable: false),
      extraWhere: 'userId = ?',
      extraArgs: [userId],
    );

    if (menu.selectedGroupIds.isEmpty) {
      await transaction.delete('UserMenuPreference', where: 'userId = ?', whereArgs: [userId]);
      return;
    }

    final selected = menu.selectedGroupIds.where(catalogGroupIds.contains).toSet();
    await _deleteRowsNotIn(
      transaction,
      'UserMenuPreference',
      'groupId',
      selected.toList(growable: false),
      extraWhere: 'userId = ?',
      extraArgs: [userId],
    );

    for (final groupId in selected) {
      await transaction.insert(
        'UserMenuPreference',
        {
          'userId': userId,
          'groupId': groupId,
          'selected': 1,
          'updatedAt': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  Future<void> _pruneLocalProductOverrides(
    Transaction transaction, {
    required String userId,
    required Set<String> productIds,
  }) async {
    for (final table in ['LocalProductPrice', 'LocalProductSettlement', 'LocalProductStopSale']) {
      final localRows = await transaction.query(
        table,
        columns: ['productId'],
        where: 'userId = ?',
        whereArgs: [userId],
      );
      for (final row in localRows) {
        final productId = row['productId'] as String;
        if (!productIds.contains(productId)) {
          await transaction.delete(
            table,
            where: 'userId = ? AND productId = ?',
            whereArgs: [userId, productId],
          );
        }
      }
    }
  }

  Future<void> _deleteRowsNotIn(
    Transaction transaction,
    String table,
    String idColumn,
    List<String> keepIds, {
    String? extraWhere,
    List<Object?> extraArgs = const [],
  }) async {
    if (keepIds.isEmpty) {
      if (extraWhere != null) {
        await transaction.delete(table, where: extraWhere, whereArgs: extraArgs);
      } else {
        await transaction.delete(table);
      }
      return;
    }

    final placeholders = List.filled(keepIds.length, '?').join(',');
    final whereParts = <String>['$idColumn NOT IN ($placeholders)'];
    final whereArgs = <Object?>[...keepIds];
    if (extraWhere != null) {
      whereParts.insert(0, extraWhere);
      whereArgs.insertAll(0, extraArgs);
    }
    await transaction.delete(table, where: whereParts.join(' AND '), whereArgs: whereArgs);
  }

  @override
  Future<void> saveSelectedGroups({
    required String userId,
    required Set<String> groupIds,
  }) async {
    await _database.transaction((transaction) async {
      await transaction.delete('UserMenuPreference',
          where: 'userId = ?', whereArgs: [userId]);
      final now = DateTime.now().toUtc().toIso8601String();
      for (final groupId in groupIds) {
        await transaction.insert('UserMenuPreference', {
          'userId': userId,
          'groupId': groupId,
          'selected': 1,
          'updatedAt': now,
        });
      }
    });
  }

  @override
  Future<void> saveCustomPrice({
    required String userId,
    required String productId,
    required double price,
  }) async {
    await _database.insert(
      'LocalProductPrice',
      {
        'userId': userId,
        'productId': productId,
        'customPrice': price,
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> removeCustomPrice({
    required String userId,
    required String productId,
  }) async {
    await _database.delete(
      'LocalProductPrice',
      where: 'userId = ? AND productId = ?',
      whereArgs: [userId, productId],
    );
  }

  @override
  Future<void> saveStoppedSale({
    required String userId,
    required String productId,
  }) async {
    await _database.insert(
      'LocalProductStopSale',
      {
        'userId': userId,
        'productId': productId,
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> removeStoppedSale({
    required String userId,
    required String productId,
  }) async {
    await _database.delete(
      'LocalProductStopSale',
      where: 'userId = ? AND productId = ?',
      whereArgs: [userId, productId],
    );
  }

  @override
  Future<void> saveSettlementOverride({
    required String userId,
    required String productId,
    required bool requiresSettlement,
    required String supplierName,
    required double supplierCost,
  }) async {
    await _database.transaction((transaction) async {
      await transaction.insert(
        'LocalProductSettlement',
        {
          'userId': userId,
          'productId': productId,
          'requiresSettlement': requiresSettlement ? 1 : 0,
          'supplierName': supplierName,
          'supplierCost': supplierCost,
          'source': 'manual',
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      // A manual "not required" decision dismisses existing reminders too;
      // restoring the product brings its unsettled historical sales back.
      await transaction.rawUpdate(
        '''
        UPDATE SalesLedgerItem
        SET requiresSettlement = ?
        WHERE productId = ?
          AND ledgerId IN (
            SELECT id FROM SalesLedger WHERE userId = ?
          )
        ''',
        [requiresSettlement ? 1 : 0, productId, userId],
      );
    });
  }

  @override
  Future<void> removeSettlementOverride({
    required String userId,
    required String productId,
  }) async {
    await _database.delete(
      'LocalProductSettlement',
      where: 'userId = ? AND productId = ?',
      whereArgs: [userId, productId],
    );
  }

  /// A local override replaces all three Menu-sheet settlement fields at once,
  /// so an unflagged product can't keep a stale supplier/cost.
  Map<String, Object?>? _settlementFields(Map<String, Object?>? override) {
    if (override == null) {
      return null;
    }
    return {
      'requiresSettlement':
          (override['requiresSettlement'] as num?)?.toInt() == 1,
      'supplierName': override['supplierName'],
      'supplierCost': override['supplierCost'],
      'settlementSource': override['source'],
    };
  }

  /// Temporary broad classification requested for early testing:
  /// beverages, repairs and hotel/accommodation products do not settle;
  /// everything else does. Existing manual choices always win.
  Future<void> _ensureAutomaticSettlementRules(String userId) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await _database.transaction((transaction) async {
      await transaction.rawInsert(
        '''
        INSERT OR IGNORE INTO LocalProductSettlement (
          userId,
          productId,
          requiresSettlement,
          supplierName,
          supplierCost,
          source,
          updatedAt
        )
        SELECT
          ?,
          product.id,
          CASE
            WHEN lower(
              COALESCE(menuGroup.name, '') || ' ' ||
              COALESCE(category.name, '') || ' ' ||
              COALESCE(product.name, '')
            ) LIKE '%beverage%'
              OR lower(
                COALESCE(menuGroup.name, '') || ' ' ||
                COALESCE(category.name, '') || ' ' ||
                COALESCE(product.name, '')
              ) LIKE '%drink%'
              OR lower(
                COALESCE(menuGroup.name, '') || ' ' ||
                COALESCE(category.name, '') || ' ' ||
                COALESCE(product.name, '')
              ) LIKE '%accommodation%'
              OR lower(
                COALESCE(menuGroup.name, '') || ' ' ||
                COALESCE(category.name, '') || ' ' ||
                COALESCE(product.name, '')
              ) LIKE '%hotel%'
              OR lower(product.name) LIKE '%room%'
              OR lower(product.name) LIKE '%repair%'
              OR product.name LIKE '%维修%'
              OR product.name LIKE '%修理%'
              OR product.name LIKE '%ສ້ອມ%'
            THEN 0
            ELSE 1
          END,
          COALESCE(product.supplierName, ''),
          COALESCE(product.supplierCost, 0),
          'auto',
          ?
        FROM Product product
        LEFT JOIN MenuCategory category ON category.id = product.categoryId
        LEFT JOIN MenuGroup menuGroup ON menuGroup.id = category.groupId
        ''',
        [userId, now],
      );

      // Apply the classification to previous local sales as well. This makes
      // bus/car tickets sold before this release appear in settlement.
      await transaction.rawUpdate(
        '''
        UPDATE SalesLedgerItem
        SET requiresSettlement = COALESCE((
          SELECT local.requiresSettlement
          FROM LocalProductSettlement local
          WHERE local.userId = ?
            AND local.productId = SalesLedgerItem.productId
        ), requiresSettlement)
        WHERE ledgerId IN (
          SELECT id FROM SalesLedger WHERE userId = ?
        )
        ''',
        [userId, userId],
      );
    });
  }
}
