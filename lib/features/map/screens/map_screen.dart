import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapScreen extends StatefulWidget {
  final double lat;
  final double lon;
  final String title;
  final bool showCourierLocation;
  final Stream<LatLng>? courierLocationStream;

  const MapScreen({
    super.key,
    required this.lat,
    required this.lon,
    required this.title,
    this.showCourierLocation = false,
    this.courierLocationStream,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _controller;
  LatLng? _courierPosition;
  final Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _markers.add(Marker(
      markerId: const MarkerId('destination'),
      position: LatLng(widget.lat, widget.lon),
      infoWindow: InfoWindow(title: widget.title),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
    ));

    widget.courierLocationStream?.listen((position) {
      setState(() {
        _courierPosition = position;
        _markers.removeWhere((m) => m.markerId.value == 'courier');
        _markers.add(Marker(
          markerId: const MarkerId('courier'),
          position: position,
          infoWindow: const InfoWindow(title: 'Repartidor'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        ));
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: GoogleMap(
        initialCameraPosition: CameraPosition(target: LatLng(widget.lat, widget.lon), zoom: 15),
        markers: _markers,
        onMapCreated: (controller) => _controller = controller,
        myLocationEnabled: true,
        myLocationButtonEnabled: true,
      ),
      floatingActionButton: _courierPosition != null
        ? FloatingActionButton(
            onPressed: () => _controller?.animateCamera(CameraUpdate.newLatLng(_courierPosition!)),
            child: const Icon(Icons.delivery_dining),
          )
        : null,
    );
  }
}
