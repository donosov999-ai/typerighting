# K6-legacy-signed-in — сравнение эскиза и сборки

Статус: **ready_for_review**. Личной приёмки Дениса нет.

Сборка `353aa95`, iOS simulator iPhone 17e, viewport 390×844 CSS, DPR 3, ru/m/midnight-orange/dark.
Состояние: Ещё → Аккаунт; signed-in, nick «ПечатныйПуть».

| элемент | ожидается | фактически | результат |
|---|---|---|---|
| Ник | Поле с текущим ником и иконкой | InputDecorator + person icon + «ПечатныйПуть» | PASS |
| Синхронизация | Кнопка на всю ширину с иконкой | FilledButton.icon, реальный autoSync | PASS |
| Выход | Кнопка на всю ширину | OutlinedButton.icon, logout | PASS |
| Удаление | Красная кнопка с иконкой | Error foreground/border, delete confirmation | PASS |
| Дополнительные карточки | Не входят в crop | Сохранены из текущего приложения | PASS |

Панель: `comparison-panel.png`; наложение — только диагностика.
