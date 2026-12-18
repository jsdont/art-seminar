import 'dart:developer';

import 'package:flutter/foundation.dart';

import 'api_exception.dart';

String errorMessage(ApiException error) {
  switch (error) {
    case SessionReadException():
      return 'Не удалось прочитать данные входа. Повторите попытку.';
    case MissingHostException():
      return 'Адрес сервера программы ещё не настроен.';
    case UnauthorizedException():
      return 'Сессия истекла. Войдите снова.';
    case NotFoundException():
      return 'Запись больше недоступна. Вернитесь к списку.';
    case NoConnectionException():
      return 'Нет связи с сервером. Проверьте подключение.';
    case ServerException(:final status):
      return status >= 500
          ? 'Ошибка сервера ($status). Попробуйте ещё раз.'
          : 'Сервер отклонил запрос ($status).';
    case BadResponseException(:final detail):
      if (kDebugMode && detail != null) log(detail, name: 'api');
      return 'Не удалось прочитать ответ сервера.';
  }
}
