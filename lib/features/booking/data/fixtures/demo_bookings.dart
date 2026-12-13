import 'package:praktikum_mobile/features/booking/models/booking.dart';
import 'package:praktikum_mobile/shared/models/vehicle_kind.dart';

/// Data fixture untuk simulasi latihan Modul 2 (bukan data server nyata).
final List<Booking> demoBookings = [
  // 1. Pesanan Aktif (Diterima) - Taris Rafivdean
  Booking(
    id: 'booking-1',
    rideId: 'ride-1',
    driverName: 'Taris Rafivdean',
    driverRating: 4.8,
    driverTripCount: 32,
    vehicleType: VehicleKind.car,
    tripDate: DateTime(2026, 12, 12),
    departureTime: '07.30',
    schedule: 'Sab, 12 Des · 07.30',
    farePerPerson: 5000,
    origin: 'Jl. Khatib Sulaiman',
    destination: 'Kampus Unand',
    pickupLocation: 'Halte Trans Padang Ulak Karang',
    note: 'depan pagar biru',
    status: BookingStatus.diterima,
    tripStatus: BookingTripStatus.scheduled,
    timeline: const BookingTimeline(
      requestSentTime: '07.12',
      decisionTime: '07.15',
    ),
    updatedAtLabel: 'Diperbarui 07.15',
  ),

  // 2. Pesanan Aktif (Menunggu) - Duha Alul Bariq
  Booking(
    id: 'booking-2',
    rideId: 'ride-2',
    driverName: 'Duha Alul Bariq',
    driverRating: 4.9,
    driverTripCount: 18,
    vehicleType: VehicleKind.motor,
    tripDate: DateTime(2026, 12, 13),
    departureTime: '07.45',
    schedule: 'Min, 13 Des · 07.45',
    farePerPerson: 5000,
    origin: 'Kos Isan, Air Tawar',
    destination: 'Kampus Unand',
    pickupLocation: 'Depan Kos Isan',
    note: 'bawa ransel 1',
    status: BookingStatus.menunggu,
    tripStatus: BookingTripStatus.scheduled,
    timeline: const BookingTimeline(requestSentTime: '07.20'),
    updatedAtLabel: 'Diperbarui 07.20',
  ),

  // 3. Riwayat Pesanan (Ditolak) - M Shiddiq
  Booking(
    id: 'booking-3',
    rideId: 'ride-3',
    driverName: 'M Shiddiq',
    driverRating: 4.7,
    driverTripCount: 10,
    vehicleType: VehicleKind.car,
    tripDate: DateTime(2026, 12, 8),
    departureTime: '07.30',
    schedule: 'Sel, 8 Des · 07.30',
    farePerPerson: 5000,
    origin: 'Jl. Khatib Sulaiman',
    destination: 'Kampus Unand',
    pickupLocation: 'Halte Trans Padang Ulak Karang',
    note: 'depan pagar biru',
    status: BookingStatus.ditolak,
    tripStatus: BookingTripStatus.scheduled,
    timeline: const BookingTimeline(
      requestSentTime: '07.12',
      decisionTime: '07.20',
    ),
    updatedAtLabel: 'Diperbarui 07.20',
  ),

  // 4. Riwayat Pesanan (Dibatalkan) - Taris Rafivdean
  Booking(
    id: 'booking-4',
    rideId: 'ride-1',
    driverName: 'Taris Rafivdean',
    driverRating: 4.8,
    driverTripCount: 32,
    vehicleType: VehicleKind.car,
    tripDate: DateTime(2026, 12, 7),
    departureTime: '07.30',
    schedule: 'Sen, 7 Des · 07.30',
    farePerPerson: 5000,
    origin: 'Jl. Khatib Sulaiman',
    destination: 'Kampus Unand',
    pickupLocation: 'Halte Trans Padang Ulak Karang',
    note: 'depan pagar biru',
    status: BookingStatus.dibatalkan,
    tripStatus: BookingTripStatus.scheduled,
    timeline: const BookingTimeline(
      requestSentTime: '07.12',
      decisionTime: '07.15',
      cancelledTime: '08.40',
    ),
    updatedAtLabel: 'Diperbarui 08.40',
  ),
];
