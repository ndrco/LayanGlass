# Layan Glass Configurator

Редактор темы Layan Glass 1.7 для KDE Plasma 6. Настраивает прозрачность панелей и меню, скругление Dock, цвет и размер индикаторов окон.

## Установка на Kubuntu 26.04

[Скачать пакет .deb](https://github.com/ndrco/LayanGlass/releases/download/v1.2.0/layan-glass-configurator_1.2.0-1_all.deb) · [Русское руководство](LayanGlass-1.2.0-RU.md) · [English guide](LayanGlass-1.2.0-EN.md)

```bash
sudo apt install ./layan-glass-configurator_1.2.0-1_all.deb
layan-glass-configurator
```

## Тесты и сборка

Требуются Python 3.10+, PyQt6, Bash, dpkg и gzip.

```bash
/usr/bin/python3 test_glass.py LayanGlass17
./build.sh
```

[GPL v3](LICENSE) · [Лицензии компонентов](copyright) · [Авторы темы](LayanGlass17/AUTHORS)
