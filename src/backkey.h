// The Commodore Callback's left key means "back". Depending on the system it
// arrives as a key, as a request to close the window, or as both. Whichever it
// is, the page in front is asked once, and only leave() closes the app.
#pragma once

#include <QElapsedTimer>
#include <QKeyEvent>
#include <QObject>
#include <QWindow>

class BackKey : public QObject
{
    Q_OBJECT
public:
    explicit BackKey(QObject *parent = nullptr) : QObject(parent) {}

    void watch(QWindow *window)
    {
        m_window = window;
        window->installEventFilter(this);
    }

    Q_INVOKABLE void leave()
    {
        m_leaving = true;
        if (m_window) {
            m_window->close();
        }
    }

    bool eventFilter(QObject *, QEvent *event) override
    {
        if (event->type() == QEvent::KeyPress || event->type() == QEvent::KeyRelease) {
            const QKeyEvent *key = static_cast<QKeyEvent *>(event);
            if (key->key() != Qt::Key_Back) {
                return false;
            }
            if (event->type() == QEvent::KeyPress && !key->isAutoRepeat()) {
                m_pressed.start();
                emit asked();
            }
            return true;
        }
        if (event->type() == QEvent::Close) {
            // From the app switcher the window is not active: a real close
            if (m_leaving || !m_window->isActive()) {
                return false;
            }
            event->ignore();
            // Not twice for one press
            if (!m_pressed.isValid() || m_pressed.hasExpired(700)) {
                emit asked();
            }
            return true;
        }
        return false;
    }

signals:
    void asked();

private:
    QWindow *m_window = nullptr;
    QElapsedTimer m_pressed;
    bool m_leaving = false;
};
