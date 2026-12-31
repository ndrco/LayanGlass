"""Load all four packaged pages with a disposable Plasma configuration."""
from pathlib import Path
import os
from PyQt6.QtCore import QObject, QSettings, QUrl, QMetaObject, Q_ARG
from PyQt6.QtQml import QQmlComponent, QQmlEngine
from PyQt6.QtWidgets import QApplication

app = QApplication([])
engine = QQmlEngine()
base = Path(os.environ["XDG_DATA_HOME"]) / "plasma/plasmoids/org.ndrco.layandock/contents"
settings = QSettings(str(Path(os.environ["XDG_CONFIG_HOME"]) / "layan-glass.ini"),
                     QSettings.Format.IniFormat)


def load(filename):
    component = QQmlComponent(engine, QUrl.fromLocalFile(str(base / filename)))
    assert component.isReady(), component.errorString()
    page = component.create()
    assert page, component.errorString()
    return page


def combos(page):
    return [w for w in page.findChildren(QObject) if w.property("currentText") is not None]


categories = load("config/config.qml")
layan = load("ui/ConfigLayan.qml")
appearance = load("ui/ConfigAppearance.qml")
sync = load("ui/ConfigSync.qml")
behavior = load("ui/ConfigBehavior.qml")
for name, index in dict(groupingStrategy=1, groupedTaskVisualization=3, middleClickAction=4,
                        wheelEnabled=2, sortingStrategy=2).items():
    assert behavior.setProperty("cfg_" + name, index)
appearance.setProperty("cfg_iconSpacing", 3)
selector = combos(layan)[0]
for index, lang in [(1, "en"), (0, "ru")]:
    QMetaObject.invokeMethod(selector, "activated", Q_ARG(int, index))
    app.processEvents()
    settings.sync()
    assert settings.value("language") == lang
    titles = [item.property("name") for item in categories.children()]
    assert titles[3] == ("Synchronization" if index else "Синхронизация")
    assert titles[1:3] == (["Appearance", "Behavior"] if index else ["Внешний вид", "Поведение"])
    assert [w.property("currentIndex") for w in combos(behavior)] == [1, 3, 2, 4, 2]
    assert [w.property("currentIndex") for w in combos(layan)[:4]] == [index, 1, 3, 2]
    assert combos(appearance)[0].property("currentText") == ("Large" if index else "Большой")
print("PASS English and Russian configuration pages and preserved selections")

# Exercise search and keyboard pinning without launching applications.
component = QQmlComponent(engine, QUrl.fromLocalFile(str(base / "ui/ApplicationPicker.qml")))
assert component.isReady(), component.errorString()
entries = [{"name": appname, "icon": "applications-other", "url": f"applications:{appname}.desktop"}
           for appname in ("Example", "Another")]
picker = component.createWithInitialProperties({"applications": entries})
assert picker, component.errorString()
search = next(w for w in picker.findChildren(QObject) if w.property("placeholderText"))
chosen = []
picker.chosen.connect(chosen.append)
for term in ("missing", "aNoTh"):
    search.setProperty("text", term)
    app.processEvents()
    QMetaObject.invokeMethod(search, "accepted")
    if term == "missing":
        assert not chosen
assert chosen == [entries[1]["url"]]
print("PASS application search and keyboard pin selection")
