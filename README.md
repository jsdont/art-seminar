# Art Seminar

Ведущий арт-клуба ищет произведения в коллекции Чикагского института искусств, формирует программу встречи на выбранную дату и контролирует 45-минутный лимит обсуждений.

**Версия 1.0.0+1 · 3 функции, 7 экранов.** Можно запустить автономное демо или подключить музей и локальный сервер программы. Публичный HTTPS-сервер ещё не развёрнут. В `env/prod.json` адрес программы оставлен пустым, поэтому приложение сообщит об отсутствии адреса до отправки данных.

## Запуск и сборка

На Windows проверено с Flutter 3.47.2, Dart 3.13.2 и Android SDK Platform 37. Для демо с тестовыми данными запустите приложение из корня репозитория. Сессия и профиль сохранятся после перезапуска, а программа демо вернётся к исходной подборке.

```sh
flutter pub get
flutter run --no-pub --dart-define=USE_FAKES=true
```

Для сетевого режима запустите в отдельном терминале `cd backend`, затем `npm ci` и `npm start`. Оставьте этот терминал открытым. На Android-эмуляторе запустите из корня проекта следующую команду.

```sh
flutter run --no-pub --dart-define-from-file=env/local.json
```

## Сборка для выпуска

Сначала разверните HTTPS-ресурс с теми же методами, что у локального `/slots`, и укажите имя своего сервера без схемы в `AGENDA_HOST` в `env/prod.json`. Проверьте его с телефона. Подготовьте локальный `android/key.properties` с полями `storeFile`, `storePassword`, `keyAlias`, `keyPassword`. Файл ключа задаётся относительно `android/app` или абсолютным путём. Храните ключ и пароли вне Git. Без них выпуск останавливается. Для подписанной сборки arm64 выполните команду ниже в Bash.

```sh
flutter build apk --release --target-platform android-arm64 \
  --obfuscate --split-debug-info=releases/1.0.0+1/symbols \
  --dart-define-from-file=env/prod.json
```

Поля входа уже заполнены (`guide@example.org` / `gallery`). Во вкладке **Каталог** работает поиск по коллекции (debounce 350 мс) и фильтр Public Domain; из карточки работы кнопка **Добавить в программу** открывает форму пункта. Во вкладке **Программа** отображаются связанные с картинами пункты, порядок, остаток/перерасход 45 минут и перенос позиций. Во вкладке **Профиль** доступны тема, фильтр по умолчанию, фото камеры и экран **О приложении**.

## Экраны на Android

| Вход | Поиск в музее | Карточка | Профиль |
|---|---|---|---|
| ![Вход](docs/login.png) | ![Поиск](docs/search.png) | ![Карточка](docs/detail-live.png) | ![Профиль](docs/profile.png) |

[После потери связи](docs/cache.png) · [Тёмная тема после перезапуска](docs/restart.png) · [О приложении в debug](docs/about.png)

## Архитектура в пяти строках

1. `main.dart` инициализирует `DeviceSession`, `DeviceProfile`, `DeviceCatalogue` и переключает live/fake репозитории по `Env`.
2. `AppShell` строит 3 вкладки (`Каталог`, `Программа`, `Профиль`); выход и ответ `401` перестраивают дерево маршрутов на `LoginScreen`.
3. `ArtworksModel`, `AgendaModel` и `AccountModel` управляют состоянием, 45-минутным расчётом и join картин через `getByIds`.
4. Репозитории разбирают JSON, отделяют модели от Flutter UI (`tool/check_layers.sh`) и маппят сбои в sealed `ApiException`.
5. `ApiClient` проверяет статусы, таймаут 10 с и не передаёт Bearer-токен в API музея.

## Проверки

```sh
flutter test --no-pub
flutter analyze --no-pub
dart format --output=none --set-exit-if-changed lib test
sh tool/check_layers.sh
```

```text
flutter analyze --no-pub     No issues found!
dart format                  Formatted 74 files (0 changed)
sh tool/check_layers.sh      exit 0, без вывода
flutter test --no-pub        72 tests passed offline
```

## Чек-лист перед выпуском (9 / 14)

- [x] `applicationId` задан в reverse-domain — [`android/app/build.gradle.kts`](android/app/build.gradle.kts) (`kz.jsdont.art_seminar`)
- [x] Версия поднята в [`pubspec.yaml`](pubspec.yaml) (`0.1.0+1` -> `1.0.0+1`) и зафиксирована в [`CHANGELOG.md`](CHANGELOG.md)
- [x] Настроены имя приложения (`Art Seminar`) и адаптивная иконка ([`assets/icon/icon.png`](assets/icon/icon.png))
- [x] Настроен splash-экран, включая Android 12+ ([`pubspec.yaml`](pubspec.yaml), [`assets/icon/splash12.png`](assets/icon/splash12.png))
- [x] Прошли все 72 офлайн-теста, анализ, форматирование и проверка слоёв
- [x] Нет `print()`; логирование только под `kDebugMode` (`dart:developer` `log`)
- [x] Секреты исключены из репозитория; `key.properties` и `*.jks` в [`.gitignore`](.gitignore); сертификат в [`docs/keytool_cert.txt`](docs/keytool_cert.txt)
- [x] Минимальные разрешения Android/iOS и строка `NSCameraUsageDescription`
- [x] HTTPS в release и таймаут 10 с; cleartext HTTP ограничен debug-конфигом [`network_security_config.xml`](android/app/src/debug/res/xml/network_security_config.xml)
- [ ] Пересобрать итоговый APK с рабочим хостом, ключом выпуска, `--obfuscate --split-debug-info` и проверить через `apksigner`. В `docs/keytool_cert.txt` сохранён результат для предыдущей сборки Рассула.
- [ ] Развернуть публичный HTTPS CRUD-хост для `/slots` в [`env/prod.json`](env/prod.json) и опубликовать релизы `v1.0.0` / `v1.1.0`
- [ ] Установить release APK на реальный телефон через мобильную сеть
- [ ] Проверить первый запуск, офлайн-кэш, ротацию/600 px и сохранить `docs/screenshot_about_release.png`
- [ ] Записать двухминутное видео основного сценария и приложить в `docs/` или README

## Команда и документация

| Участник | Ответственность | Ревьюер |
|---|---|---|
| [Даниял](https://github.com/jsdont) | Каталог, аккаунт, `ApiClient`, навигация, общие виджеты и их тесты | Rassul |
| [Rassul](https://github.com/ProDeveloperKZ) | Программа (`agenda`), CRUD-сервер, общее хранилище, конфигурация и выпуск | Даниял |

[Распределение работы](TEAM.md) · [Тема](PROPOSAL.md) · [Решения (15)](docs/decisions.md) · [История версий](CHANGELOG.md) · [Зависимости](docs/packages.md) · [Подключение программы](docs/integration.md) · [Изображения](docs/art.md) · [Разбор стека](docs/trace.md)
