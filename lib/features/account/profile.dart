import '../../core/api/json_field.dart';

class Profile {
  const Profile({
    this.darkMode = false,
    this.defaultFilter = 'all',
    this.photoPath,
  });

  final bool darkMode;
  final String defaultFilter;
  final String? photoPath;

  factory Profile.fromJson(Map<String, dynamic> json) {
    final filter = field<String?>(json, 'defaultFilter') ?? 'all';
    if (filter != 'all' && filter != 'publicDomain') {
      throw const FormatException('defaultFilter: unknown filter');
    }
    return Profile(
      darkMode: field<bool?>(json, 'darkMode') ?? false,
      defaultFilter: filter,
      photoPath: field<String?>(json, 'photoPath'),
    );
  }

  Map<String, dynamic> toJson() => {
    'darkMode': darkMode,
    'defaultFilter': defaultFilter,
    'photoPath': photoPath,
  };

  Profile copyWith({bool? darkMode, String? defaultFilter, String? photoPath}) {
    return Profile(
      darkMode: darkMode ?? this.darkMode,
      defaultFilter: defaultFilter ?? this.defaultFilter,
      photoPath: photoPath ?? this.photoPath,
    );
  }
}
