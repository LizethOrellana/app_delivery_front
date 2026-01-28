import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/models/models.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/local_db_service.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  List<Map<String, dynamic>> _cartItems = [];
  List<Address> _addresses = [];
  Address? _selectedAddress;
  bool _isLoading = true;
  bool _isOrdering = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    _cartItems = await LocalDbService.instance.getCart();
    try {
      _addresses = await context.read<AuthService>().api.getAddresses();
      if (_addresses.isNotEmpty) _selectedAddress = _addresses.first;
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  double get _total => _cartItems.fold(0.0, (sum, item) =>
      sum + (item['product_price'] as double) * (item['quantity'] as int));

  Future<void> _updateQuantity(int productId, int delta) async {
    final item = _cartItems.firstWhere((i) => i['product_id'] == productId);
    final newQty = (item['quantity'] as int) + delta;
    await LocalDbService.instance.updateCartQuantity(productId, newQty);
    await _loadData();
  }

  Future<void> _placeOrder() async {
    if (_cartItems.isEmpty || _selectedAddress == null) return;
    setState(() => _isOrdering = true);

    try {
      final restaurantId = _cartItems.first['restaurant_id'] as int;
      final items = _cartItems.map((i) => {
        'productId': i['product_id'],
        'quantity': i['quantity'],
      }).toList();

      await context.read<AuthService>().api.createOrder(restaurantId, _selectedAddress!.id!, items);
      await LocalDbService.instance.clearCart();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pedido realizado con éxito'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
    if (mounted) setState(() => _isOrdering = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Carrito')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _cartItems.isEmpty
              ? const Center(child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text('Tu carrito está vacío', style: TextStyle(fontSize: 18, color: Colors.grey)),
                  ],
                ))
              : Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _cartItems.length,
                        itemBuilder: (context, index) {
                          final item = _cartItems[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(item['product_name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                                        Text('\$${(item['product_price'] as double).toStringAsFixed(2)} x ${item['quantity']}',
                                            style: TextStyle(color: Colors.grey[600])),
                                      ],
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.remove_circle_outline),
                                        onPressed: () => _updateQuantity(item['product_id'], -1),
                                      ),
                                      Text('${item['quantity']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                      IconButton(
                                        icon: const Icon(Icons.add_circle_outline),
                                        onPressed: () => _updateQuantity(item['product_id'], 1),
                                      ),
                                    ],
                                  ),
                                  Text('\$${((item['product_price'] as double) * (item['quantity'] as int)).toStringAsFixed(2)}',
                                      style: const TextStyle(fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8, offset: const Offset(0, -2))],
                      ),
                      child: Column(
                        children: [
                          if (_addresses.isNotEmpty) ...[
                            DropdownButtonFormField<Address>(
                              value: _selectedAddress,
                              decoration: const InputDecoration(labelText: 'Dirección de entrega', prefixIcon: Icon(Icons.location_on)),
                              items: _addresses.map((a) => DropdownMenuItem(value: a, child: Text('${a.label}: ${a.street}'))).toList(),
                              onChanged: (v) => setState(() => _selectedAddress = v),
                            ),
                            const SizedBox(height: 16),
                          ] else
                            const Padding(
                              padding: EdgeInsets.only(bottom: 16),
                              child: Text('Agrega una dirección primero', style: TextStyle(color: Colors.red)),
                            ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Total:', style: TextStyle(fontSize: 18)),
                              Text('\$${_total.toStringAsFixed(2)}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: FilledButton(
                              onPressed: _addresses.isEmpty || _isOrdering ? null : _placeOrder,
                              child: _isOrdering 
                                ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                                : const Text('Realizar Pedido'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}
