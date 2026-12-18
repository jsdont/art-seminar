enum SlotFormat {
  intro('intro', 'Вводная'),
  discussion('discussion', 'Обсуждение'),
  comparison('comparison', 'Сравнение'),
  qa('qa', 'Вопросы');

  const SlotFormat(this.key, this.label);

  final String key;
  final String label;

  static SlotFormat parse(String value) {
    for (final format in values) {
      if (format.key == value) return format;
    }
    throw FormatException('format: unknown value $value');
  }
}
