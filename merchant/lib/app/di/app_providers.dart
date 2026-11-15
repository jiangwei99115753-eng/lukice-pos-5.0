import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/billing/billing_local_guard.dart';
import '../../core/services/database/database_service.dart';
import '../../core/services/database/local_business_data_wiper.dart';
import '../../core/services/device/device_info_service.dart';
import '../../core/services/network/apps_script_api_client.dart';
import '../../data/datasources/interfaces/auth_datasource.dart';
import '../../data/datasources/interfaces/expense_datasource.dart';
import '../../data/datasources/interfaces/menu_datasource.dart';
import '../../data/datasources/interfaces/report_datasource.dart';
import '../../data/datasources/interfaces/sales_datasource.dart';
import '../../data/datasources/interfaces/settlement_datasource.dart';
import '../../data/datasources/interfaces/sync_datasource.dart';
import '../../data/datasources/local/auth_local_datasource_impl.dart';
import '../../data/datasources/local/auth_secret_store.dart';
import '../../data/datasources/local/expense_local_datasource_impl.dart';
import '../../data/datasources/local/fx_exchange_local_datasource.dart';
import '../../data/datasources/local/menu_local_datasource_impl.dart';
import '../../data/datasources/local/settlement_local_datasource_impl.dart';
import '../../data/datasources/local/report_local_datasource_impl.dart';
import '../../data/datasources/local/sales_local_datasource_impl.dart';
import '../../data/datasources/local/sync_local_datasource_impl.dart';
import '../../data/datasources/remote/billing_remote_datasource.dart';
import '../../data/datasources/remote/auth_remote_datasource_impl.dart';
import '../../data/datasources/remote/expense_remote_datasource_impl.dart';
import '../../data/datasources/remote/fx_exchange_remote_datasource.dart';
import '../../data/datasources/remote/menu_remote_datasource_impl.dart';
import '../../data/datasources/remote/sales_remote_datasource_impl.dart';
import '../../data/datasources/remote/settlement_remote_datasource_impl.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/expense_repository_impl.dart';
import '../../data/repositories/fx_exchange_repository.dart';
import '../../data/repositories/menu_repository_impl.dart';
import '../../data/repositories/printer_repository_impl.dart';
import '../../data/repositories/report_repository_impl.dart';
import '../../data/repositories/sales_repository_impl.dart';
import '../../data/repositories/settlement_repository_impl.dart';
import '../../data/repositories/sync_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/expense_repository.dart';
import '../../domain/repositories/menu_repository.dart';
import '../../domain/repositories/printer_repository.dart';
import '../../domain/repositories/report_repository.dart';
import '../../domain/repositories/sales_repository.dart';
import '../../domain/repositories/sync_repository.dart';
import '../../core/services/update/app_update_service.dart';
import '../../data/datasources/interfaces/restaurant_datasource.dart';
import '../../data/datasources/local/restaurant_local_datasource_impl.dart';
import '../../data/repositories/restaurant_repository_impl.dart';
import '../../domain/repositories/restaurant_repository.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden at startup.');
});

/// 0 = not Android. Overridden in [main] from device_info.
final androidSdkIntProvider = Provider<int>((ref) => 0);

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// V1 (API 22) must not construct [FlutterSecureStorage] 10.x: native init
/// loads `KeyGenParameterSpec$Builder` and the process dies on open.
final authSecretStoreProvider = Provider<AuthSecretStore>((ref) {
  final sdk = ref.read(androidSdkIntProvider);
  if (sdk > 0 && sdk < 23) {
    return PrefsAuthSecretStore(ref.read(sharedPreferencesProvider));
  }
  return FlutterAuthSecretStore(const FlutterSecureStorage());
});

final appsScriptApiClientProvider = Provider<AppsScriptApiClient>((ref) {
  return AppsScriptApiClient(ref.read(httpClientProvider));
});

final appUpdateServiceProvider = Provider<AppUpdateService>((ref) {
  return AppUpdateService(
    apiClient: ref.read(appsScriptApiClientProvider),
    httpClient: ref.read(httpClientProvider),
  );
});

final deviceInfoServiceProvider = Provider<DeviceInfoService>((ref) {
  return DeviceInfoService(
    deviceInfoPlugin: DeviceInfoPlugin(),
    sharedPreferences: ref.read(sharedPreferencesProvider),
  );
});

final authLocalDatasourceProvider = Provider<AuthLocalDatasource>((ref) {
  return AuthLocalDatasourceImpl(
    database: DatabaseService.instance.database,
    secureStorage: ref.read(authSecretStoreProvider),
  );
});

final authRemoteDatasourceProvider = Provider<AuthRemoteDatasource>((ref) {
  return AuthRemoteDatasourceImpl(ref.read(appsScriptApiClientProvider));
});

final billingRemoteDatasourceProvider = Provider<BillingRemoteDatasource>((ref) {
  return BillingRemoteDatasource(ref.read(appsScriptApiClientProvider));
});

final billingLocalGuardProvider = Provider<BillingLocalGuard>((ref) {
  return BillingLocalGuard(ref.read(sharedPreferencesProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    localDatasource: ref.read(authLocalDatasourceProvider),
    remoteDatasource: ref.read(authRemoteDatasourceProvider),
    deviceInfoService: ref.read(deviceInfoServiceProvider),
    sharedPreferences: ref.read(sharedPreferencesProvider),
    businessDataWiper: LocalBusinessDataWiper(DatabaseService.instance.database),
  );
});

final expenseLocalDatasourceProvider = Provider<ExpenseLocalDatasource>((ref) {
  return ExpenseLocalDatasourceImpl(DatabaseService.instance.database);
});

final expenseRemoteDatasourceProvider = Provider<ExpenseRemoteDatasource>((ref) {
  return ExpenseRemoteDatasourceImpl(ref.read(appsScriptApiClientProvider));
});

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return ExpenseRepositoryImpl(
    localDatasource: ref.read(expenseLocalDatasourceProvider),
    remoteDatasource: ref.read(expenseRemoteDatasourceProvider),
    authLocalDatasource: ref.read(authLocalDatasourceProvider),
    sharedPreferences: ref.read(sharedPreferencesProvider),
  );
});

final settlementRemoteDatasourceProvider = Provider<SettlementRemoteDatasource>((ref) {
  return SettlementRemoteDatasourceImpl(ref.read(appsScriptApiClientProvider));
});

final settlementLocalDatasourceProvider = Provider<SettlementLocalDatasource>((ref) {
  return SettlementLocalDatasourceImpl(DatabaseService.instance.database);
});

final settlementRepositoryProvider = Provider<SettlementRepositoryImpl>((ref) {
  return SettlementRepositoryImpl(
    local: ref.read(settlementLocalDatasourceProvider),
    remote: ref.read(settlementRemoteDatasourceProvider),
    authLocal: ref.read(authLocalDatasourceProvider),
  );
});

final restaurantLocalDatasourceProvider = Provider<RestaurantLocalDatasource>((ref) {
  return RestaurantLocalDatasourceImpl(DatabaseService.instance.database);
});

final restaurantRepositoryProvider = Provider<RestaurantRepository>((ref) {
  return RestaurantRepositoryImpl(ref.read(restaurantLocalDatasourceProvider));
});

final menuLocalDatasourceProvider = Provider<MenuLocalDatasource>((ref) {
  return MenuLocalDatasourceImpl(DatabaseService.instance.database);
});

final menuRemoteDatasourceProvider = Provider<MenuRemoteDatasource>((ref) {
  return MenuRemoteDatasourceImpl(ref.read(appsScriptApiClientProvider));
});

final menuRepositoryProvider = Provider<MenuRepository>((ref) {
  return MenuRepositoryImpl(
    localDatasource: ref.read(menuLocalDatasourceProvider),
    remoteDatasource: ref.read(menuRemoteDatasourceProvider),
    authLocalDatasource: ref.read(authLocalDatasourceProvider),
  );
});

final printerRepositoryProvider = Provider<PrinterRepository>((ref) {
  final repository = PrinterRepositoryImpl(
    sharedPreferences: ref.read(sharedPreferencesProvider),
    authLocalDatasource: ref.read(authLocalDatasourceProvider),
  );
  ref.onDispose(repository.dispose);

  return repository;
});

final salesLocalDatasourceProvider = Provider<SalesLocalDatasource>((ref) {
  return SalesLocalDatasourceImpl(DatabaseService.instance.database);
});

final salesRemoteDatasourceProvider = Provider<SalesRemoteDatasource>((ref) {
  return SalesRemoteDatasourceImpl(ref.read(appsScriptApiClientProvider));
});

final salesRepositoryProvider = Provider<SalesRepository>((ref) {
  return SalesRepositoryImpl(
    localDatasource: ref.read(salesLocalDatasourceProvider),
    remoteDatasource: ref.read(salesRemoteDatasourceProvider),
    authLocalDatasource: ref.read(authLocalDatasourceProvider),
    sharedPreferences: ref.read(sharedPreferencesProvider),
  );
});

final syncLocalDatasourceProvider = Provider<SyncLocalDatasource>((ref) {
  return SyncLocalDatasourceImpl(DatabaseService.instance.database);
});

final syncRepositoryProvider = Provider<SyncRepository>((ref) {
  return SyncRepositoryImpl(
    localDatasource: ref.read(syncLocalDatasourceProvider),
    authLocalDatasource: ref.read(authLocalDatasourceProvider),
  );
});

final reportLocalDatasourceProvider = Provider<ReportLocalDatasource>((ref) {
  return ReportLocalDatasourceImpl(DatabaseService.instance.database);
});

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return ReportRepositoryImpl(
    localDatasource: ref.read(reportLocalDatasourceProvider),
    authLocalDatasource: ref.read(authLocalDatasourceProvider),
  );
});

final fxExchangeLocalDatasourceProvider = Provider<FxExchangeLocalDatasource>((ref) {
  return FxExchangeLocalDatasource(DatabaseService.instance.database);
});

final fxExchangeRemoteDatasourceProvider = Provider<FxExchangeRemoteDatasource>((ref) {
  return FxExchangeRemoteDatasource(ref.read(appsScriptApiClientProvider));
});

final fxExchangeRepositoryProvider = Provider<FxExchangeRepository>((ref) {
  return FxExchangeRepository(
    local: ref.read(fxExchangeLocalDatasourceProvider),
    remote: ref.read(fxExchangeRemoteDatasourceProvider),
    authLocal: ref.read(authLocalDatasourceProvider),
  );
});
