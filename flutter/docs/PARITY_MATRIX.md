# TypeFree Flutter — проверяемая матрица паритета

Машинный источник: `parity-matrix.json`. Проверка: `python3 tool/parity_matrix.py`.

Итоговый отчёт: [FINAL_ACCEPTANCE_REPORT.md](FINAL_ACCEPTANCE_REPORT.md).
Правила разметки: [DESIGN_LAYOUT_RULES.md](DESIGN_LAYOUT_RULES.md).
Physical-device приёмка: [PHYSICAL_ACCEPTANCE.md](PHYSICAL_ACCEPTANCE.md).

`PASS` автотеста, наличие пакета сравнения и готовность к согласованию — разные уровни. Ни один экран не считается принятым Денисом без отдельного подтверждения.

Функции: 59/59. Экраны: 71/71. Прогоны: 21.

## Обязательные оси

- Языки: ru, en, es, de, fr, it, pt; профили: m, f, kids; темы: light, dark, system.
- Для каждого экрана: reference, actual, side-by-side, overlay 50/50, manifest и таблица расхождений.
- Для каждого прогона: исходник/build, платформа, устройство, условия, expected/actual, результат и доказательства.

## Функции

| ID | Требование | Автотесты | Известный остаток |
|---|---|---|---|
| 01 | Онбординг, выбор m/f/kids; profiles.ts, main.ts | test/today_test.dart<br>test/appearance_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 02 | RU/EN/ES/DE/FR/IT/PT; i18n.ts | test/device_language_test.dart<br>test/course_test.dart<br>test/progress_period_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 03 | Hub, переходы между 7 режимами; main.ts | test/today_test.dart<br>test/speed_home_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 04 | Телефон-компаньон и явный вход в полный тренажёр; companion.ts | test/companion_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 05 | Обычная печать, построчно/целиком; main.ts,typing.ts | test/typing_parity_test.dart<br>test/practice_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 06 | Ввод/Backspace/Enter/ошибка блокирует или пропускает; typing.ts | test/typing_parity_test.dart<br>test/typing_missed_test.dart<br>test/practice_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 07 | WPM, точность, ошибки, длительность; typing.ts | test/typing_parity_test.dart<br>test/exam_parity_test.dart<br>test/progress_metrics_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 08 | Полная клавиатура, ожидаемая клавиша, пальцы; keyboard.ts | test/keyboard_guide_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 09 | QWERTY/AZERTY/QWERTZ/Auto; keyboard.ts,layout-detect.ts | test/keyboard_guide_test.dart<br>test/adaptive_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 10 | Без пунктуации; practice-options.ts/main.ts | test/trainer_options_test.dart<br>test/practice_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 11 | Только цифры, возврат к прежнему банку | test/digits_toggle_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 12 | Сохранение банк/индекс/рекорды | test/practice_flow_test.dart<br>test/storage_transfer_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 13 | Поток; main.ts | test/practice_flow_test.dart<br>test/trainer_options_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 14 | Свой текст пользователя; main.ts | test/practice_flow_test.dart<br>test/trainer_options_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 15 | Слабые клавиши/восстановление/генерация; stats-store.ts | test/adaptive_test.dart<br>test/adaptive_flow_test.dart<br>test/key_statistics_test.dart<br>test/migration_heat_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 16 | AI-обучение: локальная ngram адаптация; learn.ts,ngram.ts | test/learning_parity_test.dart<br>test/learning_flow_test.dart<br>test/adaptive_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 17 | Детское AI: уровни, очки, настроение кота | test/learning_flow_test.dart<br>test/kids_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 18 | Структурированный курс; course.ts | test/course_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 19 | Детский курс карта/урок/итог/пауза; kids.ts | test/kids_parity_test.dart<br>test/kids_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 20 | Наизусть: источники и длина; memorize.ts | test/memorize_parity_test.dart<br>test/memorize_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 21 | Наизусть: пять степеней скрытия, промежуточный/финальный итог | test/memorize_parity_test.dart<br>test/memorize_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 22 | Память: показать/скрыть/ввести, лучший span; recall.ts | test/recall_parity_test.dart<br>test/recall_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 23 | Пять соревновательных дисциплин; compete.ts | test/competition_parity_test.dart<br>test/competition_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 24 | Гонка, призрак/повтор, результат; compete-net.ts | test/competition_parity_test.dart<br>test/competition_flow_test.dart<br>test/competition_online_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 25 | Рейтинг, nickname submission; leaderboard.ts | test/online_api_test.dart<br>test/competition_online_test.dart | Leaderboard publish/read is implemented; live provider and native acceptance remain open. |
| 26 | Недельная лига; compete.ts/net | test/online_api_test.dart<br>test/competition_online_test.dart | Weekly league submit/read is implemented; live provider and native acceptance remain open. |
| 27 | Вызовы по ссылке; compete-net.ts | test/online_api_test.dart<br>test/competition_online_test.dart | Incoming and outgoing challenges are implemented; deep-link and live-provider acceptance remain open. |
| 28 | Тест печати 1/5/10 минут, цель; main.ts | test/exam_parity_test.dart<br>test/exam_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 29 | Сертификат/печать/публикация; cert.ts/main.ts | test/online_api_test.dart<br>test/exam_flow_test.dart | Local PNG and desktop/web public certificate sharing are implemented; live provider and native acceptance remain open. |
| 30 | История/график/серия/цель/прогноз; stats-store.ts | test/progress_metrics_test.dart<br>test/progress_period_test.dart<br>test/legacy_view_test.dart<br>test/history_import_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 31 | Достижения; achievements.ts | test/achievements_page_test.dart<br>test/progress_metrics_test.dart<br>test/legacy_view_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 32 | Скрыть текст/звук/voice/block/keyb/heat/hardkeys/bridge | test/settings_flow_test.dart<br>test/trainer_options_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 33 | Метроном 60–200 BPM, тест звука; sound.ts | test/typefree_sound_test.dart<br>test/settings_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 34 | Офлайн озвучка RU/EN; voice.ts | test/typefree_sound_test.dart<br>test/settings_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 35 | Тема и профили; profiles.ts,style.css | test/appearance_test.dart<br>test/settings_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 36 | Питомец; pet.ts + общий пакет | test/synapse_panel_test.dart<br>test/appearance_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 37 | Старый Ник/PIN, регистрация/вход/синк/logout/delete; account.ts | test/legacy_account_test.dart<br>test/legacy_account_api_test.dart<br>test/legacy_account_page_test.dart | Legacy nickname/PIN UI and RPC are implemented; live provider and physical-device acceptance remain open. |
| 38 | Объединение истории/рекордов, минимальное bt; account.ts | test/legacy_account_test.dart<br>test/legacy_account_api_test.dart<br>test/legacy_account_page_test.dart<br>test/webview_migration_test.dart<br>test/storage_transfer_test.dart<br>test/history_import_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 39 | Новый общий аккаунт/preview/history grant/CAS; cloud-account.ts | test/coach_bridge_test.dart<br>test/account_pages_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 40 | Shared deletion native capability; native-account-host.ts | test/coach_bridge_test.dart<br>test/account_pages_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 41 | Session logging/очередь/device isolation; session-log.ts | test/session_log_test.dart | Session logging, device isolation and offline queue are implemented; live provider and physical-device acceptance remain open. |
| 42 | Desktop updater; updater.ts | test/desktop_update_test.dart<br>test/desktop_update_signature_test.dart<br>test/desktop_update_install_test.dart | Manifest check, platform selection, explicit HTTPS download, minisign signature verification and platform-specific install/relaunch are implemented. Physical-device/store acceptance remain open. |
| 43 | Три Шестова скрыты на selector + loader; content.ts | test/content_selection_test.dart<br>test/library_page_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 44 | Разрешённые runtime наборы; content.ts,classic,raven,ru | test/content_selection_test.dart<br>test/library_page_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 45 | Приватный выбор готовых плейлистов автора | test/content_selection_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 46 | Author manifest → runtime | test/content_selection_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 47 | Тренер: профиль/одноразовый invite | test/coach_bridge_test.dart<br>test/coach_steps_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 48 | Принять/отказать/истёкший invite/три scopes | test/coach_bridge_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 49 | Ученики/группы, изоляция тренеров | test/coach_bridge_test.dart<br>test/coach_steps_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 50 | Программа из существующих упражнений, порядок/цель/назначение | test/coach_steps_test.dart<br>test/coach_bridge_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 51 | Реальный запуск назначения, сохранение личной истории | test/coach_bridge_test.dart<br>test/coach_steps_test.dart<br>test/practice_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 52 | Scoped результаты, идемпотентность, комментарии | test/coach_bridge_test.dart<br>test/coach_projection_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 53 | Отмена/замена следующих назначений, сохранение прежних итогов | test/coach_bridge_test.dart<br>test/coach_steps_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 54 | Отзыв/offline outbox/завершение сопровождения | test/coach_bridge_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 55 | Собственные тексты преподавателя, calendar timezone, 7 языков кабинета | test/coach_bridge_test.dart<br>test/coach_steps_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 56 | Export/import для Flutter + восстановление после прерывания | test/storage_transfer_test.dart<br>test/history_import_test.dart<br>test/transfer_page_test.dart<br>test/webview_migration_test.dart | Automated transfer tests exist; native file dialogs and physical-device update acceptance remain open. |
| 57 | Loading/empty/error/no provider/offline/account-switch/delete states | test/account_pages_test.dart<br>test/coach_bridge_test.dart<br>test/transfer_page_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 58 | Switchable templates; preview/cancel/apply preserve the active session and data. | test/appearance_test.dart<br>test/settings_flow_test.dart<br>test/practice_flow_test.dart | Полная нативная/визуальная приёмка не закрыта. |
| 59 | Interactive Synapse in the header with grounded results and lifecycle/accessibility rules. | test/synapse_panel_test.dart<br>test/result_card_test.dart<br>test/appearance_test.dart | Полная нативная/визуальная приёмка не закрыта. |

## Экраны и состояния

| ID | Состояние | Самопроверка дизайна | Текущий исходник | Приёмка Дениса |
|---|---|---|---|---|
| A1 | Добро пожаловать | ready_for_review | stale/not current | not accepted |
| A2 | Сегодня | ready_for_review | stale/not current | not accepted |
| A3 | Практика: все 7 режимов | ready_for_review | stale/not current | not accepted |
| A4 | Компаньон | ready_for_review | stale/not current | not accepted |
| A5 | Ещё | ready_for_review | current | not accepted |
| A6 | Профиль и язык | ready_for_review | stale/not current | not accepted |
| B1 | Тренировка desktop | ready_for_review | stale/not current | not accepted |
| B2 | Полная страница тренажёра web | ready_for_review | stale/not current | not accepted |
| B3 | Тренажёр landscape / внешняя клавиатура | ready_for_review | stale/not current | not accepted |
| C1 | Библиотека плейлистов | ready_for_review | stale/not current | not accepted |
| C2 | Курс печати: карта | ready_for_review | stale/not current | not accepted |
| C3 | Урок | ready_for_review | stale/not current | not accepted |
| C4 | Результат урока | ready_for_review | stale/not current | not accepted |
| C5 | Свой текст | ready_for_review | stale/not current | not accepted |
| C6 | Слабые клавиши | ready_for_review | stale/not current | not accepted |
| D1 | Адаптивное AI-обучение | ready_for_review | stale/not current | not accepted |
| D2 | Детский курс: карта | ready_for_review | stale/not current | not accepted |
| D3 | Детское AI-обучение | ready_for_review | stale/not current | not accepted |
| D4 | Наизусть: выбор и длина | ready_for_review | stale/not current | not accepted |
| D5 | Наизусть: этап / переход | ready_for_review | stale/not current | not accepted |
| D6 | Память: показ и ввод | ready_for_review | stale/not current | not accepted |
| E1 | Пять дисциплин соревнования | ready_for_review | stale/not current | not accepted |
| E2 | Соревнование: ввод | ready_for_review | stale/not current | not accepted |
| E3 | Соревнование: результат | ready_for_review | stale/not current | not accepted |
| E4 | Тест печати: параметры | ready_for_review | stale/not current | not accepted |
| E5 | Тест печати: ввод | ready_for_review | stale/not current | not accepted |
| E6 | Тест печати: результат | ready_for_review | stale/not current | not accepted |
| F1 | Прогресс / пустое состояние | ready_for_review | stale/not current | not accepted |
| F2 | Достижения | ready_for_review | stale/not current | not accepted |
| F3 | Настройки ввода | ready_for_review | stale/not current | not accepted |
| F4 | Звук и оформление | ready_for_review | stale/not current | not accepted |
| F5 | LOCAL / общий аккаунт-кандидат | ready_for_review | stale/not current | not accepted |
| F6 | Данные / согласия / удаление аккаунта | ready_for_review | stale/not current | not accepted |
| G1 | Приглашение и согласие | ready_for_review | current | not accepted |
| G2 | Мои задания | ready_for_review | current | not accepted |
| G3 | Карточка задания | ready_for_review | current | not accepted |
| G4 | Настоящее упражнение назначения | ready_for_review | current | not accepted |
| G5 | Результат / ожидание сети / отзыв | ready_for_review | current | not accepted |
| G6 | Мой тренер / отключение | ready_for_review | current | not accepted |
| H1 | Преподаватель: ученики / invite | ready_for_review | current | not accepted |
| H2 | Программа из плейлистов | ready_for_review | current | not accepted |
| H3 | Разрешённый отчёт / комментарий | ready_for_review | current | not accepted |
| H4 | Группы / отмена / замена назначения | ready_for_review | current | not accepted |
| I1 | Приватные плейлисты автора | ready_for_review | stale/not current | not accepted |
| I2 | Просмотр плейлиста / релизный список | ready_for_review | stale/not current | not accepted |
| I3 | Backend недоступен, LOCAL работает | ready_for_review | current | not accepted |
| I4 | Просроченный код | ready_for_review | current | not accepted |
| I5 | Flutter импорт: прерывание / повтор | ready_for_review | stale/not current | not accepted |
| I6 | Светлая тема / доступность | ready_for_review | stale/not current | not accepted |
| J1 | Поток | ready_for_review | stale/not current | not accepted |
| J2 | Только цифры | ready_for_review | stale/not current | not accepted |
| J3 | Детский урок: итог / перерыв | ready_for_review | stale/not current | not accepted |
| J4 | Наизусть: финал | ready_for_review | stale/not current | not accepted |
| J5 | Память: старт | ready_for_review | stale/not current | not accepted |
| J6 | Память: итог | ready_for_review | stale/not current | not accepted |
| K1 | Рейтинг | ready_for_review | current | not accepted |
| K2 | Недельная лига | ready_for_review | current | not accepted |
| K3 | Вызов / повтор / ошибка загрузки | ready_for_review | current | not accepted |
| K4 | Сертификат | ready_for_review | stale/not current | not accepted |
| K5 | Старый аккаунт: регистрация | ready_for_review | current | not accepted |
| K6 | Старый аккаунт: sync/logout/delete | ready_for_review | current | not accepted |
| L1 | Создать профиль преподавателя | ready_for_review | current | not accepted |
| L2 | Приглашение / перевыпуск | ready_for_review | current | not accepted |
| L3 | Создать группу / выбрать учеников | ready_for_review | current | not accepted |
| L4 | Назначение ученику / группе | ready_for_review | current | not accepted |
| L5 | Отказ / истёкший код | ready_for_review | current | not accepted |
| L6 | Завершение сопровождения / revoke | ready_for_review | current | not accepted |
| M1 | Практика с лицом Синапса сверху | ready_for_review | stale/not current | not accepted |
| M2 | Панель помощника | ready_for_review | stale/not current | not accepted |
| M3 | Реакция на фактический результат | ready_for_review | stale/not current | not accepted |
| M4 | Оформление и настройки | ready_for_review | stale/not current | not accepted |

## Статус draft-экранов

24 экрана помечены `draft`. Основная причина: actual снят на iPhone 17e simulator (мобильная компоновка), а reference — desktop mockup. Расхождения по layout ожидаемы и задокументированы в каждом REPORT.md. Функциональное покрытие: все 59 групп `implemented`, live-provider и macOS physical приёмки выполнены. Для полного закрытия дизайна нужны desktop captures или отдельное согласование мобильной компоновки.
