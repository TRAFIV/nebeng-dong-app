import 'package:praktikum_mobile/core/app_clock.dart';
import 'package:praktikum_mobile/core/network/api_exception.dart';
import 'package:praktikum_mobile/core/view_model.dart';
import 'package:praktikum_mobile/features/booking/data/booking_repository.dart';
import 'package:praktikum_mobile/features/booking/models/booking.dart';
import 'package:praktikum_mobile/shared/maps/models/map_location.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';
import 'package:praktikum_mobile/shared/utils/departure.dart';

/// ViewModel untuk layar Ajukan Tebengan (FR-05, FR-06).
class AjukanTebenganViewModel extends ViewModel {
  AjukanTebenganViewModel({
    required this.ride,
    required this.repository,
    DateTime? initialTripDate,
    MapLocation? initialPickup,
    DateTime? today,
  }) {
    final base = _dateOnly(today ?? AppClock.today());
    availableDates = _buildAvailableDates(ride, base);
    final preferred = initialTripDate == null
        ? null
        : _dateOnly(initialTripDate);
    if (preferred != null &&
        availableDates.any((d) => _sameDay(d, preferred))) {
      _selectedDate = preferred;
    } else {
      _selectedDate = availableDates.firstWhere(
        (date) => !isBooked(date),
        orElse: () => availableDates.first,
      );
    }
    if (initialPickup != null && isPickupNear(initialPickup)) {
      _pickupPin = initialPickup;
    }
    repository.addListener(publish);
  }

  /// Sudah punya pesanan aktif di tebengan dan tanggal ini; server menolak
  /// pesanan ganda, jadi tanggalnya tidak bisa dipilih lagi.
  bool isBooked(DateTime date) => repository.hasActiveBooking(ride.id, date);

  /// Titik jemput harus dekat jalur; jalur yang tidak diketahui tidak dibatasi.
  bool isPickupNear(MapLocation place) =>
      ride.geography?.route.isNear(place.point) ?? true;

  bool get canSubmit => !_isSubmitting && !isBooked(_selectedDate);

  @override
  void dispose() {
    repository.removeListener(publish);
    super.dispose();
  }

  final Ride ride;
  final BookingRepository repository;
  late final List<DateTime> availableDates;

  late DateTime _selectedDate;
  MapLocation? _pickupPin;
  bool _isSubmitting = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const {};

  DateTime get selectedDate => _selectedDate;
  MapLocation? get pickupPin => _pickupPin;
  bool get hasPickupPin => _pickupPin != null;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  Map<String, String> get fieldErrors => _fieldErrors;

  void selectDate(DateTime date) {
    final normalized = _dateOnly(date);
    if (_sameDay(_selectedDate, normalized)) return;
    _selectedDate = normalized;
    _errorMessage = null;
    if (_fieldErrors.containsKey('trip_date')) {
      _fieldErrors = Map.of(_fieldErrors)..remove('trip_date');
    }
    publish();
  }

  void setPickupPin(MapLocation? pin) {
    _pickupPin = pin;
    _errorMessage = null;
    if (_fieldErrors.containsKey('pickup_location')) {
      _fieldErrors = Map.of(_fieldErrors)..remove('pickup_location');
    }
    publish();
  }

  String? validatePickup(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Titik jemput wajib diisi';
    }
    if (value.trim().length < 3) {
      return 'Titik jemput minimal 3 karakter';
    }
    // Teks saja tidak bisa dicek letaknya, jadi titiknya wajib ada di peta.
    if (ride.geography != null && _pickupPin == null) {
      return 'Tandai titiknya di peta dulu, ya';
    }
    return null;
  }

  String? validateNote(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (value.trim().length < 3) {
      return 'Catatan minimal 3 karakter bila diisi';
    }
    if (value.trim().length > 200) {
      return 'Catatan maksimal 200 karakter';
    }
    return null;
  }

  Future<Booking?> submitBooking({required String pickup, String? note}) async {
    final pickupError = validatePickup(pickup);
    if (pickupError != null) {
      _errorMessage = pickupError;
      publish();
      return null;
    }

    final noteError = validateNote(note);
    if (noteError != null) {
      _errorMessage = noteError;
      publish();
      return null;
    }

    if (!canSubmit) return null;
    _isSubmitting = true;
    _errorMessage = null;
    _fieldErrors = const {};
    publish();

    try {
      final booking = await repository.createBooking(
        ride: ride,
        tripDate: _selectedDate,
        pickupLocation: pickup.trim(),
        pickupLat: _pickupPin?.point.latitude,
        pickupLng: _pickupPin?.point.longitude,
        note: note,
      );
      _errorMessage = null;
      _fieldErrors = const {};
      return booking;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _fieldErrors = e.fieldErrors;
      return null;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return null;
    } finally {
      _isSubmitting = false;
      publish();
    }
  }

  static List<DateTime> _buildAvailableDates(Ride ride, DateTime today) {
    final days = ride.scheduleDays;
    final candidates = <DateTime>[];
    for (var offset = 0; offset <= 7; offset++) {
      final day = today.add(Duration(days: offset));
      if (hasDeparted(day, ride.departureTime)) continue;
      if (days == null || days.isEmpty || days.contains(day.weekday)) {
        candidates.add(day);
      }
    }
    return List.unmodifiable(candidates.isEmpty ? [today] : candidates);
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
