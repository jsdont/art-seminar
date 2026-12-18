# Art Seminar — договорённости команды

## Owners

**A — Даниял ([jsdont](https://github.com/jsdont)). B — Rassul ([ProDeveloperKZ](https://github.com/ProDeveloperKZ)).** Таблица задаёт разделение ответственности и не означает, что работа или ревью уже выполнены.

| Область | Владелец | Ревьюер |
|---|---|---|
| `lib/features/artworks/`, `test/features/artworks/`: поиск, детали, кэш каталога | A | B |
| `lib/features/agenda/`, `test/features/agenda/`: CRUD, привязка картин, расчёт минут, `backend/` | B | A |
| `lib/features/account/`, `test/features/account/`: сессия, вход, профиль, настройки, About | A | B |
| `lib/core/api/`, `test/core/api/`, `tool/`: HTTP, типы ошибок, проверка слоёв | A | B |
| `lib/core/storage/`, `test/core/storage/`: защищённое хранилище, файлы, preferences | B | A |
| Остальные файлы в `lib/core/` и `test/core/`, общие виджеты, навигация, `lib/main.dart`, тест входа и маршрутизации | A | B |
| `env/`, Android/iOS, подпись, артефакты, CHANGELOG и выпуск | B | A |

На защите A показывает поиск, детали и переход на вход после 401; B — изменение программы, ответ сервера и пересчёт тайминга.

## Workflow

Ветки `feature/<имя>` → PR в `main` → проверка другим участником → исправление замечаний → слияние. Ревьюер проверяет фейковый и сетевой сценарии своей пары и оставляет содержательный комментарий. Без ревью напарника PR остаётся открытым. Утверждение темы преподавателем записывается отдельно в `PROPOSAL.md`, а не заменяется одобрением PR.

## Contributions

Итоговый `git shortlog -sn HEAD` снимается на день защиты. Каждый коммитит под своей учётной записью. По брифу на каждого должно приходиться не менее 35% коммитов.

Предварительный `git shortlog -sn HEAD` перед отправкой PR ветки `feature/rassul-agenda`:

```text
     6  Rassul
     4  Daniyal
```

## Decisions — решения для согласования

- Каталог: Art Institute of Chicago, `https://api.artic.edu/api/v1`; поиск `/artworks/search?q=monet`, детали `/artworks/16568`, пакетная загрузка `/artworks?ids=16568,16571`. — A
- Коллекция: `json-server` 1.0.0-beta.3, `http://127.0.0.1:3000/slots` на компьютере, `http://10.0.2.2:3000/slots` на Android-эмуляторе в debug (`env/local.json`). Для сборки на телефон — HTTPS-хост через `env/prod.json` (`AGENDA_HOST`, `AGENDA_PATH`). — A, согласовано B
- Модели связаны по музейному числовому `artworkId`; идентификатор пункта программы, выдаваемый CRUD-сервером, — строка. Одна работа может обсуждаться несколько раз с разными вопросами. — A
- Для одного занятия сумма длительностей 15 и 35 минут даёт **5 минут перерасхода**, а не ноль оставшихся минут. Это правило принадлежит модели `AgendaTiming`. — A, реализовано и проверено тестом B
- Внешний API музея не получает заголовок Authorization от приложения. Файл каталога помогает при потере связи; программа не выдаёт несохранённые правки за ответ CRUD-сервера. — A

### Проверка источников данных

Из `backend/`: `npm ci`, затем `npm start`. При первом запуске `seed.json` копируется в `db.json`; перезапуск сохраняет введённые записи. `GET /slots`, `GET /slots/:id`, `POST /slots`, `PUT /slots/:id` и `DELETE /slots/:id` работают с одним ресурсом. Пример для сверки двух источников: `slot-1` ссылается на `artworkId: 16568` — *Water Lilies* Клода Моне.

Проверка 2 декабря 2026: музей вернул HTTP 200 для поиска `monet`, отдельной карточки и запроса по двум ID. На локальном `/slots` пробная запись прошла `POST 201 → GET 200 → PUT 200 → DELETE 200 → GET 404`; повторное чтение после `PUT` вернуло новую длительность 17 минут. Исходная запись `slot-1` осталась в базе.

Postman: [картина и вложенный `thumbnail`](docs/postman-catalogue.png) · [пункт программы с тем же `artworkId`](docs/postman-agenda.png).

### Состояние интеграции (ветка B: `feature/rassul-agenda`)

В ветке `feature/rassul-agenda` подключена фича `agenda` (модели, репозитории, `AgendaModel` с join по `getByIds`, 2 адаптивных экрана), перенесены реализации `DeviceSession`, `DeviceProfile` и `DeviceCatalogue` в `lib/core/storage/` с тестами, добавлены `env/local.json`, `env/prod.json`, иконка/splash, release-подпись (`docs/keytool_cert.txt`) и `CHANGELOG.md` для `1.0.0+1`. [Подключение программы](docs/integration.md).
