import 'dart:async';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:thae_nge_lay/core/network/websocket_sync_service.dart';
import 'package:thae_nge_lay/core/theme/app_colors.dart';
import 'package:thae_nge_lay/features/home/controllers/couple_media_controller.dart';
import 'package:thae_nge_lay/features/location/presentation/controllers/partner_location_notifier.dart';
import 'package:thae_nge_lay/features/location/presentation/utils/marker_loader_helper.dart';
import 'package:thae_nge_lay/features/location/presentation/utils/partner_map_animator.dart';
import 'package:thae_nge_lay/features/location/presentation/widgets/wd_distance_header_badge.dart';
import 'package:thae_nge_lay/features/location/presentation/widgets/wd_location_snackbars.dart';
import 'package:thae_nge_lay/features/location/presentation/widgets/wd_map_action_column.dart';
import 'package:thae_nge_lay/features/location/presentation/widgets/wd_partner_bottom_card.dart';
import 'package:thae_nge_lay/features/location/presentation/widgets/wd_partner_google_map.dart';
import 'package:thae_nge_lay/features/location/services/location_service.dart';

class PartnerMapScreen extends HookConsumerWidget {
  const PartnerMapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waveController = useAnimationController(
      duration: const Duration(milliseconds: 1000),
    );
    final animatorController = useAnimationController(
      duration: const Duration(milliseconds: 1000),
    );

    final mapControllerRef = useRef<GoogleMapController?>(null);
    final userLocationSubRef = useRef<StreamSubscription<Position>?>(null);
    final wsLocationSubRef = useRef<StreamSubscription<WebSocketEvent>?>(null);

    final userLatLng = useState<LatLng?>(null);
    final currentPartnerLatLng = useState<LatLng?>(null);
    final partnerMarkerIcon = useState<BitmapDescriptor?>(null);
    final userMarkerIcon = useState<BitmapDescriptor?>(null);
    final currentMapType = useState(MapType.normal);
    final isAutoTracking = useState(true);

    final animator = useMemoized(
      () => PartnerMapMovementAnimator(
        controller: animatorController,
        onTick: () {
          // Handled via listener below so state updates only when mounted
        },
      ),
      [animatorController],
    );

    Future<void> initLocations() async {
      userLocationSubRef.value?.cancel();
      wsLocationSubRef.value?.cancel();

      final locationSvc = ref.read(locationServiceProvider);
      final partner = ref.read(partnerLocationProvider);
      final media = ref.read(coupleMediaProvider);

      currentPartnerLatLng.value = LatLng(partner.latitude, partner.longitude);

      try {
        final pos = await locationSvc.getCurrentPosition();
        if (pos != null && context.mounted) {
          userLatLng.value = LatLng(pos.latitude, pos.longitude);
        }
      } catch (_) {
        if (context.mounted) {
          userLatLng.value = const LatLng(16.7795, 96.1603);
        }
      }

      try {
        userLocationSubRef.value = locationSvc.getPositionStream().listen((pos) {
          if (!context.mounted) return;
          final newLatLng = LatLng(pos.latitude, pos.longitude);
          final existing = userLatLng.value;
          if (existing == null ||
              (existing.latitude - newLatLng.latitude).abs() > 0.0001 ||
              (existing.longitude - newLatLng.longitude).abs() > 0.0001) {
            userLatLng.value = newLatLng;
          }
        });
      } catch (_) {}

      final ws = ref.read(webSocketSyncServiceProvider);
      wsLocationSubRef.value = ws.onEvent('LOCATION_UPDATE').listen((event) {
        final d = event.data;
        if (d.containsKey('latitude') && d.containsKey('longitude')) {
          final newLat = (d['latitude'] as num).toDouble();
          final newLng = (d['longitude'] as num).toDouble();
          animator.animateTo(
            LatLng(newLat, newLng),
            currentPartnerLatLng.value,
          );
        }
      });

      final icons = await loadCoupleMarkerIcons(media);
      if (context.mounted) {
        partnerMarkerIcon.value = icons['partner'];
        userMarkerIcon.value = icons['user'];
      }
    }

    useEffect(() {
      waveController.repeat(reverse: true);

      void onAnimTick() {
        final pos = animator.computeCurrentLatLng();
        if (pos != null && context.mounted) {
          currentPartnerLatLng.value = pos;
        }
      }

      void onAnimStatus(AnimationStatus status) {
        if (status == AnimationStatus.completed &&
            isAutoTracking.value &&
            mapControllerRef.value != null &&
            currentPartnerLatLng.value != null) {
          mapControllerRef.value!.animateCamera(
            CameraUpdate.newLatLng(currentPartnerLatLng.value!),
          );
        }
      }

      animator.animation.addListener(onAnimTick);
      animatorController.addStatusListener(onAnimStatus);
      WidgetsBinding.instance.addPostFrameCallback((_) => initLocations());

      return () {
        animator.animation.removeListener(onAnimTick);
        animatorController.removeStatusListener(onAnimStatus);
        userLocationSubRef.value?.cancel();
        wsLocationSubRef.value?.cancel();
        mapControllerRef.value?.dispose();
      };
    }, [waveController, animatorController]);

    void centerOnPartner() {
      HapticFeedback.lightImpact();
      isAutoTracking.value = true;
      if (mapControllerRef.value != null && currentPartnerLatLng.value != null) {
        mapControllerRef.value!.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(target: currentPartnerLatLng.value!, zoom: 16.0),
          ),
        );
      }
    }

    void centerOnUser() {
      HapticFeedback.lightImpact();
      isAutoTracking.value = false;
      if (mapControllerRef.value != null && userLatLng.value != null) {
        mapControllerRef.value!.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(target: userLatLng.value!, zoom: 16.0),
          ),
        );
      }
    }

    Future<void> refreshLocations() async {
      HapticFeedback.mediumImpact();
      ref.read(partnerLocationProvider.notifier).refreshPartnerStatus();
      try {
        final pos = await ref.read(locationServiceProvider).getCurrentPosition();
        if (pos != null && context.mounted) {
          userLatLng.value = LatLng(pos.latitude, pos.longitude);
        }
      } catch (_) {}
      PartnerMapMovementAnimator.fitBounds(
        controller: mapControllerRef.value,
        userLatLng: userLatLng.value,
        partnerLatLng: currentPartnerLatLng.value,
      );
      if (context.mounted) showLocationRefreshedSnackBar(context);
    }

    final partner = ref.watch(partnerLocationProvider);
    final media = ref.watch(coupleMediaProvider);
    final partnerPos =
        currentPartnerLatLng.value ?? LatLng(partner.latitude, partner.longitude);

    return Scaffold(
      backgroundColor: BelieveColors.background,
      appBar: AppBar(
        title: Text(
          'Where You Are ✨',
          style: GoogleFonts.playfairDisplay(
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        leading: IconButton(
          icon: const Icon(LucideIcons.chevronLeft, size: 24),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: Icon(
              currentMapType.value == MapType.normal
                  ? LucideIcons.layers
                  : LucideIcons.map,
            ),
            onPressed: () {
              currentMapType.value = currentMapType.value == MapType.normal
                  ? MapType.satellite
                  : MapType.normal;
            },
          ),
        ],
      ),
      body: SizedBox.expand(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: WdPartnerGoogleMap(
                  mapType: currentMapType.value,
                  partnerPos: partnerPos,
                  userPos: userLatLng.value,
                  partnerMarkerIcon: partnerMarkerIcon.value,
                  userMarkerIcon: userMarkerIcon.value,
                  partnerName: media.partnerName,
                  placeName: partner.placeName,
                  batteryLevel: partner.batteryLevel,
                  isCharging: partner.isCharging,
                  onMapCreated: (controller) {
                    mapControllerRef.value = controller;
                    Future.delayed(const Duration(milliseconds: 600), () {
                      PartnerMapMovementAnimator.fitBounds(
                        controller: mapControllerRef.value,
                        userLatLng: userLatLng.value,
                        partnerLatLng: currentPartnerLatLng.value,
                      );
                    });
                  },
                  onCameraMoveStarted: () {
                    if (isAutoTracking.value) {
                      isAutoTracking.value = false;
                    }
                  },
                ),
              ),
            ),
            WdDistanceHeaderBadge(
              distanceKm: partner.distanceKm ?? 0,
              waveAnimation: Tween<double>(begin: 0.85, end: 1.25).animate(
                CurvedAnimation(
                  parent: waveController,
                  curve: Curves.easeInOut,
                ),
              ),
            ),
            WdMapActionColumn(
              currentMapType: currentMapType.value,
              onCenterPartner: centerOnPartner,
              onRefreshLocations: refreshLocations,
              onCenterUser: centerOnUser,
              onToggleMapType: () {
                currentMapType.value = currentMapType.value == MapType.normal
                    ? MapType.satellite
                    : MapType.normal;
              },
            ),
            WdPartnerBottomCard(
              partnerName: media.partnerName,
              placeName: partner.placeName,
              distanceKm: partner.distanceKm ?? 0,
              batteryLevel: partner.batteryLevel,
              isCharging: partner.isCharging,
              onSendCheckInAlert: () => showCheckInAlertSnackBar(context),
            ),
          ],
        ),
      ),
    );
  }
}
