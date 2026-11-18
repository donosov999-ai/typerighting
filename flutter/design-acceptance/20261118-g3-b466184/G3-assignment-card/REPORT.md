# G3-assignment-card — сравнение эскиза и сборки

Статус: **ready_for_review**. Личной приёмки Дениса нет.

Сборка `b466184`, iOS simulator iPhone 17e, 390×844 CSS, DPR 3, ru/m/dark. `COACH_SCREEN=3`.

| элемент | фактически | результат |
|---|---|---|
| Карточка задания | Новый `StudentAssignmentDetailsPanel` из реального `CoachStudentTask`, не история ученика | PASS |
| Цель | `lesson.goal`: 30 WPM · 90% точности | PASS |
| Расписание и шаги | Срок, названия, прогресс и выполненные шаги | PASS |
| Начать практику | Запуск первого незавершённого шага; production переходит через `openAssignmentDetails` | PASS |
| Комментарий | `task.comment` | PASS |
| Офлайн | Статус «Доступно офлайн» | PASS |
| Заголовок | «Урок» вместо «Задание» из mockup | PASS по смыслу |

Предыдущий capture с историей Anna Peters заменён правильным состоянием.
