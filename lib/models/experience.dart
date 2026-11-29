import 'package:json_annotation/json_annotation.dart';

part 'experience.g.dart';

/// Pilihan kategori, sama dengan `Experience.EXPERIENCE_CHOICES` di Django
/// (value yang dikirim ke API -> label yang ditampilkan).
const Map<String, String> experienceCategories = {
  'internship': 'Internship',
  'research': 'Research',
  'volunteer': 'Volunteer',
  'part-time': 'Part-Time',
  'full-time': 'Full-Time',
  'freelance': 'Freelance',
};

/// Pengalaman portofolio yang disinkronkan dengan `/api/v1/experience/`.
///
/// Field mengikuti `ExperienceSerializer` di repositori `myportofolio`.
/// Field yang read-only di serializer (`id`, `category_display`,
/// `started_at`, `is_ongoing`, `star_count`, `starred_by_names`) diberi
/// `includeToJson: false` agar tidak ikut dikirim saat POST/PATCH.
@JsonSerializable(fieldRename: FieldRename.snake)
class Experience {
  const Experience({
    required this.title,
    required this.description,
    this.category = 'full-time',
    this.thumbnail = '',
    this.endedAt,
    this.id,
    this.categoryDisplay = '',
    this.startedAt,
    this.isOngoing = true,
    this.starCount = 0,
    this.starredByNames = '',
  });

  factory Experience.fromJson(Map<String, dynamic> json) =>
      _$ExperienceFromJson(json);

  /// UUID yang dibuat oleh Django.
  @JsonKey(includeToJson: false)
  final String? id;

  /// `CharField(max_length=255)`.
  final String title;

  /// Salah satu key [experienceCategories]; default model `full-time`.
  @JsonKey(defaultValue: 'full-time')
  final String category;

  /// Label kategori dari `get_category_display` (read-only).
  @JsonKey(includeToJson: false, defaultValue: '')
  final String categoryDisplay;

  /// `TextField`.
  final String description;

  /// `URLField(blank=True, null=True)`: `null` di API menjadi `''`.
  @JsonKey(defaultValue: '')
  final String thumbnail;

  /// Diisi otomatis oleh Django (`auto_now_add=True`).
  @JsonKey(includeToJson: false)
  final DateTime? startedAt;

  /// `null` berarti pengalaman masih berlangsung. Dikirim sebagai
  /// ISO 8601 UTC agar tidak menjadi datetime naive di Django.
  @JsonKey(toJson: _dateToJson)
  final DateTime? endedAt;

  @JsonKey(includeToJson: false, defaultValue: true)
  final bool isOngoing;

  @JsonKey(includeToJson: false, defaultValue: 0)
  final int starCount;

  @JsonKey(includeToJson: false, defaultValue: '')
  final String starredByNames;

  /// Label kategori: pakai label dari server, atau dari pilihan lokal.
  String get categoryLabel => categoryDisplay.isNotEmpty
      ? categoryDisplay
      : experienceCategories[category] ?? category;

  Map<String, dynamic> toJson() => _$ExperienceToJson(this);

  static String? _dateToJson(DateTime? date) => date == null
      ? null
      : DateTime.utc(date.year, date.month, date.day).toIso8601String();
}
