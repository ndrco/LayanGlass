# Layan Glass Configurator 1.2.0

## Установка и запуск

Для KDE Plasma 6 на Kubuntu 26.04. Пакет включает тему Layan Glass 1.7.

```bash
sudo apt install ./layan-glass-configurator_1.2.0-1_all.deb
layan-glass-configurator
```

При переходе с установки через `install.sh` команда `layan-glass-configurator --migrate` сохраняет старый ярлык в файле `.bak`. Запуск без sudo.

## Настройка

Предпросмотр показывает изменения прозрачности, скругления и индикаторов окон. Для прозрачности панелей в Plasma нужен режим «Полупрозрачно».

- **Применить** — сохранить настройки в рабочей копии темы и включить её.
- **Сбросить значения** — вернуть исходные значения в форме.
- **Исходная тема** — сразу включить LayanGlass17.

Рабочие копии `LayanStudioA` и `LayanStudioB` находятся в `${XDG_DATA_HOME:-$HOME/.local/share}/plasma/desktoptheme/`. При каждом применении программа перезаписывает неактивную копию. Для резервного копирования достаточно сохранить обе папки со скрытыми файлами.

## Диагностика

`layan-glass-configurator --check` проверяет доступность команд Plasma и генерацию SVG без смены темы.

## Удаление

После переключения на стандартную тему пакет можно удалить. Пользовательские копии сохранятся.

```bash
plasma-apply-desktoptheme default && sudo apt remove layan-glass-configurator
```
