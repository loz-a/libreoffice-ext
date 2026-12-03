Виправлення 0.2.8: Target Documents тепер відображаються як імена файлів у одноколонковому GridControl; повний шлях показується в tooltip рядка. У таблиці placeholders повний шлях Source Document показується в tooltip відповідної комірки.

Виправлення 0.2.8: скидання вибору GridControl перед заміною моделі, перевірка індексу вибраного рядка та коректний вибір Target Document після видалення останнього placeholder.

Placeholders 0.2.8 — модульна архітектура LibreOffice Basic
=============================================================

Модулі:
- Main — точка входу ShowManager та спільні Global-змінні.
- PlaceholderDialog — головний діалог, таблиця, діалог Add/Edit та події.
- PlaceholderManager — CRUD і перевірка конфігурацій.
- PlaceholderStorage — читання/запис placeholders.tsv та форматування шляхів.
- PlaceholderSearch — зарезервований модуль для майбутнього пошуку в Calc.

DocumentGenerator не включено: генерація документів буде окремим розширенням.

Стиль викликів:
Усі виклики власних Basic-процедур оформлено через Call, наприклад:
Call AddControl(oModel, "lstTargets", "...", 6, 19, 112, 176, "")
Функції, які повертають значення, викликаються у виразах без Call.

Встановлення:
1. Закрийте LibreOffice.
2. Відкрийте Tools → Extensions та видаліть попередню версію Placeholders.
3. Запустіть LibreOffice і встановіть PlaceholdersBasic_026.oxt.
4. Перезапустіть LibreOffice.
5. Запустіть Tools → Add-ons → Placeholders...

Збереження:
Конфігурація залишається у $(user)/placeholders.tsv. Оновлення розширення не повинно видаляти цей файл.

Примітки:
- Це модульний рефакторинг поточної версії. Пошук у Calc поки не реалізований.
- Basic GUI та модульні виклики потрібно перевірити в LibreOffice; runtime GUI-тест тут не виконувався.
