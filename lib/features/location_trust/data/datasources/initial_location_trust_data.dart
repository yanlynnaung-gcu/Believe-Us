import 'package:thae_nge_lay/features/location_trust/domain/partner_location_arrival_model.dart';
import 'package:thae_nge_lay/features/location_trust/domain/trusted_place_model.dart';

List<TrustedPlaceModel> getInitialTrustedPlaces() => [
      TrustedPlaceModel(
        id: 'place-home',
        name: 'Sweet Home',
        iconName: 'home',
        latitude: 16.8295,
        longitude: 96.1305,
        radiusMeters: 150.0,
        notifyArrival: true,
        notifyDeparture: true,
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      ),
      TrustedPlaceModel(
        id: 'place-office',
        name: 'Tech Office (Hledan)',
        iconName: 'briefcase',
        latitude: 16.8271,
        longitude: 96.1284,
        radiusMeters: 150.0,
        notifyArrival: true,
        notifyDeparture: true,
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
      ),
      TrustedPlaceModel(
        id: 'place-cafe',
        name: 'Romantic Coffee Bar',
        iconName: 'coffee',
        latitude: 16.8053,
        longitude: 96.1558,
        radiusMeters: 150.0,
        notifyArrival: true,
        notifyDeparture: true,
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
      ),
    ];

List<PartnerLocationArrivalModel> getInitialArrivalLogs() => [
      PartnerLocationArrivalModel(
        id: 'log-1',
        userId: 'partner_thae_nge_lay',
        latitude: 16.8295,
        longitude: 96.1305,
        addressLine: 'No. 42, Pyay Road, Kamayut Township',
        placeName: 'Sweet Home',
        status: MovementStatus.stationary,
        speedKmh: 0.0,
        batteryLevel: 95,
        isCharging: false,
        arrivedAt: DateTime.now().subtract(const Duration(hours: 10)),
        departedAt: DateTime.now().subtract(const Duration(hours: 6)),
        lastUpdatedAt: DateTime.now().subtract(const Duration(hours: 6)),
      ),
      PartnerLocationArrivalModel(
        id: 'log-2',
        userId: 'partner_thae_nge_lay',
        latitude: 16.8271,
        longitude: 96.1284,
        addressLine: 'Hledan Center, Insein Road, Kamayut',
        placeName: 'Tech Office (Hledan)',
        status: MovementStatus.stationary,
        speedKmh: 0.0,
        batteryLevel: 84,
        isCharging: true,
        arrivedAt:
            DateTime.now().subtract(const Duration(hours: 5, minutes: 30)),
        departedAt:
            DateTime.now().subtract(const Duration(hours: 2, minutes: 18)),
        lastUpdatedAt:
            DateTime.now().subtract(const Duration(hours: 2, minutes: 18)),
      ),
      PartnerLocationArrivalModel(
        id: 'log-active',
        userId: 'partner_thae_nge_lay',
        latitude: 16.8295,
        longitude: 96.1305,
        addressLine: 'No. 42, Pyay Road, Kamayut Township',
        placeName: 'Sweet Home',
        status: MovementStatus.stationary,
        speedKmh: 0.0,
        batteryLevel: 78,
        isCharging: true,
        arrivedAt:
            DateTime.now().subtract(const Duration(hours: 2, minutes: 18)),
        departedAt: null,
        lastUpdatedAt: DateTime.now(),
      ),
    ];
