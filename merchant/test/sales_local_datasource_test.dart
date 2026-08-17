import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:lukice_pos/data/datasources/local/sales_local_datasource_impl.dart';
import 'package:lukice_pos/data/models/sale_item_model.dart';
import 'package:lukice_pos/data/models/sale_model.dart';
import 'package:lukice_pos/domain/entities/sale_entity.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('creates separate refund and prevents a second refund', () async {
    final database = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    addTearDown(database.close);
    await _createTables(database);
    final datasource = SalesLocalDatasourceImpl(database);

    final sale = await datasource.createSale(_sale());
    final refund = await datasource.createRefund(_refund(originalSaleId: sale.id));

    expect(sale.orderNo, '20260730-0001');
    expect(refund.orderNo, 'R-20260730-0001');
    expect(refund.originalSaleId, sale.id);
    expect((await datasource.getTransactions(userId: 'user-id')).length, 2);
    await expectLater(
      datasource.createRefund(_refund(originalSaleId: sale.id, id: 'refund-2')),
      throwsA(isA<StateError>()),
    );
  });
}

SaleModel _sale() {
  return SaleModel(
    id: 'sale-1',
    eventType: LedgerEventType.sale,
    orderNo: '',
    deviceId: 'device-id',
    userId: 'user-id',
    items: const [
      SaleItemModel(
        id: 'sale-item',
        productId: 'product-id',
        service: 'Island Tour',
        quantity: 1,
        price: 1000,
        total: 1000,
      ),
    ],
    subtotal: 1000,
    discountType: DiscountType.none,
    discountValue: 0,
    discountAmount: 0,
    total: 1000,
    paymentMethod: PaymentMethod.cash,
    receivedAmount: 1000,
    changeAmount: 0,
    createdAt: DateTime(2026, 7, 30, 10),
    syncStatus: SaleSyncStatus.pending,
  );
}

SaleModel _refund({
  required String originalSaleId,
  String id = 'refund-1',
}) {
  return SaleModel(
    id: id,
    eventType: LedgerEventType.refund,
    originalSaleId: originalSaleId,
    orderNo: '',
    deviceId: 'device-id',
    userId: 'user-id',
    items: [
      SaleItemModel(
        id: '$id-item',
        productId: 'product-id',
        service: 'Island Tour',
        quantity: 1,
        price: 1000,
        total: 1000,
      ),
    ],
    subtotal: 1000,
    discountType: DiscountType.none,
    discountValue: 0,
    discountAmount: 0,
    total: 1000,
    paymentMethod: PaymentMethod.cash,
    receivedAmount: 1000,
    changeAmount: 0,
    reason: 'Customer request',
    createdAt: DateTime(2026, 7, 30, 11),
    syncStatus: SaleSyncStatus.pending,
  );
}

Future<void> _createTables(Database database) async {
  await database.execute('''
    CREATE TABLE SalesLedger (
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
    CREATE TABLE SalesLedgerItem (
      id TEXT PRIMARY KEY,
      ledgerId TEXT NOT NULL,
      productId TEXT,
      service TEXT NOT NULL,
      quantity REAL NOT NULL,
      price REAL NOT NULL,
      total REAL NOT NULL,
      note TEXT
    )
  ''');
  await database.execute('''
    CREATE TABLE SyncQueue (
      id TEXT PRIMARY KEY,
      entityType TEXT NOT NULL,
      entityId TEXT NOT NULL,
      userId TEXT NOT NULL,
      payloadJson TEXT NOT NULL,
      status TEXT NOT NULL,
      attempts INTEGER NOT NULL,
      lastError TEXT,
      nextAttemptAt TEXT,
      createdAt TEXT NOT NULL,
      updatedAt TEXT NOT NULL,
      UNIQUE (entityType, entityId)
    )
  ''');
  await database.execute('''
    CREATE TABLE DailyOrderSequence (
      businessDate TEXT PRIMARY KEY,
      lastNumber INTEGER NOT NULL
    )
  ''');
}
