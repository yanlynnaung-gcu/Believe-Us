import 'dart:math' as math;
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:thae_nge_lay/core/theme/app_colors.dart';
import 'package:thae_nge_lay/features/home/controllers/couple_media_controller.dart';
import 'package:thae_nge_lay/features/location_trust/presentation/controllers/location_detail_controller.dart';
import 'package:thae_nge_lay/features/location_trust/presentation/widgets/wd_add_trusted_place_modal.dart';
import 'package:thae_nge_lay/features/location_trust/presentation/widgets/wd_arrival_log_sheet.dart';
import 'package:thae_nge_lay/features/location_trust/presentation/widgets/wd_distance_pill.dart';
import 'package:thae_nge_lay/features/location_trust/presentation/widgets/wd_location_header.dart';
import 'package:thae_nge_lay/features/location_trust/presentation/widgets/wd_location_map_view.dart';
import 'package:thae_nge_lay/features/location_trust/presentation/widgets/wd_map_control_panel.dart';

class PartnerLocationDetailScreen extends HookConsumerWidget {
  const PartnerLocationDetailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mapControllerRef = useRef<GoogleMapController?>(null);
    final vsync = useSingleTickerProvider();
    final tabController = useMemoized(
      () => TabController(length: 2, vsync: vsync),
      [vsync],
    );
    final sheetController = useMemoized(() => DraggableScrollableController());
    final pulseController = useAnimationController(
      duration: const Duration(milliseconds: 1000),
    );
    final pulseCurvedAnimation = useMemoized(
      () => CurvedAnimation(
        parent: pulseController,
        curve: Curves.easeInOut,
      ),
      [pulseController],
    );
    final pulseAnimation = useMemoized(
      () => Tween<double>(begin: 1.0, end: 1.35).animate(pulseCurvedAnimation),
      [pulseCurvedAnimation],
    );
    final isSheetMinimized = useState(false);

    useEffect(() {
      pulseController.repeat(reverse: true);

      void onSheetChanged() {
        if (sheetController.isAttached) {
          final isMin = sheetController.size <= 0.15;
          if (isMin != isSheetMinimized.value) {
            isSheetMinimized.value = isMin;
          }
        }
      }

      sheetController.addListener(onSheetChanged);
      return () {
        sheetController.removeListener(onSheetChanged);
        pulseCurvedAnimation.dispose();
        sheetController.dispose();
        tabController.dispose();
        mapControllerRef.value?.dispose();
      };
    }, [sheetController, tabController, pulseController, pulseCurvedAnimation]);

    void toggleSheet() {
      HapticFeedback.lightImpact();
      if (sheetController.isAttached) {
        if (sheetController.size > 0.55) {
          sheetController.animateTo(
            0.45,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          );
        } else if ((sheetController.size - 0.45).abs() > 0.02) {
          sheetController.animateTo(
            0.45,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          );
        }
      }
    }

    void expandSheet() {
      HapticFeedback.lightImpact();
      if (sheetController.isAttached && sheetController.size < 0.85) {
        sheetController.animateTo(
          0.88,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    }

    void centerOnPartner(double lat, double lng) {
      if (mapControllerRef.value != null) {
        mapControllerRef.value!.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(target: LatLng(lat, lng), zoom: 16.5),
          ),
        );
      }
    }

    void showBothOfUs(
      double userLat,
      double userLng,
      double partnerLat,
      double partnerLng,
    ) {
      if (mapControllerRef.value != null) {
        final southWest = LatLng(
          math.min(userLat, partnerLat) - 0.01,
          math.min(userLng, partnerLng) - 0.01,
        );
        final northEast = LatLng(
          math.max(userLat, partnerLat) + 0.01,
          math.max(userLng, partnerLng) + 0.01,
        );
        mapControllerRef.value!.animateCamera(
          CameraUpdate.newLatLngBounds(
            LatLngBounds(southwest: southWest, northeast: northEast),
            60,
          ),
        );
      }
    }

    final state = ref.watch(locationDetailControllerProvider);
    final coupleMedia = ref.watch(coupleMediaProvider);

    return Scaffold(
      backgroundColor: BelieveColors.background,
      body: Stack(
        children: [
          // 1. Interactive Map View
          SizedBox(
            height: 0.62.sh,
            width: double.infinity,
            child: RepaintBoundary(
              child: WdLocationMapView(
                state: state,
                coupleMedia: coupleMedia,
                pulseAnimation: pulseAnimation,
                onMapCreated: (controller) =>
                    mapControllerRef.value = controller,
              ),
            ),
          ),

          // 2. Top Navigation Header
          WdLocationHeader(
            partnerName: state.partnerName,
            onBack: () => context.pop(),
          ),

          // 3. Map Control Floating Action Buttons Panel
          WdMapControlPanel(
            isSheetMinimized: isSheetMinimized.value,
            onSync: () =>
                ref.read(locationDetailControllerProvider.notifier).refresh(),
            onCenterPartner: () =>
                centerOnPartner(state.partnerLatitude, state.partnerLongitude),
            onShowBoth: () => showBothOfUs(
              state.currentUserLatitude,
              state.currentUserLongitude,
              state.partnerLatitude,
              state.partnerLongitude,
            ),
            onToggleSheet: toggleSheet,
          ),

          // 4. Romantic Distance Pill
          WdDistancePill(distanceKm: state.distanceKm),

          // 5. Draggable Arrival Log & Trusted Places Sheet
          WdArrivalLogSheet(
            sheetController: sheetController,
            tabController: tabController,
            state: state,
            onToggleSheet: toggleSheet,
            onExpandSheet: expandSheet,
            onSendNudge: () {
              ref
                  .read(locationDetailControllerProvider.notifier)
                  .sendSafetyNudge();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('💌 Sweet safety heart nudge sent to partner!'),
                  backgroundColor: BelieveColors.primary,
                ),
              );
            },
            onLogSelected: (log) {
              ref
                  .read(locationDetailControllerProvider.notifier)
                  .selectArrivalLog(log);
              centerOnPartner(log.latitude, log.longitude);
            },
            onAddPlace: () => showAddTrustedPlaceModal(
              context,
              onSave:
                  ({
                    required String name,
                    required String iconName,
                    required double latitude,
                    required double longitude,
                  }) => ref
                      .read(locationDetailControllerProvider.notifier)
                      .addTrustedPlace(
                        name: name,
                        iconName: iconName,
                        latitude: latitude,
                        longitude: longitude,
                      ),
            ),
            onRefresh: () =>
                ref.read(locationDetailControllerProvider.notifier).refresh(),
          ),
        ],
      ),
    );
  }
}
