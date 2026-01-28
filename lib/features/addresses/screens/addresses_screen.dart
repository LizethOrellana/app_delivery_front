import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../../../core/models/models.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/location_service.dart';

class AddressesScreen extends StatefulWidget {
  const AddressesScreen({super.key});
  @override
  State<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends State<AddressesScreen> {
  List<Address> _addresses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAddresses();
  }

  Future<void> _loadAddresses() async {
    setState(() => _isLoading = true);
    try {
      _addresses = await context.read<AuthService>().api.getAddresses();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _addAddress() async {
    final result = await Navigator.push<Address>(context, MaterialPageRoute(builder: (_) => const _AddAddressScreen()));
    if (result != null) {
      try {
        await context.read<AuthService>().api.addAddress(result);
        await _loadAddresses();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Direccion agregada'), backgroundColor: Colors.green));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
        ? const Center(child: CircularProgressIndicator())
        : _addresses.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.location_off, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  const Text('No tienes direcciones guardadas'),
                  const SizedBox(height: 16),
                  FilledButton.icon(onPressed: _addAddress, icon: const Icon(Icons.add), label: const Text('Agregar direccion')),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadAddresses,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _addresses.length,
                itemBuilder: (context, index) {
                  final a = _addresses[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                        child: Icon(Icons.location_on, color: Theme.of(context).colorScheme.primary),
                      ),
                      title: Text(a.label, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.street, maxLines: 2, overflow: TextOverflow.ellipsis),
                          if (a.reference != null) Text(a.reference!, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                        ],
                      ),
                      isThreeLine: true,
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: _addresses.isNotEmpty
        ? FloatingActionButton(onPressed: _addAddress, child: const Icon(Icons.add))
        : null,
    );
  }
}

// === ADD ADDRESS SCREEN WITH MAP ===
class _AddAddressScreen extends StatefulWidget {
  const _AddAddressScreen();
  @override
  State<_AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends State<_AddAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  final _labelCtrl = TextEditingController();
  final _streetCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  
  GoogleMapController? _mapController;
  LatLng? _selectedPosition;
  bool _isGettingLocation = false;
  bool _isGettingAddress = false;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isGettingLocation = true);
    final pos = await LocationService().getCurrentPosition();
    if (pos != null) {
      final latLng = LatLng(pos.latitude, pos.longitude);
      setState(() => _selectedPosition = latLng);
      _mapController?.animateCamera(CameraUpdate.newLatLng(latLng));
      await _getAddressFromCoordinates(latLng);
    }
    if (mounted) setState(() => _isGettingLocation = false);
  }

  Future<void> _getAddressFromCoordinates(LatLng pos) async {
    setState(() => _isGettingAddress = true);
    try {
      final address = await context.read<AuthService>().api.reverseGeocode(pos.latitude, pos.longitude);
      _streetCtrl.text = address;
    } catch (e) {
      _streetCtrl.text = 'Lat: ${pos.latitude.toStringAsFixed(6)}, Lon: ${pos.longitude.toStringAsFixed(6)}';
    }
    if (mounted) setState(() => _isGettingAddress = false);
  }

  void _onMapTap(LatLng pos) {
    setState(() => _selectedPosition = pos);
    _getAddressFromCoordinates(pos);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona una ubicacion en el mapa'), backgroundColor: Colors.red));
      return;
    }
    Navigator.pop(context, Address(
      label: _labelCtrl.text.trim(),
      street: _streetCtrl.text.trim(),
      reference: _refCtrl.text.trim().isEmpty ? null : _refCtrl.text.trim(),
      lat: _selectedPosition!.latitude,
      lon: _selectedPosition!.longitude,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva direccion')),
      body: Column(
        children: [
          // Map
          Expanded(
            flex: 2,
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(target: _selectedPosition ?? const LatLng(-12.0464, -77.0428), zoom: 15),
                  onMapCreated: (controller) => _mapController = controller,
                  onTap: _onMapTap,
                  markers: _selectedPosition != null ? {
                    Marker(markerId: const MarkerId('selected'), position: _selectedPosition!, draggable: true,
                      onDragEnd: (pos) { setState(() => _selectedPosition = pos); _getAddressFromCoordinates(pos); },
                    ),
                  } : {},
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                ),
                Positioned(
                  bottom: 16, right: 16,
                  child: FloatingActionButton.small(
                    onPressed: _isGettingLocation ? null : _getCurrentLocation,
                    child: _isGettingLocation ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location),
                  ),
                ),
                if (_isGettingAddress) const Positioned(top: 16, left: 0, right: 0, child: Center(child: Card(child: Padding(padding: EdgeInsets.all(8), child: Text('Obteniendo direccion...'))))),
              ],
            ),
          ),
          // Form
          Expanded(
            flex: 2,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _labelCtrl,
                      decoration: const InputDecoration(labelText: 'Etiqueta (Casa, Trabajo...)', prefixIcon: Icon(Icons.label), border: OutlineInputBorder()),
                      validator: (v) => v!.isEmpty ? 'Requerido' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _streetCtrl,
                      decoration: const InputDecoration(labelText: 'Direccion (automatica del mapa)', prefixIcon: Icon(Icons.location_on), border: OutlineInputBorder()),
                      readOnly: true,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _refCtrl,
                      decoration: const InputDecoration(labelText: 'Referencia (opcional)', prefixIcon: Icon(Icons.info), border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(onPressed: _save, icon: const Icon(Icons.save), label: const Text('Guardar direccion'),
                      style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
