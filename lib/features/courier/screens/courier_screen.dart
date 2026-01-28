import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/models/models.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/websocket_service.dart';
import '../../map/screens/map_screen.dart';

class CourierScreen extends StatefulWidget {
  const CourierScreen({super.key});
  @override
  State<CourierScreen> createState() => _CourierScreenState();
}

class _CourierScreenState extends State<CourierScreen> {
  List<Order> _pendingOrders = [];
  Order? _activeOrder;
  bool _isLoading = true;
  bool _isTracking = false;
  final _wsService = WebSocketService();
  final _locationService = LocationService();
  StreamSubscription? _locationSub;

  @override
  void initState() {
    super.initState();
    _loadOrders();
    _connectWebSocket();
  }

  void _connectWebSocket() {
    final token = context.read<AuthService>().token;
    if (token != null) _wsService.connect(token);
  }

  Future<void> _loadOrders() async {
    setState(() => _isLoading = true);
    try {
      _pendingOrders = await context.read<AuthService>().api.getOrdersByStatus(OrderStatus.CREADO);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _acceptOrder(Order order) async {
    try {
      final updated = await context.read<AuthService>().api.updateOrderStatus(order.id, OrderStatus.ACEPTADO);
      setState(() {
        _activeOrder = updated;
        _pendingOrders.removeWhere((o) => o.id == order.id);
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _updateStatus(OrderStatus status) async {
    if (_activeOrder == null) return;
    try {
      final updated = await context.read<AuthService>().api.updateOrderStatus(_activeOrder!.id, status);
      setState(() {
        if (status == OrderStatus.ENTREGADO || status == OrderStatus.CANCELADO) {
          _stopTracking();
          _activeOrder = null;
          _loadOrders();
        } else {
          _activeOrder = updated;
        }
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _startTracking() {
    if (_isTracking || _activeOrder == null) return;
    setState(() => _isTracking = true);
    _locationSub = _locationService.getPositionStream().listen((pos) {
      if (_activeOrder != null && _wsService.isConnected) {
        _wsService.sendLocation(pos.latitude, pos.longitude, _activeOrder!.id);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Compartiendo ubicacion con el cliente'), backgroundColor: Colors.green));
  }

  void _stopTracking() {
    _locationSub?.cancel();
    _locationSub = null;
    setState(() => _isTracking = false);
  }

  @override
  void dispose() {
    _stopTracking();
    _wsService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_activeOrder != null) return _buildActiveOrderView();

    return RefreshIndicator(
      onRefresh: _loadOrders,
      child: _pendingOrders.isEmpty
        ? const Center(child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.local_shipping_outlined, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text('No hay pedidos pendientes', style: TextStyle(fontSize: 18, color: Colors.grey)),
            ],
          ))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _pendingOrders.length,
            itemBuilder: (context, index) {
              final order = _pendingOrders[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Pedido #${order.id}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                          Text('\$${order.total.toStringAsFixed(2)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Theme.of(context).colorScheme.primary)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(children: [const Icon(Icons.restaurant, size: 16), const SizedBox(width: 4), Text(order.restaurant.name)]),
                      const SizedBox(height: 4),
                      Row(children: [const Icon(Icons.location_on, size: 16), const SizedBox(width: 4), Expanded(child: Text(order.address.street, maxLines: 1, overflow: TextOverflow.ellipsis))]),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => Navigator.push(context, MaterialPageRoute(
                                builder: (_) => MapScreen(lat: order.address.lat, lon: order.address.lon, title: order.address.label),
                              )),
                              icon: const Icon(Icons.map),
                              label: const Text('Ver mapa'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => _acceptOrder(order),
                              icon: const Icon(Icons.check),
                              label: const Text('Aceptar'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
    );
  }

  Widget _buildActiveOrderView() {
    final order = _activeOrder!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Icon(Icons.delivery_dining, size: 48),
                  const SizedBox(height: 8),
                  Text('Pedido Activo #${order.id}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                  Text('Estado: ${order.status.name}', style: const TextStyle(fontSize: 16)),
                  if (_isTracking) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(12)),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.gps_fixed, color: Colors.white, size: 16),
                        SizedBox(width: 4),
                        Text('Compartiendo ubicacion', style: TextStyle(color: Colors.white, fontSize: 12)),
                      ]),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(child: ListTile(leading: const Icon(Icons.restaurant), title: Text(order.restaurant.name), subtitle: const Text('Restaurante'))),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.location_on),
              title: Text(order.address.label),
              subtitle: Text(order.address.street, maxLines: 2),
              trailing: IconButton(
                icon: const Icon(Icons.map),
                onPressed: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => MapScreen(lat: order.address.lat, lon: order.address.lon, title: order.address.label),
                )),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(padding: EdgeInsets.all(16), child: Text('Productos', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                ...order.items.map((item) => ListTile(title: Text(item.product.name), trailing: Text('x${item.quantity}'))),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (order.status == OrderStatus.ACEPTADO)
            FilledButton.icon(
              onPressed: () { _startTracking(); _updateStatus(OrderStatus.EN_CAMINO); },
              icon: const Icon(Icons.directions_bike),
              label: const Text('Iniciar entrega'),
              style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
            ),
          if (order.status == OrderStatus.EN_CAMINO)
            FilledButton.icon(
              onPressed: () => _updateStatus(OrderStatus.ENTREGADO),
              icon: const Icon(Icons.check_circle),
              label: const Text('Marcar como entregado'),
              style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 50), backgroundColor: Colors.green),
            ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _updateStatus(OrderStatus.CANCELADO),
            icon: const Icon(Icons.cancel),
            label: const Text('Cancelar pedido'),
            style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 50), foregroundColor: Colors.red),
          ),
        ],
      ),
    );
  }
}
