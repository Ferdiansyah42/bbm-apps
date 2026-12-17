import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../../features/settings/providers/settings_provider.dart';
import '../constants/app_constants.dart';
import '../utils/haversine_calculator.dart';

/// Status evaluasi spasial dan keamanan GPS nelayan
enum GeofenceValidationStatus {
  initial,
  checking,
  validInside, // Berada di dalam radius SPBN, GPS asli, akurasi memadai
  outsideGeofence, // Berada di luar batas radius fisik SPBN (d > Rspbn)
  mockGpsDetected, // TERDETEKSI LOKASI PALSU (FAKE GPS)
  accuracyTooLow, // Galat akurasi GPS melebihi 35.0 meter
  permissionDenied, // Izin akses lokasi ditolak oleh pengguna
  serviceDisabled, // Layanan GPS perangkat nonaktif
  error,
}

/// State representasi hasil validasi geofencing dan anti-mock GPS
class GeofenceSecurityState {
  final GeofenceValidationStatus status;
  final Position? position;
  final double? distanceMeters;
  final double? radiusMeters;
  final bool isInsideGeofence;
  final bool isMocked;
  final double? accuracy;
  final String message;
  final DateTime timestamp;

  const GeofenceSecurityState({
    required this.status,
    this.position,
    this.distanceMeters,
    this.radiusMeters,
    this.isInsideGeofence = false,
    this.isMocked = false,
    this.accuracy,
    required this.message,
    required this.timestamp,
  });

  /// Status apakah nelayan memenuhi semua syarat untuk mengambil tiket antrean:
  /// (1) Berada di radius SPBN, (2) isMocked == false, (3) accuracy <= 35m
  bool get canTakeQueue =>
      status == GeofenceValidationStatus.validInside &&
      isInsideGeofence &&
      !isMocked &&
      (accuracy ?? 999.0) <= AppConstants.maxAllowedGpsAccuracyMeters;

  /// Apakah pembacaan koordinat GPS tersedia (terlepas dari di dalam/luar radius)
  bool get hasPosition => position != null && distanceMeters != null;

  /// Format jarak lengkap dalam meter / kilometer
  String get formattedDistance {
    final d = distanceMeters;
    if (d == null) return '-';
    if (d >= 1000.0) {
      return '${(d / 1000.0).toStringAsFixed(2)} km (${d.toStringAsFixed(0)} m)';
    }
    return '${d.toStringAsFixed(1)} m';
  }

  /// Format jarak ringkas untuk badge atau header
  String get formattedShortDistance {
    final d = distanceMeters;
    if (d == null) return '-';
    if (d >= 1000.0) {
      return '${(d / 1000.0).toStringAsFixed(2)} km';
    }
    return '${d.toStringAsFixed(0)} m';
  }

  factory GeofenceSecurityState.initial() => GeofenceSecurityState(
        status: GeofenceValidationStatus.initial,
        message: 'Menginisialisasi sensor lokasi...',
        timestamp: DateTime.now(),
      );

  factory GeofenceSecurityState.checking() => GeofenceSecurityState(
        status: GeofenceValidationStatus.checking,
        message: 'Memindai posisi GPS dan memvalidasi geofence SPBN...',
        timestamp: DateTime.now(),
      );

  factory GeofenceSecurityState.serviceDisabled() => GeofenceSecurityState(
        status: GeofenceValidationStatus.serviceDisabled,
        message: 'Layanan lokasi (GPS) pada smartphone belum aktif. Mohon aktifkan GPS.',
        timestamp: DateTime.now(),
      );

  factory GeofenceSecurityState.permissionDenied() => GeofenceSecurityState(
        status: GeofenceValidationStatus.permissionDenied,
        message: 'Izin lokasi ditolak. Aplikasi memerlukan izin lokasi presisi untuk antrean SPBN.',
        timestamp: DateTime.now(),
      );

  factory GeofenceSecurityState.mockDetected(
    Position position, {
    double? distanceMeters,
    double? radiusMeters,
  }) =>
      GeofenceSecurityState(
        status: GeofenceValidationStatus.mockGpsDetected,
        position: position,
        distanceMeters: distanceMeters,
        radiusMeters: radiusMeters,
        isMocked: true,
        accuracy: position.accuracy,
        message: LocationSecurityService.mockGpsWarning,
        timestamp: DateTime.now(),
      );

  factory GeofenceSecurityState.accuracyTooLow(
    Position position, {
    double? distanceMeters,
    double? radiusMeters,
  }) =>
      GeofenceSecurityState(
        status: GeofenceValidationStatus.accuracyTooLow,
        position: position,
        distanceMeters: distanceMeters,
        radiusMeters: radiusMeters,
        isMocked: position.isMocked,
        accuracy: position.accuracy,
        message:
            'Akurasi sinyal GPS lemah (${position.accuracy.toStringAsFixed(1)} m > ${AppConstants.maxAllowedGpsAccuracyMeters} m). Harap bergerak ke ruang terbuka.',
        timestamp: DateTime.now(),
      );

  factory GeofenceSecurityState.outsideGeofence({
    required Position position,
    required double distanceMeters,
    required double radiusMeters,
  }) =>
      GeofenceSecurityState(
        status: GeofenceValidationStatus.outsideGeofence,
        position: position,
        distanceMeters: distanceMeters,
        radiusMeters: radiusMeters,
        isInsideGeofence: false,
        isMocked: false,
        accuracy: position.accuracy,
        message:
            'Anda berada di luar radius SPBN (${distanceMeters.toStringAsFixed(1)} m dari pusat dermaga, batas: ${radiusMeters.toStringAsFixed(0)} m).',
        timestamp: DateTime.now(),
      );

  factory GeofenceSecurityState.validInside({
    required Position position,
    required double distanceMeters,
    required double radiusMeters,
  }) =>
      GeofenceSecurityState(
        status: GeofenceValidationStatus.validInside,
        position: position,
        distanceMeters: distanceMeters,
        radiusMeters: radiusMeters,
        isInsideGeofence: true,
        isMocked: false,
        accuracy: position.accuracy,
        message:
            'Lokasi terverifikasi di area SPBN (${distanceMeters.toStringAsFixed(1)} m dari pusat, akurasi: ${position.accuracy.toStringAsFixed(1)} m).',
        timestamp: DateTime.now(),
      );
}

/// Service untuk mengevaluasi posisi GPS, Haversine geofence, dan keamanan anti-Fake GPS.
/// Sesuai spesifikasi Lapis 1 Blueprint TA.
class LocationSecurityService {
  static const String mockGpsWarning = 'TERDETEKSI LOKASI PALSU (FAKE GPS)';

  const LocationSecurityService();

  /// Memeriksa status service GPS aktif dan meminta izin jika diperlukan
  Future<bool> checkPermission() async {
    try {
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled()
          .timeout(const Duration(seconds: 5));
      if (!serviceEnabled) {
        return false;
      }

      LocationPermission permission = await Geolocator.checkPermission()
          .timeout(const Duration(seconds: 5));
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission()
            .timeout(const Duration(seconds: 15));
        if (permission == LocationPermission.denied) {
          return false;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return false;
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  /// Membuka pengaturan lokasi sistem (untuk mengaktifkan GPS)
  Future<bool> openLocationSettings() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (_) {
      return false;
    }
  }

  /// Membuka pengaturan izin aplikasi (jika izin lokasi ditolak permanen)
  Future<bool> openAppSettings() async {
    try {
      return await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }

  /// Mengambil objek Position GPS asli saat ini (dipakai Admin untuk set titik pusat SPBN/uji)
  Future<Position?> getRawCurrentPosition() async {
    final hasAccess = await checkPermission();
    if (!hasAccess) return null;

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
    } catch (_) {
      try {
        return await Geolocator.getLastKnownPosition();
      } catch (_) {
        return null;
      }
    }
  }

  /// Mengevaluasi objek Position secara deterministik
  GeofenceSecurityState evaluatePosition(
    Position position, {
    double spbnLat = AppConstants.defaultSpbnLatitude,
    double spbnLon = AppConstants.defaultSpbnLongitude,
    double radiusMeters = AppConstants.defaultGeofenceRadiusMeters,
  }) {
    // Hitung jarak menggunakan Haversine Formula (R_bumi = 6.371.000 m)
    final double distance = HaversineCalculator.calculateDistance(
      lat1: position.latitude,
      lon1: position.longitude,
      lat2: spbnLat,
      lon2: spbnLon,
    );

    // 1. Deteksi Fake GPS / Mock Location (kebijakan fail-closed)
    if (position.isMocked) {
      return GeofenceSecurityState.mockDetected(
        position,
        distanceMeters: distance,
        radiusMeters: radiusMeters,
      );
    }

    // 2. Validasi Akurasi Sinyal GPS (accuracy <= 35.0 meter)
    if (position.accuracy > AppConstants.maxAllowedGpsAccuracyMeters) {
      return GeofenceSecurityState.accuracyTooLow(
        position,
        distanceMeters: distance,
        radiusMeters: radiusMeters,
      );
    }

    // 3. Validasi Radius Geofence (distance <= radiusMeters)
    if (distance <= radiusMeters) {
      return GeofenceSecurityState.validInside(
        position: position,
        distanceMeters: distance,
        radiusMeters: radiusMeters,
      );
    } else {
      return GeofenceSecurityState.outsideGeofence(
        position: position,
        distanceMeters: distance,
        radiusMeters: radiusMeters,
      );
    }
  }

  /// Mengambil posisi saat ini secara langsung dari sensor GPS dan mengevaluasinya
  Future<GeofenceSecurityState> getCurrentLocationSecurity({
    double spbnLat = AppConstants.defaultSpbnLatitude,
    double spbnLon = AppConstants.defaultSpbnLongitude,
    double radiusMeters = AppConstants.defaultGeofenceRadiusMeters,
  }) async {
    try {
      final bool serviceEnabled = await Geolocator.isLocationServiceEnabled()
          .timeout(const Duration(seconds: 5));
      if (!serviceEnabled) {
        return GeofenceSecurityState.serviceDisabled();
      }

      LocationPermission permission = await Geolocator.checkPermission()
          .timeout(const Duration(seconds: 5));
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission()
            .timeout(const Duration(seconds: 15));
        if (permission == LocationPermission.denied) {
          return GeofenceSecurityState.permissionDenied();
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return GeofenceSecurityState.permissionDenied();
      }

      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 12),
          ),
        );
      } catch (_) {
        // Fallback ke posisi terakhir perangkat jika lock satelit baru timeout
        try {
          position = await Geolocator.getLastKnownPosition()
              .timeout(const Duration(seconds: 3));
        } catch (_) {
          position = null;
        }
      }

      if (position == null) {
        return GeofenceSecurityState(
          status: GeofenceValidationStatus.error,
          radiusMeters: radiusMeters,
          message:
              'Sinyal GPS belum terkunci. Pastikan berada di ruang terbuka lalu tekan Segarkan GPS.',
          timestamp: DateTime.now(),
        );
      }

      return evaluatePosition(
        position,
        spbnLat: spbnLat,
        spbnLon: spbnLon,
        radiusMeters: radiusMeters,
      );
    } catch (e) {
      return GeofenceSecurityState(
        status: GeofenceValidationStatus.error,
        radiusMeters: radiusMeters,
        message: 'Sensor GPS tidak tersedia atau gagal diakses: $e',
        timestamp: DateTime.now(),
      );
    }
  }

  /// Stream posisi GPS live dari perangkat
  Stream<Position> getPositionStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 2, // Update setiap perubahan 2 meter
      ),
    );
  }
}

// -------------------------------------------------------------
// Riverpod Providers untuk Geofence & Location Security
// -------------------------------------------------------------

/// Provider instance singleton LocationSecurityService
final locationSecurityServiceProvider = Provider<LocationSecurityService>((ref) {
  return const LocationSecurityService();
});

/// StreamProvider untuk posisi GPS mentah perangkat secara real-time
final rawPositionStreamProvider = StreamProvider.autoDispose<Position>((ref) async* {
  final service = ref.watch(locationSecurityServiceProvider);
  final hasPermission = await service.checkPermission();
  if (!hasPermission) {
    throw Exception('Izin lokasi ditolak atau GPS tidak aktif.');
  }

  yield* service.getPositionStream();
});

/// StreamProvider untuk status keamanan Geofencing secara real-time
final liveGeofenceSecurityProvider =
    StreamProvider.autoDispose<GeofenceSecurityState>((ref) async* {
  final service = ref.watch(locationSecurityServiceProvider);
  final settings = ref.watch(settingsProvider);

  final double spbnLat = settings.latitude;
  final double spbnLon = settings.longitude;
  final double radiusMeters = settings.radiusMeters;

  final hasPermission = await service.checkPermission();
  if (!hasPermission) {
    yield GeofenceSecurityState.permissionDenied();
    return;
  }

  // Emisi evaluasi pertama
  final initialStatus = await service.getCurrentLocationSecurity(
    spbnLat: spbnLat,
    spbnLon: spbnLon,
    radiusMeters: radiusMeters,
  );
  yield initialStatus;

  // Lanjutkan dengan stream pergerakan nelayan
  await for (final position in service.getPositionStream()) {
    yield service.evaluatePosition(
      position,
      spbnLat: spbnLat,
      spbnLon: spbnLon,
      radiusMeters: radiusMeters,
    );
  }
});

/// AsyncNotifier utama untuk pelacakan GPS real-time, evaluasi Haversine & Anti-Mock GPS.
/// Otomatis tersinkronisasi dengan koordinat & radius yang diatur Admin pada [settingsProvider].
class GeofenceSecurityNotifier extends AsyncNotifier<GeofenceSecurityState> {
  StreamSubscription<Position>? _positionSub;
  Position? _lastRealPosition;
  bool _isManualSimulation = false;

  @override
  FutureOr<GeofenceSecurityState> build() async {
    final service = ref.watch(locationSecurityServiceProvider);
    final settings = ref.watch(settingsProvider);

    ref.onDispose(() {
      _positionSub?.cancel();
      _positionSub = null;
    });

    // Jika sudah ada posisi GPS asli sebelumnya dan Admin baru mengubah koordinat/radius/saklar,
    // langsung hitung ulang jarak tanpa menunggu cold-start GPS lagi.
    if (_lastRealPosition != null && !_isManualSimulation) {
      _ensureLiveStreamStarted(service);
      return service.evaluatePosition(
        _lastRealPosition!,
        spbnLat: settings.latitude,
        spbnLon: settings.longitude,
        radiusMeters: settings.radiusMeters,
      );
    }

    final initialResult = await service.getCurrentLocationSecurity(
      spbnLat: settings.latitude,
      spbnLon: settings.longitude,
      radiusMeters: settings.radiusMeters,
    );

    if (initialResult.position != null) {
      _lastRealPosition = initialResult.position;
      _ensureLiveStreamStarted(service);
    }

    return initialResult;
  }

  /// Mulai mendengarkan pergerakan GPS live agar jarak (meter) selalu terbarui otomatis
  void _ensureLiveStreamStarted(LocationSecurityService service) {
    if (_positionSub != null) return;
    try {
      _positionSub = service.getPositionStream().listen(
        (position) {
          if (_isManualSimulation) return;
          _lastRealPosition = position;
          final currentSettings = ref.read(settingsProvider);
          final evaluated = service.evaluatePosition(
            position,
            spbnLat: currentSettings.latitude,
            spbnLon: currentSettings.longitude,
            radiusMeters: currentSettings.radiusMeters,
          );
          state = AsyncValue.data(evaluated);
        },
        onError: (_) {
          // Biarkan state terakhir bertahan jika terjadi gangguan sinyal sementara
        },
      );
    } catch (_) {
      // Abaikan pada lingkungan tanpa plugin GPS native (misal unit test VM)
    }
  }

  /// Memindai ulang lokasi GPS perangkat saat ini secara paksa
  Future<void> refreshLocation() async {
    _isManualSimulation = false;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final service = ref.read(locationSecurityServiceProvider);
      final settings = ref.read(settingsProvider);
      final result = await service.getCurrentLocationSecurity(
        spbnLat: settings.latitude,
        spbnLon: settings.longitude,
        radiusMeters: settings.radiusMeters,
      );
      if (result.position != null) {
        _lastRealPosition = result.position;
        _ensureLiveStreamStarted(service);
      }
      return result;
    });
  }

  /// Metode simulasi untuk skenario unit/demo khusus
  void simulateLocation({
    required double latitude,
    required double longitude,
    required bool isMocked,
    required double accuracy,
  }) {
    _isManualSimulation = true;
    final service = ref.read(locationSecurityServiceProvider);
    final settings = ref.read(settingsProvider);

    final mockPosition = Position(
      latitude: latitude,
      longitude: longitude,
      timestamp: DateTime.now(),
      accuracy: accuracy,
      altitude: 0.0,
      altitudeAccuracy: 0.0,
      heading: 0.0,
      headingAccuracy: 0.0,
      speed: 0.0,
      speedAccuracy: 0.0,
      isMocked: isMocked,
    );

    final evaluation = service.evaluatePosition(
      mockPosition,
      spbnLat: settings.latitude,
      spbnLon: settings.longitude,
      radiusMeters: settings.radiusMeters,
    );

    state = AsyncValue.data(evaluation);
  }
}

final geofenceSecurityNotifierProvider =
    AsyncNotifierProvider<GeofenceSecurityNotifier, GeofenceSecurityState>(
  GeofenceSecurityNotifier.new,
);
