import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/di/app_providers.dart';
import '../../providers/auth/auth_notifier.dart';
import '../../providers/locale/locale_notifier.dart';

final bookingRemoteDatasourceProvider = Provider((ref) {
  return BookingRemoteDatasource(ref.read(appsScriptApiClientProvider));
});

// Re-export for provider file above
export '../../../data/datasources/remote/booking_remote_datasource.dart';

class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({super.key});

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  List<Map<String, dynamic>> _products = const [];
  List<Map<String, dynamic>> _orders = const [];
  bool _loading = true;
  String? _error;
  final Map<String, int?> _selectedSlot = {};

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final token = ref.read(authNotifierProvider).session?.token;
    if (token == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final ds = ref.read(bookingRemoteDatasourceProvider);
      final products = await ds.listBookableProducts(token: token);
      final orders = await ds.listBookings(token: token, scope: 'merchant');
      if (!mounted) return;
      setState(() {
        _products = products;
        _orders = orders;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _book(Map<String, dynamic> product) async {
    final token = ref.read(authNotifierProvider).session?.token;
    if (token == null) return;
    final kind = product['kind'] as String? ?? '';
    final productId = product['id'] as String;
    final ds = ref.read(bookingRemoteDatasourceProvider);

    try {
      if (kind == 'ticket') {
        final slotId = _selectedSlot[productId];
        if (slotId == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('请选择时段')),
          );
          return;
        }
        await ds.createBooking(token: token, productId: productId, slotId: slotId);
      } else if (kind == 'rental') {
        await ds.createBooking(
          token: token,
          productId: productId,
          pickupAt: DateTime.now().toUtc().toIso8601String(),
        );
      } else {
        await ds.createBooking(token: token, productId: productId);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('预定已确认')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _cancelOrder(String orderId) async {
    final token = ref.read(authNotifierProvider).session?.token;
    if (token == null) return;
    try {
      await ref.read(bookingRemoteDatasourceProvider).cancelBooking(
            token: token,
            orderId: orderId,
          );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.navBooking),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: s.bookingCatalog),
            Tab(text: s.bookingMyOrders),
          ],
        ),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : TabBarView(
                  controller: _tabs,
                  children: [
                    _CatalogTab(
                      products: _products,
                      selectedSlot: _selectedSlot,
                      onSlotChanged: (pid, slotId) {
                        setState(() => _selectedSlot[pid] = slotId);
                      },
                      onBook: _book,
                    ),
                    _OrdersTab(orders: _orders, onCancel: _cancelOrder),
                  ],
                ),
    );
  }
}

class _CatalogTab extends StatelessWidget {
  const _CatalogTab({
    required this.products,
    required this.selectedSlot,
    required this.onSlotChanged,
    required this.onBook,
  });

  final List<Map<String, dynamic>> products;
  final Map<String, int?> selectedSlot;
  final void Function(String productId, int? slotId) onSlotChanged;
  final Future<void> Function(Map<String, dynamic> product) onBook;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const Center(child: Text('暂无预定目录'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: products.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final p = products[index];
        final kind = p['kind'] as String? ?? '';
        final available = p['available'] == true;
        final company = p['companyDisplay'] as String? ?? '';
        final name = p['name'] as String? ?? '';
        final productId = p['id'] as String;
        final slots = (p['slots'] as List?)?.cast<Map<String, dynamic>>() ?? const [];

        int? price;
        if (kind == 'ticket') {
          final slotId = selectedSlot[productId];
          final slot = slots.cast<Map<String, dynamic>?>().firstWhere(
                (s) => s?['id'] == slotId,
                orElse: () => null,
              );
          price = (slot?['unitPrice'] as num?)?.toInt();
        }

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(company, style: Theme.of(context).textTheme.labelLarge),
                Text(name, style: Theme.of(context).textTheme.titleMedium),
                if (kind == 'ticket' && slots.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    decoration: const InputDecoration(labelText: '时段'),
                    value: selectedSlot[productId],
                    items: slots.map((s) {
                      final id = s['id'] as int;
                      final soldOut = s['soldOut'] == true || s['cutoffPassed'] == true;
                      final label =
                          '${s['date']} ${s['clock']} — ${NumberFormat('#,###').format((s['unitPrice'] as num?) ?? 0)}';
                      return DropdownMenuItem(
                        value: id,
                        enabled: !soldOut,
                        child: Text(soldOut ? '$label (已满)' : label),
                      );
                    }).toList(),
                    onChanged: available
                        ? (v) => onSlotChanged(productId, v)
                        : null,
                  ),
                ],
                if (price != null)
                  Text('价格: ${NumberFormat('#,###').format(price)}'),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: available ? () => onBook(p) : null,
                    child: Text(available ? '确认预定' : '已售完'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OrdersTab extends StatelessWidget {
  const _OrdersTab({required this.orders, required this.onCancel});

  final List<Map<String, dynamic>> orders;
  final Future<void> Function(String orderId) onCancel;

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return const Center(child: Text('暂无预定单'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final o = orders[index];
        final status = o['status'] as String? ?? '';
        final canCancel = status == 'placed' || status == 'accepted';
        return ListTile(
          title: Text('${o['companyDisplay']} · ${o['productName']}'),
          subtitle: Text(
            '${o['fulfillmentDate'] ?? ''} ${o['slotClock'] ?? ''}\n'
            '状态: $status · ${NumberFormat('#,###').format((o['totalPrice'] as num?) ?? 0)}',
          ),
          isThreeLine: true,
          trailing: canCancel
              ? TextButton(
                  onPressed: () => onCancel(o['id'] as String),
                  child: const Text('取消'),
                )
              : null,
        );
      },
    );
  }
}
