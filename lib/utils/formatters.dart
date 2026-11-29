const _months = [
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

/// Format tanggal `dd/MM/yyyy` untuk isian formulir dan dialog.
String formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

/// Format bulan-tahun singkat, mis. `Nov 2026`, untuk daftar pengalaman.
String formatMonthYear(DateTime date) =>
    '${_months[date.month - 1]} ${date.year}';
