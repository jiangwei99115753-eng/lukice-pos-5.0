import '../../core/common/result.dart';
import '../entities/printer_profile_entity.dart';
import '../entities/sale_entity.dart';
import '../repositories/printer_repository.dart';
import 'params/no_param.dart';
import 'usecase.dart';

class ScanPrintersUsecase extends Usecase<Result<List<PrinterProfileEntity>>, NoParam> {
  final PrinterRepository _repository;

  ScanPrintersUsecase(this._repository);

  @override
  Future<Result<List<PrinterProfileEntity>>> call(NoParam params) {
    return _repository.scanPrinters();
  }
}

class SelectPrinterUsecase extends Usecase<Result<void>, PrinterProfileEntity> {
  final PrinterRepository _repository;

  SelectPrinterUsecase(this._repository);

  @override
  Future<Result<void>> call(PrinterProfileEntity params) {
    return _repository.selectPrinter(params);
  }
}

class PrintSaleUsecase extends Usecase<Result<void>, SaleEntity> {
  final PrinterRepository _repository;

  PrintSaleUsecase(this._repository);

  @override
  Future<Result<void>> call(SaleEntity params) {
    return _repository.printSale(params);
  }
}

class TestPrintUsecase extends Usecase<Result<void>, NoParam> {
  final PrinterRepository _repository;

  TestPrintUsecase(this._repository);

  @override
  Future<Result<void>> call(NoParam params) {
    return _repository.testPrint();
  }
}
