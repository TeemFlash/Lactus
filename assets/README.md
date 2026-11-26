# assets

Корзины и сетка рисуются геометрическими примитивами в Canvas. Реалистичный мяч загружается один раз из assets/images/basketball.png и используется офлайн. Реальные записи звуков входят в assets/audio/. Происхождение ассетов указано в ../LICENSES.md.

## Логотип Lactus

[lactus-logo.png](branding/lactus-logo.png) - неизменённый master PNG 1254×1254 с alpha, создан встроенным imagegen. [Точный запрос](branding/lactus-logo-prompt.txt), происхождение - в [LICENSES.md](../LICENSES.md).

Знак используется в главном меню. Из него экспортированы Android legacy/adaptive и iOS иконки на фоне #252831. Android foreground имеет прозрачный фон и отступы под маску; iOS экспорт без alpha. Старый логотип сохранён только как история и не включён в pubspec.

## Игровой мяч

[Изображение](images/basketball.png) - оригинальный PNG 1254×1254 с прозрачным фоном, созданный встроенным imagegen. [Промпт](images/basketball-prompt.txt). Рисунок загружается один раз, вращается в полёте и рисуется позади нитей сетки.

Визуальный референс найден в [Pinterest](https://www.pinterest.com/pin/1108659633313960667/). Чужой PNG не включён в проект.
