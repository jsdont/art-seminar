# Как найти ошибку в данных картины

Для проверки я вызвал модель напрямую в отдельном Dart-скрипте без обработчика. В поле ширины намеренно подставлена строка.

```dart
Artwork.fromJson({
  'id': 16568,
  'title': 'Water Lilies',
  'thumbnail': {'width': '960'},
});
```

Начало стека при запуске 3 декабря 2026 года. Пути указаны от корня проекта.

```text
FormatException: width: expected num?, received String
#0 field                 lib/core/api/json_field.dart:5:3
#1 Thumbnail.fromJson    lib/features/artworks/thumbnail.dart:11:12
#2 Artwork.fromJson      lib/features/artworks/artwork.dart:31:51
```

Первый кадр проекта — строка 5, столбец 3. Проверка типа остановила чтение поля. Следующие два кадра показывают путь к нему, `artwork.thumbnail.width`. Число `960` и `null` допустимы. Строка `"960"` нарушает схему.

В приложении `HttpArtworkRepository` преобразует ошибку формата в `BadResponseException` с именем ресурса и поля. Пользователь видит сообщение об ошибке чтения и кнопку повтора. Подробности попадают в журнал только в debug.
