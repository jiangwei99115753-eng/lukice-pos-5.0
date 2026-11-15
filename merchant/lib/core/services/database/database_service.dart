import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show databaseFactoryFfi, sqfliteFfiInit;

class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  static const _databaseName = 'lukice_pos_v4.db';
  static const _databaseVersion = 24;

  Database? _database;

  Database get database {
    final database = _database;
    if (database == null) {
      throw StateError('DatabaseService has not been initialized.');
    }

    return database;
  }

  Future<void> initialize() async {
    if (_database != null) {
      return;
    }

    final databasePath = await _resolveDatabasePath();

    _database = await openDatabase(
      databasePath,
      version: _databaseVersion,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (database, version) async {
        await _createFoundationTables(database);
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createAuthTables(database);
        }

        if (oldVersion < 3) {
          final authColumns =
              await database.rawQuery('PRAGMA table_info(AuthSession)');
          final hasSupportWhatsapp =
              authColumns.any((column) => column['name'] == 'supportWhatsapp');
          if (!hasSupportWhatsapp) {
            await database.execute(
                "ALTER TABLE AuthSession ADD COLUMN supportWhatsapp TEXT NOT NULL DEFAULT ''");
          }

          await _createMenuTables(database);
        }

        if (oldVersion < 4) {
          await _createLocalPriceTable(database);
        }

        if (oldVersion < 5) {
          await _createSalesTables(database);
        }

        if (oldVersion < 6) {
          await _createExpenseTables(database);
        }

        if (oldVersion < 7) {
          await _createVipTables(database);
        }

        if (oldVersion < 8) {
          await _addProductSkuColumn(database);
        }

        if (oldVersion < 9) {
          await _addAuthMerchantColumns(database);
        }

        if (oldVersion < 10) {
          await _createDeviceAuthLockTable(database);
        }

        if (oldVersion < 11) {
          await _addAuthBillingColumn(database);
        }

        if (oldVersion < 12) {
          await _addSettlementMenuAndItemColumns(database);
        }

        if (oldVersion < 13) {
          await _createSettlementTables(database);
        }

        if (oldVersion < 14) {
          final columns = await database.rawQuery(
            'PRAGMA table_info(LocalProductSettlement)',
          );
          final hasSource = columns.any((column) => column['name'] == 'source');
          if (!hasSource) {
            await database.execute(
              "ALTER TABLE LocalProductSettlement "
              "ADD COLUMN source TEXT NOT NULL DEFAULT 'manual'",
            );
          }
        }

        if (oldVersion < 15) {
          await _createRestaurantTables(database);
        }

        if (oldVersion < 16) {
          await _addOpenOrderItemKitchenColumns(database);
        }

        if (oldVersion < 17) {
          await _createFxDailyRateTable(database);
        }

        if (oldVersion < 18) {
          await _createFxExchangeLedgerTable(database);
        }

        if (oldVersion < 19) {
          await _addFxBuySellRateColumns(database);
        }

        if (oldVersion < 20) {
          await _addFxExchangeRefundColumns(database);
        }

        if (oldVersion < 21) {
          await _createLocalStopSaleTable(database);
        }

        if (oldVersion < 22) {
          await _addAuthCompanySessionColumn(database);
        }

        if (oldVersion < 23) {
          await _addFxGoogleRateColumns(database);
        }

        if (oldVersion < 24) {
          await _createTechnicianTables(database);
          await _addTechnicianSalesColumns(database);
        }
      },
    );
  }

  Future<void> _addFxGoogleRateColumns(Database database) async {
    final columns = await database.rawQuery('PRAGMA table_info(FxDailyRate)');
    final names = columns.map((c) => c['name'] as String).toSet();
    if (!names.contains('googleRateToLak')) {
      await database.execute('ALTER TABLE FxDailyRate ADD COLUMN googleRateToLak REAL');
    }
    if (!names.contains('googleUpdatedAt')) {
      await database.execute('ALTER TABLE FxDailyRate ADD COLUMN googleUpdatedAt TEXT');
    }
    // Seed google columns from existing google-sourced rows.
    await database.execute('''
      UPDATE FxDailyRate
      SET googleRateToLak = COALESCE(googleRateToLak, rateToLak),
          googleUpdatedAt = COALESCE(googleUpdatedAt, updatedAt)
      WHERE lower(source) = 'google'
        AND (googleRateToLak IS NULL OR googleRateToLak <= 0)
    ''');
  }

  Future<void> _addAuthCompanySessionColumn(Database database) async {
    final columns = await database.rawQuery('PRAGMA table_info(AuthSession)');
    final names = columns.map((column) => column['name'] as String).toSet();
    if (!names.contains('companySessionJson')) {
      await database.execute(
        "ALTER TABLE AuthSession ADD COLUMN companySessionJson TEXT NOT NULL DEFAULT ''",
      );
    }
  }

  Future<void> _addFxExchangeRefundColumns(Database database) async {
    final columns = await database.rawQuery('PRAGMA table_info(FxExchangeLedger)');
    final names = columns.map((c) => c['name'] as String).toSet();
    if (!names.contains('eventType')) {
      await database.execute(
        "ALTER TABLE FxExchangeLedger ADD COLUMN eventType TEXT NOT NULL DEFAULT 'exchange'",
      );
    }
    if (!names.contains('originalExchangeId')) {
      await database.execute(
        'ALTER TABLE FxExchangeLedger ADD COLUMN originalExchangeId TEXT',
      );
    }
    if (!names.contains('reason')) {
      await database.execute('ALTER TABLE FxExchangeLedger ADD COLUMN reason TEXT');
    }
    await database.execute(
      'CREATE INDEX IF NOT EXISTS FxExchangeLedger_original_idx '
      'ON FxExchangeLedger (originalExchangeId)',
    );
  }

  Future<void> _addFxBuySellRateColumns(Database database) async {
    final columns = await database.rawQuery('PRAGMA table_info(FxDailyRate)');
    final names = columns.map((c) => c['name'] as String).toSet();
    if (!names.contains('buyRateToLak')) {
      await database.execute('ALTER TABLE FxDailyRate ADD COLUMN buyRateToLak REAL');
    }
    if (!names.contains('sellRateToLak')) {
      await database.execute('ALTER TABLE FxDailyRate ADD COLUMN sellRateToLak REAL');
    }
    await database.execute('''
      UPDATE FxDailyRate
      SET buyRateToLak = COALESCE(buyRateToLak, rateToLak),
          sellRateToLak = COALESCE(sellRateToLak, rateToLak)
      WHERE buyRateToLak IS NULL OR sellRateToLak IS NULL
    ''');
  }

  Future<void> _createFxExchangeLedgerTable(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS FxExchangeLedger (
        id TEXT PRIMARY KEY,
        eventType TEXT NOT NULL DEFAULT 'exchange',
        originalExchangeId TEXT,
        deviceId TEXT NOT NULL,
        userId TEXT NOT NULL,
        businessDate TEXT NOT NULL,
        fromCurrency TEXT NOT NULL,
        fromAmount REAL NOT NULL CHECK (fromAmount > 0),
        toCurrency TEXT NOT NULL,
        toAmount REAL NOT NULL CHECK (toAmount > 0),
        fromRateToLak REAL,
        toRateToLak REAL,
        rateSource TEXT NOT NULL,
        note TEXT,
        reason TEXT,
        createdAt TEXT NOT NULL,
        syncStatus TEXT NOT NULL,
        uploadedAt TEXT
      )
    ''');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS FxExchangeLedger_user_created_idx '
      'ON FxExchangeLedger (userId, createdAt DESC)',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS FxExchangeLedger_original_idx '
      'ON FxExchangeLedger (originalExchangeId)',
    );
  }

  Future<void> _createFxDailyRateTable(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS FxDailyRate (
        businessDate TEXT NOT NULL,
        currency TEXT NOT NULL,
        rateToLak REAL NOT NULL CHECK (rateToLak > 0),
        buyRateToLak REAL NOT NULL CHECK (buyRateToLak > 0),
        sellRateToLak REAL NOT NULL CHECK (sellRateToLak > 0),
        source TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        googleRateToLak REAL,
        googleUpdatedAt TEXT,
        PRIMARY KEY (businessDate, currency)
      )
    ''');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS FxDailyRate_currency_date_idx '
      'ON FxDailyRate (currency, businessDate DESC)',
    );
  }

  Future<void> _addOpenOrderItemKitchenColumns(Database database) async {
    final columns = await database.rawQuery('PRAGMA table_info(OpenOrderItem)');
    final names = columns.map((c) => c['name'] as String).toSet();
    if (!names.contains('kitchenStatus')) {
      await database.execute(
        "ALTER TABLE OpenOrderItem ADD COLUMN kitchenStatus TEXT NOT NULL DEFAULT 'pending'",
      );
    }
    if (!names.contains('sentToKitchenAt')) {
      await database.execute(
        'ALTER TABLE OpenOrderItem ADD COLUMN sentToKitchenAt TEXT',
      );
    }
  }

  /// Resolves the database path and, on desktop, keeps data outside the build
  /// output so `flutter clean` / rebuilds don't wipe it. Migrates any legacy
  /// database left in the old sqflite_ffi build-dir location on first run.
  Future<String> _resolveDatabasePath() async {
    if (Platform.isLinux || Platform.isWindows) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;

      final supportDir = await getApplicationSupportDirectory();
      await supportDir.create(recursive: true);
      final targetPath = path.join(supportDir.path, _databaseName);

      await _migrateLegacyDesktopDatabase(targetPath);
      return targetPath;
    }

    final databasesPath = await getDatabasesPath();
    return path.join(databasesPath, _databaseName);
  }

  /// One-time move of the pre-existing DB from the build-dir default
  /// (`<cwd>/.dart_tool/sqflite_common_ffi/databases/<name>`) to the stable
  /// application support directory. Copies the -wal/-shm sidecars too.
  Future<void> _migrateLegacyDesktopDatabase(String targetPath) async {
    if (await File(targetPath).exists()) {
      return;
    }

    final legacyPath = path.join(
      Directory.current.path,
      '.dart_tool',
      'sqflite_common_ffi',
      'databases',
      _databaseName,
    );
    final legacyFile = File(legacyPath);
    if (!await legacyFile.exists()) {
      return;
    }

    try {
      for (final suffix in const ['', '-wal', '-shm']) {
        final source = File('$legacyPath$suffix');
        if (await source.exists()) {
          await source.copy('$targetPath$suffix');
        }
      }
    } catch (_) {
      // Best-effort migration; a fresh DB is created if copying fails.
    }
  }

  Future<void> _addSettlementMenuAndItemColumns(Database database) async {
    final productCols = await database.rawQuery('PRAGMA table_info(Product)');
    final productNames = productCols.map((c) => c['name'] as String).toSet();
    if (!productNames.contains('requiresSettlement')) {
      await database.execute(
        'ALTER TABLE Product ADD COLUMN requiresSettlement INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (!productNames.contains('supplierName')) {
      await database
          .execute('ALTER TABLE Product ADD COLUMN supplierName TEXT');
    }
    if (!productNames.contains('supplierCost')) {
      await database
          .execute('ALTER TABLE Product ADD COLUMN supplierCost REAL');
    }

    final itemCols =
        await database.rawQuery('PRAGMA table_info(SalesLedgerItem)');
    final itemNames = itemCols.map((c) => c['name'] as String).toSet();
    if (!itemNames.contains('requiresSettlement')) {
      await database.execute(
        'ALTER TABLE SalesLedgerItem ADD COLUMN requiresSettlement INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (!itemNames.contains('supplierName')) {
      await database
          .execute('ALTER TABLE SalesLedgerItem ADD COLUMN supplierName TEXT');
    }
    if (!itemNames.contains('supplierCost')) {
      await database
          .execute('ALTER TABLE SalesLedgerItem ADD COLUMN supplierCost REAL');
    }
  }

  Future<void> _addAuthBillingColumn(Database database) async {
    final columns = await database.rawQuery('PRAGMA table_info(AuthSession)');
    final names = columns.map((column) => column['name'] as String).toSet();
    if (!names.contains('billingJson')) {
      await database.execute(
          "ALTER TABLE AuthSession ADD COLUMN billingJson TEXT NOT NULL DEFAULT ''");
    }
  }

  Future<void> _addAuthMerchantColumns(Database database) async {
    final columns = await database.rawQuery('PRAGMA table_info(AuthSession)');
    final names = columns.map((column) => column['name'] as String).toSet();
    if (!names.contains('merchantName')) {
      await database.execute(
          "ALTER TABLE AuthSession ADD COLUMN merchantName TEXT NOT NULL DEFAULT ''");
    }
    if (!names.contains('merchantPhone')) {
      await database.execute(
          "ALTER TABLE AuthSession ADD COLUMN merchantPhone TEXT NOT NULL DEFAULT ''");
    }
  }

  Future<void> _addProductSkuColumn(Database database) async {
    final columns = await database.rawQuery('PRAGMA table_info(Product)');
    final hasSku = columns.any((column) => column['name'] == 'sku');
    if (!hasSku) {
      await database.execute('ALTER TABLE Product ADD COLUMN sku TEXT');
    }
  }

  Future<void> _createFoundationTables(Database database) async {
    await database.execute('''
          CREATE TABLE AppMetadata (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL,
            updatedAt TEXT NOT NULL
          )
        ''');

    await _createAuthTables(database);
    await _createDeviceAuthLockTable(database);
    await _createMenuTables(database);
    await _createLocalPriceTable(database);
    await _createLocalStopSaleTable(database);
    await _createSalesTables(database);
    await _createExpenseTables(database);
    await _createVipTables(database);
    await _createSettlementTables(database);
    await _createRestaurantTables(database);
    await _createFxDailyRateTable(database);
    await _createFxExchangeLedgerTable(database);
    await _createTechnicianTables(database);
  }

  Future<void> _createTechnicianTables(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS Technicians (
        id TEXT PRIMARY KEY,
        techNo TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        phone TEXT,
        commissionMode TEXT NOT NULL DEFAULT 'inherit',
        rateValue REAL,
        isActive INTEGER NOT NULL DEFAULT 1,
        createdAt TEXT NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS TechnicianStoreSettings (
        id TEXT PRIMARY KEY,
        defaultMode TEXT NOT NULL DEFAULT 'percent',
        defaultRate REAL NOT NULL DEFAULT 30.0,
        requestBonus REAL NOT NULL DEFAULT 0.0,
        updatedAt TEXT NOT NULL
      )
    ''');
  }

  Future<void> _addTechnicianSalesColumns(Database database) async {
    final itemCols = await database.rawQuery('PRAGMA table_info(SalesLedgerItem)');
    final itemNames = itemCols.map((c) => c['name'] as String).toSet();
    if (!itemNames.contains('techNo')) {
      await database.execute('ALTER TABLE SalesLedgerItem ADD COLUMN techNo TEXT');
    }
    if (!itemNames.contains('techName')) {
      await database.execute('ALTER TABLE SalesLedgerItem ADD COLUMN techName TEXT');
    }
    if (!itemNames.contains('commissionAmount')) {
      await database.execute('ALTER TABLE SalesLedgerItem ADD COLUMN commissionAmount REAL');
    }
    if (!itemNames.contains('serviceType')) {
      await database.execute('ALTER TABLE SalesLedgerItem ADD COLUMN serviceType TEXT');
    }
  }

  Future<void> _createRestaurantTables(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS RestaurantTable (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        name TEXT NOT NULL,
        sortOrder INTEGER NOT NULL DEFAULT 0,
        active INTEGER NOT NULL DEFAULT 1
      )
    ''');
    await database.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS RestaurantTable_user_name_uidx '
      'ON RestaurantTable (userId, name)',
    );

    await database.execute('''
      CREATE TABLE IF NOT EXISTS OpenOrder (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        deviceId TEXT NOT NULL,
        tableName TEXT NOT NULL,
        tableId TEXT,
        status TEXT NOT NULL,
        guestCount INTEGER,
        note TEXT,
        openedAt TEXT NOT NULL,
        closedAt TEXT,
        saleId TEXT,
        updatedAt TEXT NOT NULL
      )
    ''');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS OpenOrder_user_status_idx '
      'ON OpenOrder (userId, status)',
    );

    await database.execute('''
      CREATE TABLE IF NOT EXISTS OpenOrderItem (
        id TEXT PRIMARY KEY,
        orderId TEXT NOT NULL,
        productId TEXT NOT NULL,
        productName TEXT NOT NULL,
        quantity REAL NOT NULL CHECK (quantity > 0),
        unitPrice REAL NOT NULL CHECK (unitPrice >= 0),
        lineTotal REAL NOT NULL CHECK (lineTotal >= 0),
        note TEXT,
        requiresSettlement INTEGER NOT NULL DEFAULT 0,
        supplierName TEXT NOT NULL DEFAULT '',
        supplierCost REAL NOT NULL DEFAULT 0,
        addedAt TEXT NOT NULL,
        sortIndex INTEGER NOT NULL DEFAULT 0,
        kitchenStatus TEXT NOT NULL DEFAULT 'pending',
        sentToKitchenAt TEXT,
        FOREIGN KEY (orderId) REFERENCES OpenOrder (id) ON DELETE CASCADE
      )
    ''');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS OpenOrderItem_orderId_idx '
      'ON OpenOrderItem (orderId)',
    );
  }

  Future<void> _createSettlementTables(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS SettlementBatch (
        id TEXT PRIMARY KEY,
        userId TEXT NOT NULL,
        deviceId TEXT NOT NULL,
        supplierName TEXT NOT NULL DEFAULT '',
        settleDate TEXT NOT NULL,
        paymentMethod TEXT NOT NULL,
        totalAmount REAL NOT NULL CHECK (totalAmount > 0),
        expenseId TEXT NOT NULL DEFAULT '',
        note TEXT,
        createdAt TEXT NOT NULL,
        syncStatus TEXT NOT NULL,
        uploadedAt TEXT
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS SettlementLine (
        id TEXT PRIMARY KEY,
        batchId TEXT NOT NULL,
        saleId TEXT NOT NULL,
        saleItemId TEXT NOT NULL,
        productId TEXT,
        productName TEXT NOT NULL,
        settleQty REAL NOT NULL CHECK (settleQty > 0),
        settleUnitPrice REAL NOT NULL CHECK (settleUnitPrice >= 0),
        settleAmount REAL NOT NULL CHECK (settleAmount >= 0),
        supplierName TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (batchId) REFERENCES SettlementBatch (id) ON DELETE CASCADE
      )
    ''');

    await database.execute(
      'CREATE INDEX IF NOT EXISTS SettlementLine_saleItemId_idx ON SettlementLine (saleItemId)',
    );

    // Per-user override of the Menu sheet settlement columns, so a device can
    // flag supplier products without editing the spreadsheet.
    await database.execute('''
      CREATE TABLE IF NOT EXISTS LocalProductSettlement (
        userId TEXT NOT NULL,
        productId TEXT NOT NULL,
        requiresSettlement INTEGER NOT NULL DEFAULT 0,
        supplierName TEXT NOT NULL DEFAULT '',
        supplierCost REAL NOT NULL DEFAULT 0 CHECK (supplierCost >= 0),
        source TEXT NOT NULL DEFAULT 'manual',
        updatedAt TEXT NOT NULL,
        PRIMARY KEY (userId, productId)
      )
    ''');
  }

  Future<void> _createAuthTables(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS AuthSession (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        userJson TEXT NOT NULL,
        deviceJson TEXT NOT NULL,
        lastValidatedAt TEXT NOT NULL,
        expiresAt TEXT NOT NULL,
        supportWhatsapp TEXT NOT NULL DEFAULT '',
        merchantName TEXT NOT NULL DEFAULT '',
        merchantPhone TEXT NOT NULL DEFAULT '',
        billingJson TEXT NOT NULL DEFAULT '',
        companySessionJson TEXT NOT NULL DEFAULT ''
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS PendingRegistration (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        registrationId TEXT NOT NULL,
        phone TEXT NOT NULL,
        deviceId TEXT NOT NULL,
        status TEXT NOT NULL,
        message TEXT,
        updatedAt TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createDeviceAuthLockTable(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS DeviceAuthLock (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        deviceId TEXT NOT NULL,
        status TEXT NOT NULL,
        failCount INTEGER NOT NULL DEFAULT 0,
        lockedAt TEXT,
        updatedAt TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createMenuTables(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS MenuGroup (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        sortOrder INTEGER NOT NULL,
        version INTEGER NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS MenuCategory (
        id TEXT PRIMARY KEY,
        groupId TEXT NOT NULL,
        name TEXT NOT NULL,
        sortOrder INTEGER NOT NULL,
        version INTEGER NOT NULL,
        updatedAt TEXT NOT NULL,
        FOREIGN KEY (groupId) REFERENCES MenuGroup (id) ON DELETE CASCADE
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS Product (
        id TEXT PRIMARY KEY,
        categoryId TEXT NOT NULL,
        name TEXT NOT NULL,
        sku TEXT,
        price REAL NOT NULL,
        imageUrl TEXT,
        note TEXT,
        sortOrder INTEGER NOT NULL,
        version INTEGER NOT NULL,
        updatedAt TEXT NOT NULL,
        requiresSettlement INTEGER NOT NULL DEFAULT 0,
        supplierName TEXT,
        supplierCost REAL,
        techNo TEXT,
        techName TEXT,
        commissionAmount REAL,
        serviceType TEXT,
        FOREIGN KEY (categoryId) REFERENCES MenuCategory (id) ON DELETE CASCADE
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS UserMenuPreference (
        userId TEXT NOT NULL,
        groupId TEXT NOT NULL,
        selected INTEGER NOT NULL,
        updatedAt TEXT NOT NULL,
        PRIMARY KEY (userId, groupId),
        FOREIGN KEY (groupId) REFERENCES MenuGroup (id) ON DELETE CASCADE
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS UserMenuStats (
        userId TEXT NOT NULL,
        groupId TEXT NOT NULL,
        salesQuantity REAL NOT NULL,
        updatedAt TEXT NOT NULL,
        PRIMARY KEY (userId, groupId),
        FOREIGN KEY (groupId) REFERENCES MenuGroup (id) ON DELETE CASCADE
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS SyncMetadata (
        resource TEXT PRIMARY KEY,
        version INTEGER NOT NULL,
        syncedAt TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createLocalPriceTable(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS LocalProductPrice (
        userId TEXT NOT NULL,
        productId TEXT NOT NULL,
        customPrice REAL NOT NULL CHECK (customPrice >= 0),
        updatedAt TEXT NOT NULL,
        PRIMARY KEY (userId, productId)
      )
    ''');
  }

  Future<void> _createLocalStopSaleTable(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS LocalProductStopSale (
        userId TEXT NOT NULL,
        productId TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        PRIMARY KEY (userId, productId)
      )
    ''');
  }

  Future<void> _createSalesTables(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS SalesLedger (
        id TEXT PRIMARY KEY,
        eventType TEXT NOT NULL,
        originalSaleId TEXT,
        orderNo TEXT NOT NULL,
        deviceId TEXT NOT NULL,
        userId TEXT NOT NULL,
        vipUserId TEXT,
        vipNumber TEXT,
        subtotal REAL NOT NULL,
        discountType TEXT NOT NULL,
        discountValue REAL NOT NULL,
        discountAmount REAL NOT NULL,
        total REAL NOT NULL,
        paymentMethod TEXT NOT NULL,
        receivedAmount REAL NOT NULL,
        changeAmount REAL NOT NULL,
        note TEXT,
        reason TEXT,
        createdAt TEXT NOT NULL,
        syncStatus TEXT NOT NULL,
        uploadedAt TEXT
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS SalesLedgerItem (
        id TEXT PRIMARY KEY,
        ledgerId TEXT NOT NULL,
        productId TEXT,
        service TEXT NOT NULL,
        quantity REAL NOT NULL CHECK (quantity > 0),
        price REAL NOT NULL CHECK (price >= 0),
        total REAL NOT NULL CHECK (total >= 0),
        note TEXT,
        requiresSettlement INTEGER NOT NULL DEFAULT 0,
        supplierName TEXT,
        supplierCost REAL,
        techNo TEXT,
        techName TEXT,
        commissionAmount REAL,
        serviceType TEXT,
        FOREIGN KEY (ledgerId) REFERENCES SalesLedger (id) ON DELETE CASCADE
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS SyncQueue (
        id TEXT PRIMARY KEY,
        entityType TEXT NOT NULL,
        entityId TEXT NOT NULL,
        userId TEXT NOT NULL,
        payloadJson TEXT NOT NULL,
        status TEXT NOT NULL,
        attempts INTEGER NOT NULL DEFAULT 0,
        lastError TEXT,
        nextAttemptAt TEXT,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL,
        UNIQUE (entityType, entityId)
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS DailyOrderSequence (
        businessDate TEXT PRIMARY KEY,
        lastNumber INTEGER NOT NULL
      )
    ''');

    await database.execute(
      'CREATE INDEX IF NOT EXISTS SalesLedger_createdAt_idx ON SalesLedger (createdAt DESC)',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS SyncQueue_user_status_nextAttemptAt_idx ON SyncQueue (userId, status, nextAttemptAt)',
    );
  }

  Future<void> _createExpenseTables(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS ExpenseLedger (
        id TEXT PRIMARY KEY,
        deviceId TEXT NOT NULL,
        userId TEXT NOT NULL,
        date TEXT NOT NULL,
        type TEXT NOT NULL,
        category TEXT,
        amount REAL NOT NULL CHECK (amount > 0),
        paymentMethod TEXT NOT NULL,
        note TEXT,
        createdAt TEXT NOT NULL,
        syncStatus TEXT NOT NULL,
        uploadedAt TEXT
      )
    ''');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS ExpenseLedger_date_idx ON ExpenseLedger (date DESC)',
    );
  }

  Future<void> _createVipTables(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS VipCache (
        code TEXT PRIMARY KEY,
        id TEXT,
        name TEXT,
        discountPercent REAL NOT NULL CHECK (discountPercent >= 0 AND discountPercent <= 100),
        isActive INTEGER NOT NULL,
        isVerified INTEGER NOT NULL,
        validatedAt TEXT NOT NULL,
        expiresAt TEXT NOT NULL
      )
    ''');
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
