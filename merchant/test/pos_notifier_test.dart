import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lukice_pos/domain/entities/product_entity.dart';
import 'package:lukice_pos/presentation/providers/pos/pos_notifier.dart';

void main() {
  test('adding the same product increases quantity and subtotal', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(posNotifierProvider.notifier);
    final product = ProductEntity(
      id: 'tour-1',
      categoryId: 'day-tour',
      name: 'Island Tour',
      price: 1200,
      sortOrder: 1,
      version: 1,
      updatedAt: DateTime.utc(2026, 7, 30),
    );

    notifier.addProduct(product);
    notifier.addProduct(product);

    final state = container.read(posNotifierProvider);
    expect(state.items.single.quantity, 2);
    expect(state.subtotal, 2400);
  });

  test('decreasing the last quantity removes the product', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(posNotifierProvider.notifier);
    final product = ProductEntity(
      id: 'tour-2',
      categoryId: 'day-tour',
      name: 'City Tour',
      price: 500,
      sortOrder: 1,
      version: 1,
      updatedAt: DateTime.utc(2026, 7, 30),
    );

    notifier.addProduct(product);
    notifier.decreaseQuantity(product.id);

    expect(container.read(posNotifierProvider).items, isEmpty);
  });

  test('subtotal uses the current user local custom price', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(posNotifierProvider.notifier);
    final product = ProductEntity(
      id: 'tour-3',
      categoryId: 'day-tour',
      name: 'Private Tour',
      price: 1500,
      customPrice: 1250,
      sortOrder: 1,
      version: 1,
      updatedAt: DateTime.utc(2026, 7, 30),
    );

    notifier.addProduct(product);

    expect(container.read(posNotifierProvider).subtotal, 1250);
  });
}
