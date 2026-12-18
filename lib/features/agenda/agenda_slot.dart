import '../../core/api/json_field.dart';
import 'slot_format.dart';

class AgendaSlot {
  const AgendaSlot({
    required this.id,
    required this.artworkId,
    required this.seminarDate,
    required this.position,
    required this.speaker,
    required this.minutes,
    required this.format,
    this.question,
  });

  final String id;
  final int artworkId;
  final String seminarDate;
  final int position;
  final String speaker;
  final int minutes;
  final SlotFormat format;
  final String? question;

  static final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  static String formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static DateTime? parseDate(String value) {
    if (!_datePattern.hasMatch(value)) return null;
    final date = DateTime.tryParse(value);
    // Dart normalizes dates such as February 31 into the following month.
    if (date == null || date.year < 1 || formatDate(date) != value) return null;
    return date;
  }

  factory AgendaSlot.fromJson(Map<String, dynamic> json) {
    final id = field<String>(json, 'id');
    final artworkId = field<num>(json, 'artworkId').toInt();
    final seminarDate = field<String>(json, 'seminarDate');
    final position = field<num>(json, 'position').toInt();
    final speaker = field<String>(json, 'speaker').trim();
    final minutes = field<num>(json, 'minutes').toInt();
    final formatRaw = field<String>(json, 'format');
    final question = field<String?>(json, 'question')?.trim();

    if (parseDate(seminarDate) == null) {
      throw const FormatException('seminarDate: expected a valid YYYY-MM-DD');
    }
    if (position < 1) {
      throw const FormatException('position: expected >= 1');
    }
    if (speaker.isEmpty) {
      throw const FormatException('speaker: expected non-empty string');
    }
    if (minutes <= 0) {
      throw const FormatException('minutes: expected > 0');
    }
    return AgendaSlot(
      id: id,
      artworkId: artworkId,
      seminarDate: seminarDate,
      position: position,
      speaker: speaker,
      minutes: minutes,
      format: SlotFormat.parse(formatRaw),
      question: (question == null || question.isEmpty) ? null : question,
    );
  }

  Map<String, dynamic> toJson({bool includeId = true}) => {
    if (includeId) 'id': id,
    'artworkId': artworkId,
    'seminarDate': seminarDate,
    'position': position,
    'speaker': speaker,
    'minutes': minutes,
    'format': format.key,
    'question': question,
  };

  AgendaSlot copyWith({
    String? id,
    int? artworkId,
    String? seminarDate,
    int? position,
    String? speaker,
    int? minutes,
    SlotFormat? format,
    String? question,
    bool clearQuestion = false,
  }) => AgendaSlot(
    id: id ?? this.id,
    artworkId: artworkId ?? this.artworkId,
    seminarDate: seminarDate ?? this.seminarDate,
    position: position ?? this.position,
    speaker: speaker ?? this.speaker,
    minutes: minutes ?? this.minutes,
    format: format ?? this.format,
    question: clearQuestion ? null : (question ?? this.question),
  );
}
