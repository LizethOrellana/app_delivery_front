import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/models/models.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/local_db_service.dart';

class ProductsScreen extends StatefulWidget {
  final Restaurant restaurant;
  const ProductsScreen({super.key, required this.restaurant});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  List<Product> _products = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    try {
      final api = context.read<AuthService>().api;
      _products = await api.getProducts(restaurantId: widget.restaurant.id);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _addToCart(Product p) async {
    await LocalDbService.instance.addToCart(p.id, p.name, p.price, widget.restaurant.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${p.name} agregado al carrito'), duration: const Duration(seconds: 1)),
      );
    }
  }

  Widget _buildProductImage(Product p) {
    if (p.imageBase64 != null && p.imageBase64!.isNotEmpty) {
      try {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(
            base64Decode(p.imageBase64!),
            width: 80,
            height: 80,
            fit: BoxFit.cover,
          ),
        );
      } catch (_) {}
    }
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(Icons.fastfood, size: 40, color: Colors.grey.shade400),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.restaurant.name)),
      body: _isLoading
        ? const Center(child: CircularProgressIndicator())
        : _products.isEmpty
          ? const Center(child: Text('No hay productos disponibles'))
          : RefreshIndicator(
              onRefresh: _loadProducts,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _products.length,
                itemBuilder: (context, index) {
                  final p = _products[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          _buildProductImage(p),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                if (p.description != null) ...[
                                  const SizedBox(height: 4),
                                  Text(p.description!, style: TextStyle(color: Colors.grey[600]), maxLines: 2),
                                ],
                                const SizedBox(height: 8),
                                Text('\$${p.price.toStringAsFixed(2)}', 
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary, fontSize: 18)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            onPressed: p.available ? () => _addToCart(p) : null,
                            icon: const Icon(Icons.add_shopping_cart, size: 18),
                            label: const Text('Agregar'),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
