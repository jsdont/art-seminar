import '../../core/api/json_field.dart';

class Thumbnail {
  const Thumbnail({this.width, this.height, this.altText});

  final int? width;
  final int? height;
  final String? altText;

  factory Thumbnail.fromJson(Map<String, dynamic> json) => Thumbnail(
    width: field<num?>(json, 'width')?.toInt(),
    height: field<num?>(json, 'height')?.toInt(),
    altText: field<String?>(json, 'alt_text'),
  );

  Map<String, dynamic> toJson() => {
    'width': width,
    'height': height,
    'alt_text': altText,
  };

  Thumbnail copyWith({int? width, int? height, String? altText}) => Thumbnail(
    width: width ?? this.width,
    height: height ?? this.height,
    altText: altText ?? this.altText,
  );
}
