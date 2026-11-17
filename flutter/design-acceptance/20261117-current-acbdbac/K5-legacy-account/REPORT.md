# K5 · legacy account · current mobile actual

- Источник actual: web release `acbdbac38b7362503a5dea68bb9e12aa5beca293`, локальный `http://127.0.0.1:8093/`, Kimi Code built-in browser.
- Условия: RU, профиль `m`, system/light, DPR 2; browser сообщил viewport 332×717 CSS при requested device 390×844.
- Путь: A1 → профиль m → Компаньон → Практика → Ещё → Аккаунт.
- Проверено визуально: поля ника/PIN и обе кнопки доступны, текст читается, обрезки/overflow нет.
- Не отправлялись регистрация, PIN или иные данные в сеть. Это визуальный сценарий, не provider acceptance.

## Расхождения

| Расхождение | Влияние | Повторная проверка |
|---|---|---|
| Reference K5 — desktop registration card; actual — мобильная страница с local и shared-account карточками | Не same-state desktop comparison; статус остаётся черновиком | Нужны отдельные desktop actual и mobile reference/решение |
| Reference показывает только форму регистрации; actual добавляет локальное состояние и единый аккаунт | Иерархия отличается, но функции не скрыты | Проверить desktop viewport и K6 после входа |
| В actual доступны «Войти» и «Создать аккаунт» | Функциональный путь проверен только fake-RPC в `legacy_account_page_test.dart` | Живой provider отдельно, без тестовых аккаунтов |

Статус: **черновик — не принято Денисом**. Overlay показывает отличия, но не является приёмкой. Оригиналы `reference.png` и `actual.png` сохранены без ретуши; масштаб reference только равномерный.
