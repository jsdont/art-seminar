import '../../core/api/json_field.dart';
import 'thumbnail.dart';

class Artwork {
  const Artwork({
    required this.id,
    required this.title,
    this.artistDisplay,
    this.dateDisplay,
    this.imageId,
    this.thumbnail,
    this.isPublicDomain = false,
  });

  final int id;
  final String title;
  final String? artistDisplay;
  final String? dateDisplay;
  final String? imageId;
  final Thumbnail? thumbnail;
  final bool isPublicDomain;

  factory Artwork.fromJson(Map<String, dynamic> json) {
    final image = field<Map<String, dynamic>?>(json, 'thumbnail');
    return Artwork(
      id: field<num>(json, 'id').toInt(),
      title: field<String>(json, 'title'),
      artistDisplay: field<String?>(json, 'artist_display'),
      dateDisplay: field<String?>(json, 'date_display'),
      imageId: field<String?>(json, 'image_id'),
      thumbnail: image == null ? null : Thumbnail.fromJson(image),
      isPublicDomain: field<bool?>(json, 'is_public_domain') ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'artist_display': artistDisplay,
    'date_display': dateDisplay,
    'image_id': imageId,
    'thumbnail': thumbnail?.toJson(),
    'is_public_domain': isPublicDomain,
  };

  Artwork copyWith({
    int? id,
    String? title,
    String? artistDisplay,
    String? dateDisplay,
    String? imageId,
    Thumbnail? thumbnail,
    bool? isPublicDomain,
  }) => Artwork(
    id: id ?? this.id,
    title: title ?? this.title,
    artistDisplay: artistDisplay ?? this.artistDisplay,
    dateDisplay: dateDisplay ?? this.dateDisplay,
    imageId: imageId ?? this.imageId,
    thumbnail: thumbnail ?? this.thumbnail,
    isPublicDomain: isPublicDomain ?? this.isPublicDomain,
  );

  String get author =>
      artistDisplay?.split('\n').first.split(' (').first ?? 'Автор неизвестен';

  Uri get museumLink => Uri.https('www.artic.edu', '/artworks/$id');
}
