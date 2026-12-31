// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once
#include <QObject>
#include <QPointer>
#include <QVariantMap>
#include <qqmlregistration.h>

namespace LayanDock {
// All Plasma panel instances share one coordinator, including configuration
// windows created in a separate QML engine.
class DockSync : public QObject {
    Q_OBJECT
    QML_ANONYMOUS
    Q_PROPERTY(QVariantList docks READ docks NOTIFY docksChanged)
    Q_PROPERTY(QVariantList members READ members NOTIFY settingsChanged)
    Q_PROPERTY(QStringList options READ options NOTIFY settingsChanged)
public:
    explicit DockSync(QObject *parent);
    QVariantList docks() const;
    QVariantList members() const { return m_members; }
    QStringList options() const { return m_options; }
    void attach(int id, int screen, QObject *config, QObject *panel);
    Q_INVOKABLE bool configure(QVariantList ids, QStringList options, int source);
Q_SIGNALS:
    void docksChanged();
    void settingsChanged();
private Q_SLOTS:
    void changed();
private:
    struct Peer {
        int screen;
        QPointer<QObject> config;
        QPointer<QObject> panel;
        QVariantMap previous;
    };
    void flush();
    void apply(int id);
    bool save() const;
    QVariantMap read(const Peer &peer) const;
    QMap<int, Peer> m_peers;
    QVariantList m_members;
    QStringList m_options;
    QVariantMap m_values;
    int m_source = 0;
    bool m_pending = false;
};
}
