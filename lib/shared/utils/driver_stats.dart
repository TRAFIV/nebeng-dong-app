/// "4,8"; pengemudi yang belum pernah dinilai bukan "0,0".
String formatDriverRating(double rating) => rating <= 0
    ? 'Belum dinilai'
    : rating.toStringAsFixed(1).replaceAll('.', ',');

/// "4,8 · Udah 34x nebengin", atau "Pengemudi baru" bila belum ada riwayat.
String formatDriverStats(double rating, int tripCount) =>
    rating <= 0 && tripCount <= 0
    ? 'Pengemudi baru'
    : '${formatDriverRating(rating)} · Udah ${tripCount}x nebengin';
