// Keep the offending field when a cast fails; repositories add the resource.
T field<T>(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is T) return value;
  throw FormatException('$key: expected $T, received ${value.runtimeType}');
}
