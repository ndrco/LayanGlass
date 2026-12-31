"""Run under dbus-run-session. Test the actual QML plugin against a fake KWin."""
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from PyQt6.QtCore import QTimer, QUrl
from PyQt6.QtQml import QQmlComponent, QQmlEngine
from PyQt6.QtWidgets import QApplication

DBusGMainLoop(set_as_default=True)
app = QApplication([])
bus = dbus.SessionBus()
name = dbus.service.BusName("org.kde.KWin", bus, do_not_queue=True)


class KWin(dbus.service.Object):
    shown = False
    changes = []

    @dbus.service.method("org.freedesktop.DBus.Properties", in_signature="ss", out_signature="v")
    def Get(self, interface, prop):
        assert (interface, prop) == ("org.kde.KWin", "showingDesktop")
        return dbus.Boolean(self.shown)

    @dbus.service.method("org.kde.KWin", in_signature="b", out_signature="")
    def showDesktop(self, requested):
        self.shown = bool(requested)
        self.changes.append(self.shown)
        if len(self.changes) == 1:
            QTimer.singleShot(0, dock.toggleDesktop)
        else:
            app.quit()


kwin = KWin(name, "/KWin")
engine = QQmlEngine()
component = QQmlComponent(engine)
component.setData(b"import org.ndrco.layandock\nDockTools {}", QUrl())
assert component.isReady(), component.errorString()
dock = component.create()
QTimer.singleShot(0, dock.toggleDesktop)
QTimer.singleShot(3000, app.quit)
app.exec()
assert kwin.changes == [True, False], kwin.changes
print("PASS KWin desktop toggle")
