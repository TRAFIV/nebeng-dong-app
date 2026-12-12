import 'package:flutter/material.dart';

import 'package:praktikum_mobile/core/app_clock.dart';
import 'package:praktikum_mobile/core/di/booking_repository_scope.dart';
import 'package:praktikum_mobile/core/di/map_service_scope.dart';
import 'package:praktikum_mobile/features/booking/data/booking_repository.dart';
import 'package:praktikum_mobile/features/booking/data/local_booking_repository.dart';
import 'package:praktikum_mobile/features/booking/viewmodels/ajukan_tebengan_view_model.dart';
import 'package:praktikum_mobile/shared/maps/models/map_location.dart';
import 'package:praktikum_mobile/shared/maps/services/open_map_service.dart';
import 'package:praktikum_mobile/shared/maps/views/location_picker_screen.dart';
import 'package:praktikum_mobile/shared/models/ride.dart';
import 'package:praktikum_mobile/shared/utils/rupiah_format.dart';
import 'package:praktikum_mobile/shared/widgets/app_button.dart';
import 'package:praktikum_mobile/shared/widgets/app_text_field.dart';
import 'package:praktikum_mobile/shared/widgets/state_views.dart';
import 'package:praktikum_mobile/shared/widgets/status_badge.dart';
import 'package:praktikum_mobile/shared/widgets/user_avatar.dart';
import 'package:praktikum_mobile/theme/app_colors.dart';
import 'package:praktikum_mobile/theme/app_spacing.dart';
import 'package:praktikum_mobile/theme/app_text_styles.dart';

/// Layar Ajukan Tebengan: pilih tanggal berangkat, tentukan titik jemput
/// (manual atau pin peta), tulis catatan, lalu kirim permintaan (FR-05, FR-06).
class AjukanTebenganScreen extends StatefulWidget {
  const AjukanTebenganScreen({
    super.key,
    required this.ride,
    this.repository,
    this.initialPickup = '',
    this.initialTripDate,
  });

  final Ride ride;
  final BookingRepository? repository;
  final String initialPickup;
  final DateTime? initialTripDate;

  @override
  State<AjukanTebenganScreen> createState() => _AjukanTebenganScreenState();
}

class _AjukanTebenganScreenState extends State<AjukanTebenganScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _pickupController;
  late final TextEditingController _noteController;

  late BookingRepository _repository;
  late AjukanTebenganViewModel _viewModel;
  bool _initialized = false;
  bool _ownsRepository = false;

  @override
  void initState() {
    super.initState();
    _pickupController = TextEditingController(text: widget.initialPickup);
    _noteController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;

    final scoped = BookingRepositoryScope.maybeOf(context);
    final candidate = widget.repository ?? scoped;
    _ownsRepository = candidate == null;
    _repository = candidate ?? LocalBookingRepository();
    _viewModel = AjukanTebenganViewModel(
      ride: widget.ride,
      repository: _repository,
      initialTripDate: widget.initialTripDate,
    );
    _initialized = true;
  }

  @override
  void dispose() {
    _pickupController.dispose();
    _noteController.dispose();
    if (_initialized) {
      _viewModel.dispose();
      if (_ownsRepository) _repository.dispose();
    }
    super.dispose();
  }

  Future<void> _pickOnMap() async {
    final scopedMap = MapServiceScope.maybeOf(context);
    final ownedService = scopedMap == null ? OpenMapService() : null;
    final service = scopedMap?.service ?? ownedService!;
    try {
      final picked = await Navigator.push<MapLocation>(
        context,
        MaterialPageRoute(
          builder: (_) => LocationPickerScreen(
            title: 'Pilih Titik Jemput',
            service: service,
            initialLocation:
                _viewModel.pickupPin ?? widget.ride.geography?.origin,
          ),
        ),
      );
      if (!mounted || picked == null) return;
      _viewModel.setPickupPin(picked);
      final text = picked.address.trim().isNotEmpty
          ? picked.address.trim()
          : picked.label.trim();
      if (text.isNotEmpty) {
        _pickupController.text = text;
      }
    } finally {
      ownedService?.close();
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final booking = await _viewModel.submitBooking(
      pickup: _pickupController.text,
      note: _noteController.text,
    );

    if (!mounted) return;

    if (booking != null) {
      Navigator.pop(context, booking);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ride = widget.ride;
    final today = AppClock.today();

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          title: const Text('Ajukan Tebengan'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.pop(context),
          ),
          shape: const Border(bottom: BorderSide(color: AppColors.border)),
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Ringkasan kecil (tidak mengulang kartu pengemudi + peta besar Info Tebengan)
                  _CompactRideSummary(ride: ride),
                  const SizedBox(height: AppSpacing.md),

                  // 2. Pilih tanggal berangkat (maks. 7 hari ke depan sesuai hari jalan)
                  Text('Tanggal berangkat', style: AppTextStyles.labelLarge),
                  const SizedBox(height: AppSpacing.sm),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final date in _viewModel.availableDates) ...[
                          ChoiceChip(
                            label: Text(_formatChipDate(date, today)),
                            selected: _isSameDay(date, _viewModel.selectedDate),
                            onSelected:
                                _viewModel.isSubmitting ||
                                    _viewModel.isBooked(date)
                                ? null
                                : (_) => _viewModel.selectDate(date),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                        ],
                      ],
                    ),
                  ),
                  if (!_viewModel.isSubmitting &&
                      _viewModel.isBooked(_viewModel.selectedDate)) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Kamu sudah memesan tebengan ini untuk tanggal itu. '
                      'Pilih tanggal lain, ya.',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.brandStrong,
                      ),
                    ),
                  ],
                  if (_viewModel.fieldErrors['trip_date'] != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _viewModel.fieldErrors['trip_date']!,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.brandStrong,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),

                  // 3. Pemilih pin titik jemput di peta
                  _PickupPinRow(
                    pin: _viewModel.pickupPin,
                    enabled: !_viewModel.isSubmitting,
                    onPick: _pickOnMap,
                    onClear: () => _viewModel.setPickupPin(null),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // 4. Field Titik Jemput (bisa diisi dari pin atau ketik manual)
                  AppTextField(
                    label: 'Titik Jemput',
                    controller: _pickupController,
                    hint: 'Tulis patokan atau pilih pin di peta',
                    enabled: !_viewModel.isSubmitting,
                    textInputAction: TextInputAction.next,
                    validator: _viewModel.validatePickup,
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // 5. Field Catatan buat pengemudi
                  AppTextField(
                    label: 'Catatan buat ${ride.driverName}',
                    hint: 'Contoh: pakai jaket hijau, tunggu di halte',
                    controller: _noteController,
                    enabled: !_viewModel.isSubmitting,
                    textInputAction: TextInputAction.done,
                    validator: _viewModel.validateNote,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Titik jemput sebaiknya dekat jalur tebengan ${ride.driverName}.',
                    style: AppTextStyles.caption,
                  ),
                  if (_viewModel.errorMessage != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    ErrorBanner(message: _viewModel.errorMessage!),
                  ],
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: AppButton(
                label: _viewModel.isSubmitting
                    ? 'Mengirim...'
                    : 'Kirim Permintaan!',
                onPressed: _viewModel.canSubmit ? _submit : null,
              ),
            ),
          ),
        ),
      ),
    );
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _formatChipDate(DateTime date, DateTime today) {
    final day = DateTime(date.year, date.month, date.day);
    final base = DateTime(today.year, today.month, today.day);
    final diff = day.difference(base).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Besok';
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${days[day.weekday - 1]}, ${day.day} ${months[day.month - 1]}';
  }
}

class _CompactRideSummary extends StatelessWidget {
  const _CompactRideSummary({required this.ride});

  final Ride ride;

  @override
  Widget build(BuildContext context) {
    final fareLabel = ride.farePerPerson > 0
        ? formatRupiah(ride.farePerPerson)
        : 'Ongkos belum diatur';
    return Container(
      padding: const EdgeInsets.all(AppSpacing.ms),
      decoration: AppDecorations.card,
      child: Row(
        children: [
          UserAvatar(name: ride.driverName, size: 40),
          const SizedBox(width: AppSpacing.ms),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${ride.driverName} · ${ride.departureTime}',
                  style: AppTextStyles.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${ride.origin} → ${ride.destination}',
                  style: AppTextStyles.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          StatusBadge(
            label: fareLabel,
            tone: ride.farePerPerson > 0
                ? StatusTone.brand
                : StatusTone.neutral,
          ),
        ],
      ),
    );
  }
}

class _PickupPinRow extends StatelessWidget {
  const _PickupPinRow({
    required this.pin,
    required this.enabled,
    required this.onPick,
    required this.onClear,
  });

  final MapLocation? pin;
  final bool enabled;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.ms),
      decoration: AppDecorations.card,
      child: Row(
        children: [
          Icon(
            pin == null ? Icons.add_location_alt_outlined : Icons.place_rounded,
            color: pin == null ? AppColors.textSecondary : AppColors.brand,
          ),
          const SizedBox(width: AppSpacing.ms),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pin == null ? 'Pin titik jemput (opsional)' : pin!.label,
                  style: AppTextStyles.labelLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  pin == null
                      ? 'Pilih di peta agar lokasi jemput lebih akurat'
                      : 'Pin peta tersimpan',
                  style: AppTextStyles.caption.copyWith(
                    color: pin == null
                        ? AppColors.textSecondary
                        : AppColors.successText,
                  ),
                ),
              ],
            ),
          ),
          if (pin != null)
            IconButton(
              tooltip: 'Hapus pin',
              onPressed: enabled ? onClear : null,
              icon: const Icon(Icons.close_rounded, size: 18),
            ),
          TextButton(
            onPressed: enabled ? onPick : null,
            child: Text(pin == null ? 'Pilih di peta' : 'Ubah'),
          ),
        ],
      ),
    );
  }
}
