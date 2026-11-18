# L5-invite-declined-expired — сравнение эскиза и сборки

Статус: **ready_for_review**. Личной приёмки Дениса нет.

Сборка `79fff68`, iOS simulator iPhone 17e, 390×844 CSS, DPR 3, ru/m/dark. Оба состояния проверены integration test.

| элемент | фактически | результат |
|---|---|---|
| Отказ | «Вы отказались от приглашения» после `coach-decline` | PASS |
| Истёкший код | `invite_expired`, повторная проверка и другой код | PASS |
| Самостоятельная практика | Кнопка возврата к практике | PASS |
| Доказательства | `actual-declined.png` и `actual.png` | PASS |
