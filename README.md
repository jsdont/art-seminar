# Art Seminar

Ведущий арт-клуба ищет произведения в коллекции Чикагского института искусств, формирует программу встречи на выбранную дату и контролирует 45-минутный лимит обсуждений.

**Версия 1.0.0+1 · 3 функции, 7 экранов.** Поддерживаются демо-режим без сети (`USE_FAKES=true`), локальный сервер программы (`env/local.json`) и production HTTPS-окружение (`env/prod.json`).

## Запуск и сборка

Проверено с Flutter 3.47.7, Dart 3.13.5 и Android SDK Platform 37.

```sh
flutter pub get
flutter run --no-pub --dart-define=USE_FAKES=true
flutter run --no-pub --dart-define-from-file=env/local.json
flutter run --no-pub --dart-define-from-file=env/prod.json
```

Сборка подписанного и обфусцированного `arm64` APK (версия `v1.0.0`):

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
dart format --output=none --set-exit-if-changed .
sh tool/check_layers.sh
```

```text
flutter analyze --no-pub     No issues found!
dart format                  Formatted 68 files (0 changed)
sh tool/check_layers.sh      exit 0, без вывода
flutter test --no-pub        57 tests passed offline (< 4 s)
```

## Чек-лист перед выпуском (10 / 14)

- [x] `applicationId` задан в reverse-domain — [`android/app/build.gradle.kts`](android/app/build.gradle.kts) (`kz.jsdont.art_seminar`)
- [x] Версия поднята в [`pubspec.yaml`](pubspec.yaml) (`0.1.0+1` -> `1.0.0+1`) и зафиксирована в [`CHANGELOG.md`](CHANGELOG.md)
- [x] Настроены имя приложения (`Art Seminar`) и адаптивная иконка ([`assets/icon/icon.png`](assets/icon/icon.png))
- [x] Настроен splash-экран, включая Android 12+ ([`pubspec.yaml`](pubspec.yaml), [`assets/icon/splash12.png`](assets/icon/splash12.png))
- [x] `flutter analyze`: 0; `dart format`: чисто; `sh tool/check_layers.sh`: чисто; `flutter test`: 57/57 зелёных офлайн
- [x] Нет `print()`; логирование только под `kDebugMode` (`dart:developer` `log`)
- [x] Секреты исключены из репозитория; `key.properties` и `*.jks` в [`.gitignore`](.gitignore); сертификат в [`docs/keytool_cert.txt`](docs/keytool_cert.txt)
- [x] Минимальные разрешения Android/iOS и строка `NSCameraUsageDescription`
- [x] HTTPS в release и таймаут 10 с; cleartext HTTP ограничен debug-конфигом [`network_security_config.xml`](android/app/src/debug/res/xml/network_security_config.xml)
- [x] Release APK собран с `--obfuscate --split-debug-info` и `--dart-define-from-file=env/prod.json`, проверен `apksigner` (`app-release.apk`)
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
