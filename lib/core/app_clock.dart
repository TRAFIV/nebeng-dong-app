abstract final class AppClock {
  static DateTime Function() now = DateTime.now;

  static DateTime today() {
    final current = now();
    return DateTime(current.year, current.month, current.day);
  }
}
