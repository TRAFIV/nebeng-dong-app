import 'package:praktikum_mobile/core/network/api_exception.dart';
import 'package:praktikum_mobile/core/view_model.dart';
import 'package:praktikum_mobile/features/booking/data/booking_repository.dart';
import 'package:praktikum_mobile/features/booking/models/booking.dart';

class PesananSayaViewModel extends ViewModel {
  PesananSayaViewModel({required this.repository}) {
    repository.addListener(_onRepositoryChanged);
  }

  final BookingRepository repository;
  bool _isLoading = false;
  String? _errorMessage;

  String? _newBookingId;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isSimulation => repository.isSimulation;

  List<Booking> get activeBookings => repository.activeBookings;
  List<Booking> get pastBookings => repository.pastBookings;
  bool get hasActiveBookings => activeBookings.isNotEmpty;
  bool get hasPastBookings => pastBookings.isNotEmpty;
  bool get isEmpty => activeBookings.isEmpty && pastBookings.isEmpty;

  bool isNew(String bookingId) => bookingId == _newBookingId;

  void markNewBooking(String bookingId) {
    _newBookingId = bookingId;
    publish();
  }

  void _onRepositoryChanged() {
    if (!isDisposed) {
      publish();
    }
  }

  Future<void> load({bool simulateError = false}) async {
    _isLoading = true;
    _errorMessage = null;
    publish();

    try {
      await repository.fetchBookings(simulateError: simulateError);
      _errorMessage = null;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      publish();
    }
  }

  Future<void> refresh() async {
    try {
      await repository.fetchBookings();
      _errorMessage = null;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    }
    publish();
  }

  @override
  void dispose() {
    repository.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}
