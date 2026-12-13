String formatDriverRating(double rating) => rating <= 0
    ? 'Belum dinilai'
    : rating.toStringAsFixed(1).replaceAll('.', ',');

String formatDriverStats(double rating, int tripCount) =>
    rating <= 0 && tripCount <= 0
    ? 'Pengemudi baru'
    : '${formatDriverRating(rating)} · Udah ${tripCount}x nebengin';
