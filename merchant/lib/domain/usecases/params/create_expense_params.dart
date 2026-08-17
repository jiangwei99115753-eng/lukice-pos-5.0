import 'package:equatable/equatable.dart';

import '../../entities/sale_entity.dart';

class CreateExpenseParams extends Equatable {
  final DateTime date;
  final String type;
  final String? category;
  final double amount;
  final PaymentMethod paymentMethod;
  final String? note;

  const CreateExpenseParams({
    required this.date,
    required this.type,
    required this.amount,
    required this.paymentMethod,
    this.category,
    this.note,
  });

  @override
  List<Object?> get props => [date, type, category, amount, paymentMethod, note];
}
