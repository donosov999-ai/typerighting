# TypeFree · Правила разметки UI по реф-дизайну

Цель: подгонка Flutter-экранов под reference-эскизы из `/Users/denisonosov/Downloads/Helper codex/typefree-flutter-design-20261024/*.png` без «похоже» вместо «совпадает».

## 1. Стабильный каркас

Шапка и нижний тулбар **не перерисовываются под каждый экран отдельно**. Они универсальны по всему приложению.

| Элемент | Размер / правило | Комментарий |
|---|---|---|
| AppBar | `toolbarHeight = 56` | Обычные экраны |
| AppBar «Сегодня» | `52 * textScaler.scale(14) / 14` | Скоростной домашний экран |
| Нижний NavigationBar | `height = 56` | 4 destinations: Сегодня, Практика, Прогресс, Ещё |
| Body padding | `EdgeInsets.fromLTRB(12, 12, 12, 12)` | `section == today` — top = 0 |
| Max content width (shell) | `1320` | Общий каркас |
| Max content width (Account/Data) | `720` | F5/F6/K5/K6 |
| Max content width (Competition) | `1000` | E1–E6/K1–K3 |
| Card / panel radius | `14` | `_Box`, ResultCard, панели |
| Spacing | `8`, `10`, `12` | Основные интервалы |

## 2. Разметка по пикселям

Перед правкой экрана составить таблицу:

| Элемент | Reference x/y/w/h | Actual x/y/w/h | Δ | Правило stretch |
|---|---|---|---|---|
| Шапка | … | … | … | фиксированная высота |
| Заголовок | … | … | … | `TextStyle(fontWeight: w800)` |
| Основной контент | … | … | … | `ConstrainedBox` + `SingleChildScrollView` |
| Кнопки | … | … | … | `Wrap(spacing: 8, runSpacing: 8)` |
| Нижний тулбар | … | … | … | фиксированная высота |

Reference-координаты берутся из `spec.json` `crop` каждого пакета. Actual-координаты — из `actual.png` того же пакета.

## 3. Правила stretch

- **Узкий экран (< 720)**: контент занимает всю ширину минус padding; `ConstrainedBox(maxWidth: 720)` ограничивает широкие экраны.
- **Средний экран (720–1100)**: контент центрируется, `maxWidth` сохраняется.
- **Широкий экран (>= 1100)**: включается `wide = true` в trainer/competition; side rail вместо bottom bar.
- **Вертикальный overflow**: `SingleChildScrollView` с `ValueKey('section-scroll-${section.name}')` — один scroll per section.
- **Landscape / клавиатура**: `B3` — компактная строка статистики вместо полного блока.

## 4. Типографика

| Роль | Размер / вес |
|---|---|
| Wordmark TypeFree | `26`, `w800` |
| Заголовок экрана | `22`, `w800` |
| Заголовок карточки | `15`, `w700` |
| Основной текст | `14`–`15` |
| Подпись / muted | `12`, `onSurfaceVariant` |
| Статистика big | `28`, `w800` |
| Статистика small | `22`, `w800` |

## 5. Цвета и темы

- Базовый шаблон: `midnight-orange` (dark) для референсов.
- Профили: `m`, `f`, `kids` — акцент через `template.profileAccents`.
- Светлая тема: `I6` — отдельный reference, не смешивать с dark.

## 6. Что не делать

- Не менять шапку/тулбар под отдельный экран.
- Не подгонять reference под actual; reference только масштабируется равномерно.
- Не считать «красиво» приёмкой: нужен `REPORT.md` + `comparison-panel.png` + таблица расхождений.

## 7. Пакеты приёмки

Каждый экран: `design-acceptance/<build>/<screen-id>/`
- `spec.json` — crop, viewport, state, rows.
- `actual.png` — capture с устройства/симулятора.
- `reference-crop.png` — вырезка reference.
- `comparison-panel.png` — side-by-side + overlay 50/50.
- `REPORT.md` — таблица расхождений.

Матрица: `flutter/docs/PARITY_MATRIX.md` и `flutter/design-acceptance/INDEX_20261028.md`.
