import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../../../core/models/models.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/websocket_service.dart';

class OrderDetailScreen extends StatefulWidget {
  final Order order;
  const OrderDetailScreen({super.key, required this.order});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late Order _order;
  final _wsService = WebSocketService();
  LatLng? _courierLocation;
  GoogleMapController? _mapController;
  StreamSubscription? _wsSub;

  @override
  void initState() {
    super.initState();
    _order = widget.order;
    if (_order.status == OrderStatus.EN_CAMINO) {
      _connectWebSocket();
    }
  }

  void _connectWebSocket() {
    final token = context.read<AuthService>().token;
    if (token != null) {
      _wsService.connect(token);
      _wsSub = _wsService.messages.listen((msg) {
        if (msg['type'] == 'location' && msg['orderId'] == _order.id) {
          final lat = (msg['lat'] as num).toDouble();
          final lon = (msg['lon'] as num).toDouble();
          setState(() => _courierLocation = LatLng(lat, lon));
          _mapController?.animateCamera(CameraUpdate.newLatLng(_courierLocation!));
        }
      });
    }
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    _wsService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showTracking = _order.status == OrderStatus.EN_CAMINO;

    return Scaffold(
      appBar: AppBar(title: Text('Pedido #${_order.id}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Theme.of(context).colorScheme.primaryContainer, borderRadius: BorderRadius.circular(12)),
                      child: Icon(Icons.receipt, color: Theme.of(context).colorScheme.primary),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Estado: ${_order.status.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Text('Fecha: ${_order.createdAt.toLocal().toString().substring(0, 16)}', style: TextStyle(color: Colors.grey[600])),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Live Tracking Map
            if (showTracking) ...[
              const Text('Seguimiento en vivo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 8),
              Card(
                clipBehavior: Clip.antiAlias,
                child: SizedBox(
                  height: 250,
                  child: Stack(
                    children: [
                      GoogleMap(
                        initialCameraPosition: CameraPosition(
                          target: _courierLocation ?? LatLng(_order.address.lat, _order.address.lon),
                          zoom: 15,
                        ),
                        onMapCreated: (controller) => _mapController = controller,
                        markers: {
                          // Destination marker
                          Marker(
                            markerId: const MarkerId('destination'),
                            position: LatLng(_order.address.lat, _order.address.lon),
                            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
                            infoWindow: InfoWindow(title: 'Destino', snippet: _order.address.label),
                          ),
                          // Courier marker
                          if (_courierLocation != null)
                            Marker(
                              markerId: const MarkerId('courier'),
                              position: _courierLocation!,
                              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
                              infoWindow: const InfoWindow(title: 'Repartidor'),
                            ),
                        },
                        myLocationEnabled: true,
                        zoomControlsEnabled: false,
                      ),
                      if (_courierLocation == null)
                        Container(
                          color: Colors.black26,
                          child: const Center(
                            child: Card(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircularProgressIndicator(),
                                    SizedBox(height: 12),
                                    Text('Esperando ubicacion del repartidor...'),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (_courierLocation != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, size: 16, color: Colors.blue),
                      const SizedBox(width: 4),
                      Text('Repartidor en camino', style: TextStyle(color: Colors.blue[700], fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
            ],

            // Restaurant
            const Text('Restaurante', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 8),
            Card(child: ListTile(leading: const Icon(Icons.restaurant), title: Text(_order.restaurant.name), subtitle: Text(_order.restaurant.description ?? ''))),
            const SizedBox(height: 16),

            // Address
            const Text('Direccion de entrega', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 8),
            Card(child: ListTile(leading: const Icon(Icons.location_on), title: Text(_order.address.label), subtitle: Text(_order.address.street, maxLines: 2))),
            const SizedBox(height: 16),

            // Items
            const Text('Productos', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: _order.items.map((item) => ListTile(
                  title: Text(item.product.name),
                  subtitle: Text('\$${item.unitPrice.toStringAsFixed(2)} x ${item.quantity}'),
                  trailing: Text('\$${item.lineTotal.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                )).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Total
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                    Text('\$${_order.total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
