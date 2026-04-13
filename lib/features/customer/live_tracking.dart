import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:get/get.dart';
import 'package:customer_app/widgets/common.dart';
import 'package:customer_app/core/state.dart';
import 'package:customer_app/core/constants.dart';

class LiveTrackingScreen extends StatefulWidget {
  final String jobUuid;
  const LiveTrackingScreen({super.key, required this.jobUuid});

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> {
  final Completer<GoogleMapController> _controller = Completer<GoogleMapController>();
  final RxMap<MarkerId, Marker> _markers = <MarkerId, Marker>{}.obs;
  Timer? _timer;

  static const CameraPosition _kInitialPosition = CameraPosition(
    target: LatLng(30.7333, 76.7794), // Chandigarh default
    zoom: 14.4746,
  );

  @override
  void initState() {
    super.initState();
    _startTracking();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTracking() {
    _fetchLocation();
    _timer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _fetchLocation();
    });
  }

  Future<void> _fetchLocation() async {
    final controller = Get.find<AppController>();
    final data = await controller.getJobTracking(widget.jobUuid);
    
    if (data != null) {
      final double? lat = double.tryParse(data['latitude']?.toString() ?? '');
      final double? lng = double.tryParse(data['longitude']?.toString() ?? '');

      if (lat != null && lng != null) {
        final position = LatLng(lat, lng);
        _updateVendorMarker(position);
        _animateToPosition(position);
      }
    }
  }

  void _updateVendorMarker(LatLng position) {
    const markerId = MarkerId('vendor_location');
    final marker = Marker(
      markerId: markerId,
      position: position,
      infoWindow: InfoWindow(title: Get.find<AppController>().t('assignedVendor')),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
    );
    _markers[markerId] = marker;
  }

  Future<void> _animateToPosition(LatLng position) async {
    final GoogleMapController controller = await _controller.future;
    controller.animateCamera(CameraUpdate.newLatLng(position));
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AppController>();
    final t = controller.t;

    return Scaffold(
      appBar: AppBar(
        title: Text(t('trackLocation')),
        backgroundColor: AppThemeColors.surface(context),
        foregroundColor: AppThemeColors.textPrimary(context),
        elevation: 0,
      ),
      body: Stack(
        children: [
          Obx(() => GoogleMap(
            mapType: MapType.normal,
            initialCameraPosition: _kInitialPosition,
            markers: Set<Marker>.of(_markers.values),
            onMapCreated: (GoogleMapController controller) {
              _controller.complete(controller);
            },
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
          )),
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: AppCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    t('vendorEnRoute'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t('liveTrackingSubtitle'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppThemeColors.textSecondary(context), fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
