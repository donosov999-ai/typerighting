# K5-legacy-account — сравнение эскиза и сборки

Статус: **ready_for_review**. Личной приёмки Дениса нет.

Сборка `52e2124`, iOS simulator iPhone 17e, viewport 390×844 CSS, DPR 3, ru/m/midnight-orange/dark.
Actual получен через `integration_test/k5_capture_test.dart`, без ретуши. Состояние: регистрация старого аккаунта, поля пустые.

## Проверка

| элемент | ожидается | фактически | результат |
|---|---|---|---|
| Режимы | «Создать аккаунт» / «Войти в существующий» | SegmentedButton с двумя режимами; реальные `tr_register`/`tr_login` | PASS |
| Ник | Поле с иконкой и подсказкой 2–16 | OutlineInputBorder, person icon, helperText, maxLength 16 | PASS |
| PIN | Поле с замком и подсказкой 4–8 цифр | Реализовано, obscureText, number keyboard | PASS |
| Основное действие | Кнопка «Создать аккаунт» на всю ширину | Реализовано; при переключении становится «Войти» | PASS |
| Дополнительные карточки | Не показаны в crop | «Без аккаунта» и «Единый аккаунт» сохранены из текущего приложения | PASS, функции не удалены |
| Тема | Dark | Новый actual снят в dark, прежний light capture заменён | PASS |

Панель: `comparison-panel.png`; наложение — только диагностика.
