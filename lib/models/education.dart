import 'package:json_annotation/json_annotation.dart';

part 'education.g.dart';

/// Jenjang pendidikan yang tersedia, mengikuti `EDUCATION_CHOICES` pada
/// model `Education` di proyek Django.
///
/// [value] disamakan persis dengan nilai yang disimpan Django (termasuk
/// ejaan `juniour`) dan dipakai saat serialisasi JSON. [label] adalah teks
/// yang ditampilkan ke pengguna.
@JsonEnum(valueField: 'value')
enum EducationLevel {
  juniorHighSchool('juniour high school', 'Junior High School'),
  seniorHighSchool('senior high school', 'Senior High School'),
  university('university', 'University');

  const EducationLevel(this.value, this.label);

  /// Nilai yang disimpan di basis data Django.
  final String value;

  /// Nama jenjang yang ditampilkan di antarmuka.
  final String label;
}

/// Riwayat pendidikan yang disinkronkan dengan REST API Django
/// (`/api/v1/education/`).
///
/// Field-nya mengikuti `EducationSerializer` dari Assignment 6. Field yang
/// ditetapkan server (`id`, `started_at`, `star_count`, `starred_by_names`)
/// hanya dibaca dan tidak ikut dikirim saat membuat entri baru.
@JsonSerializable(fieldRename: FieldRename.snake)
class Education {
  const Education({
    required this.title,
    required this.description,
    required this.category,
    this.startedAt,
    this.thumbnail,
    this.endedAt,
    this.id,
    this.starCount = 0,
    this.starredByNames = '',
  });

  /// Membuat [Education] dari objek JSON hasil response API.
  factory Education.fromJson(Map<String, dynamic> json) =>
      _$EducationFromJson(json);

  /// UUID yang dibuat oleh Django; tidak dikirim saat membuat entri baru.
  @JsonKey(includeToJson: false)
  final String? id;

  /// Nama institusi pendidikan (`title`, maksimal 255 karakter).
  final String title;

  /// Deskripsi pendidikan (`description`).
  final String description;

  /// Jenjang pendidikan (`category`).
  final EducationLevel category;

  /// URL logo institusi (`thumbnail`); `null` jika tidak diisi.
  final String? thumbnail;

  /// Tanggal mulai (`started_at`). Diisi otomatis oleh Django saat entri
  /// dibuat (`auto_now_add`, read-only), sehingga tidak ikut dikirim dan
  /// bernilai `null` pada objek yang belum tersimpan.
  @JsonKey(includeToJson: false)
  final DateTime? startedAt;

  /// Tanggal selesai (`ended_at`); `null` berarti masih berlangsung.
  final DateTime? endedAt;

  /// Jumlah pengguna yang memberi bintang (`star_count`, hanya dibaca).
  @JsonKey(includeToJson: false, defaultValue: 0)
  final int starCount;

  /// Nama pengguna yang memberi bintang (`starred_by_names`, hanya dibaca).
  @JsonKey(includeToJson: false, defaultValue: '')
  final String starredByNames;

  /// Sama seperti properti `is_ongoing` pada model Django.
  bool get isOngoing => endedAt == null;

  /// Mengubah [Education] menjadi JSON untuk body request POST.
  Map<String, dynamic> toJson() => _$EducationToJson(this);
}
