// The flip phone's pages against a stubbed Silica and a made-up library: they
// load, every key does what it says, and no warning is printed. QML is
// otherwise parsed on the phone only. What this cannot prove is that the real
// Silica agrees with tests/qmlstub.
#include <QtTest>

#include <QDir>
#include <QPainter>
#include <QQmlComponent>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQmlProperty>
#include <QQuickImageProvider>
#include <QQuickItem>
#include <QQuickWindow>
#include <QScreen>

#include "backkey.h"

namespace {

QStringList g_warnings;

void collectWarnings(QtMsgType type, const QMessageLogContext &, const QString &message)
{
    if (type == QtDebugMsg || type == QtInfoMsg
        // The syntax 5.15 deprecates is the only one 5.6 understands
        || message.contains(QLatin1String("Implicitly defined onFoo properties"))) {
        return;
    }
    g_warnings.append(message);
}

QImage picture(int hue, int width, int height)
{
    QImage image(width, height, QImage::Format_RGB32);
    image.fill(QColor::fromHsv(hue % 360, 90, 220));
    QPainter painter(&image);
    painter.setPen(Qt::NoPen);
    painter.setBrush(QColor::fromHsv((hue + 40) % 360, 160, 120));
    painter.drawEllipse(QPoint(width / 2, height / 2), width / 4, height / 3);
    return image;
}

}

class Faces : public QQuickImageProvider
{
public:
    Faces() : QQuickImageProvider(QQuickImageProvider::Image) {}
    QImage requestImage(const QString &id, QSize *size, const QSize &) override
    {
        const QImage image = picture(int(qHash(id) % 360), 400, 400);
        if (size) {
            *size = image.size();
        }
        return image;
    }
};

class Orientation : public QObject
{
    Q_OBJECT
    Q_ENUMS(Value)
public:
    enum Value { Portrait = 1, Landscape = 2 };
};

class PageStatus : public QObject
{
    Q_OBJECT
    Q_ENUMS(Value)
public:
    enum Value { Inactive, Activating, Active, Deactivating };
};

// Two people, four faces waiting, one memory. Writes down what it is told.
class Library : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool initialized MEMBER initialized CONSTANT)
    Q_PROPERTY(bool processing MEMBER processing NOTIFY processingChanged)
    Q_PROPERTY(int totalPhotos MEMBER totalPhotos NOTIFY processingChanged)
    Q_PROPERTY(int processedPhotos MEMBER processedPhotos NOTIFY processingChanged)
public:
    bool initialized = true;
    bool processing = false;
    int totalPhotos = 0;
    int processedPhotos = 0;
    bool empty = false;
    QString photo;
    QStringList told;
    QSet<int> named;

    Q_INVOKABLE QString getSetting(const QString &, const QString &fallback = QString()) { return fallback; }
    Q_INVOKABLE void scanGalleries(const QStringList &, bool) { told << QStringLiteral("scan"); }
    Q_INVOKABLE int generateMemories(bool = false) { return 0; }
    Q_INVOKABLE int unscannedPhotoCount(const QStringList &) { return empty ? 128 : 0; }
    Q_INVOKABLE QVariantMap getStatistics()
    {
        return { { "total_photos", empty ? 0 : 40 } };
    }
    Q_INVOKABLE QVariantList getAllPeople()
    {
        if (empty) {
            return {};
        }
        return { QVariantMap{ { "person_id", 1 }, { "name", "Hugo" }, { "photo_count", 1 }, { "last_photo", 10 } },
                 QVariantMap{ { "person_id", 2 }, { "name", "Mamie" }, { "photo_count", 24 }, { "last_photo", 20 } } };
    }
    Q_INVOKABLE QVariantMap getPersonBestFace(int id) { return face(100 + id); }
    Q_INVOKABLE QVariantList getUnmappedFaces()
    {
        QVariantList list;
        for (int id = 1; id <= 4 && !empty; ++id) {
            if (!named.contains(id)) {
                list << face(id);
            }
        }
        return list;
    }
    Q_INVOKABLE QVariantList suggestPeopleForFace(int id, int)
    {
        if (id > 2) {
            return {};
        }
        return { QVariantMap{ { "person_id", 2 }, { "name", "Mamie" } },
                 QVariantMap{ { "person_id", 1 }, { "name", "Hugo" } } };
    }
    Q_INVOKABLE bool identifyFace(int id, int person, const QString &name)
    {
        named << id;
        told << QStringLiteral("%1 is %2 %3").arg(id).arg(person).arg(name);
        return true;
    }
    Q_INVOKABLE bool rejectSuggestion(int id, int person)
    {
        told << QStringLiteral("%1 not %2").arg(id).arg(person);
        return true;
    }
    Q_INVOKABLE bool ignoreFace(int id)
    {
        named << id;
        told << QStringLiteral("%1 ignored").arg(id);
        return true;
    }
    Q_INVOKABLE QVariantList getPersonPhotos(int)
    {
        QVariantList list;
        for (int i = 0; i < 24; ++i) {
            list << QVariantMap{ { "photo_id", i }, { "file_path", photo }, { "timestamp", 1790000000 - i * 90000 } };
        }
        return list;
    }
    Q_INVOKABLE bool removePersonFromPhoto(int, int) { return true; }
    Q_INVOKABLE QVariantList getMemories()
    {
        if (empty) {
            return {};
        }
        return { QVariantMap{ { "memory_id", 1 }, { "kind", "event" }, { "source_key", "2025-12-29" },
                              { "title", "2025-12-29" }, { "cover_photo", photo }, { "photo_count", 12 },
                              { "score", 0.5 } } };
    }
    Q_INVOKABLE bool setMemoryDismissed(int, bool) { return true; }
    Q_INVOKABLE QVariantMap composeMemoryClip(int, const QString &, double aspect)
    {
        QVariantList shots;
        for (int i = 0; i < 3; ++i) {
            shots << QVariantMap{ { "file_path", photo }, { "start_ms", i * 2000 }, { "duration_ms", 2000 },
                                  { "transition", "cut" }, { "transition_ms", 0 },
                                  { "from_x", 0 }, { "from_y", 0 }, { "from_w", 1 }, { "from_h", 1 },
                                  { "to_x", 0 }, { "to_y", 0 }, { "to_w", 1 }, { "to_h", 1 } };
        }
        return { { "duration_ms", 6000 }, { "track_path", QString() }, { "track_id", QString() },
                 { "track_start_ms", 0 }, { "aspect", aspect }, { "shots", shots },
                 { "grade", QVariantMap{ { "warmth", 0.0 }, { "vignette", 0.0 } } } };
    }

signals:
    void processingChanged();
    void scanCompleted(int photosProcessed, int facesDetected);

private:
    QVariantMap face(int id)
    {
        return { { "face_id", id }, { "photo_id", id }, { "photo_path", photo + QString::number(id) },
                 { "bbox_x", 0.3 }, { "bbox_y", 0.3 }, { "bbox_width", 0.2 }, { "bbox_height", 0.2 } };
    }
};

class TstKeysPages : public QObject
{
    Q_OBJECT
private slots:
    void initTestCase()
    {
        qmlRegisterUncreatableType<Orientation>("Sailfish.Silica", 1, 0, "Orientation", QStringLiteral("enum"));
        qmlRegisterUncreatableType<PageStatus>("Sailfish.Silica", 1, 0, "PageStatus", QStringLiteral("enum"));
        QVERIFY(m_dir.isValid());
        m_library.photo = m_dir.filePath(QStringLiteral("a.jpg"));
        QVERIFY(picture(30, 600, 800).save(m_library.photo, "JPG"));
    }

    void init()
    {
        g_warnings.clear();
        m_library.empty = false;
        m_library.told.clear();
        m_library.named.clear();
        m_previous = qInstallMessageHandler(collectWarnings);
        m_engine.reset(new QQmlEngine);
        m_engine->addImportPath(QStringLiteral(QML_STUB_DIR));
        m_engine->addImageProvider(QStringLiteral("faces"), new Faces);
        m_engine->rootContext()->setContextProperty(QStringLiteral("facePipeline"), &m_library);
        m_engine->rootContext()->setContextProperty(QStringLiteral("backKey"), &m_backKey);
        m_engine->rootContext()->setContextProperty(QStringLiteral("defaultGalleryPath"), m_dir.path());
        m_window.reset(new QQuickWindow);
        // Twice the Callback's 480 x 640: the stub theme is twice its size too
        m_window->resize(960, 1280);
        m_window->show();
    }

    void cleanup()
    {
        m_page.reset();
        m_window.reset();
        m_engine.reset();
        qInstallMessageHandler(m_previous);
        QVERIFY2(g_warnings.isEmpty(), qPrintable(g_warnings.join(QLatin1Char('\n'))));
    }

    void peopleAreLeafedThrough()
    {
        load("KeysHomePage");
        QCOMPARE(m_page->property("person").toMap().value("name").toString(), QStringLiteral("Mamie"));
        shot("1-people");
        press("right");
        QCOMPARE(m_page->property("person").toMap().value("name").toString(), QStringLiteral("Hugo"));
        press("right");
        QCOMPARE(m_page->property("index").toInt(), 0);
    }

    void firstLaunchOffersToScan()
    {
        m_library.empty = true;
        load("KeysHomePage");
        QTest::qWait(700);
        QVERIFY(m_library.told.isEmpty());
        shot("0-first");
        press("centre");
        QCOMPARE(m_library.told, QStringList(QStringLiteral("scan")));
        press("down");
        shot("0-nobody");
        press("down");
        shot("0-no-memory");
        press("centre");
    }

    // An answer waits for the next one, so that it can be taken back
    void whoIsThis()
    {
        load("KeysHomePage");
        press("down");
        shot("2-who");
        press("1");
        QVERIFY(m_library.told.isEmpty());
        press("back");
        press("2");
        QVERIFY(m_library.told.isEmpty());
        press("1");
        QCOMPARE(m_library.told, QStringList(QStringLiteral("1 not 2")));
        press("2");
        QCOMPARE(m_library.told.last(), QStringLiteral("1 is 1 Hugo"));
        press("2");
        QCOMPARE(m_library.told.last(), QStringLiteral("2 not 2"));
        // No more ideas: the same face, asked openly
        shot("2-who-open");
        press("3");
        QCOMPARE(m_library.told.last(), QStringLiteral("2 not 1"));
        press("2");
        press("2");
        QCOMPARE(m_library.told.last(), QStringLiteral("3 ignored"));
        shot("2-who-done");
        press("up");
        QCOMPARE(m_library.told.last(), QStringLiteral("4 ignored"));
        QCOMPARE(m_library.told.size(), 6);
    }

    void memoriesPlay()
    {
        load("KeysHomePage");
        press("up");
        shot("3-memory");
        press("centre");
        QTest::qWait(200);
        press("right");
        shot("3-memory-playing");
        press("centre");
        press("left");
        press("back");
        QCOMPARE(m_page->property("section").toInt(), 2);
        press("back");
        QCOMPARE(m_page->property("section").toInt(), 0);
    }

    void photosOfSomeone()
    {
        load("KeysPersonPage", { { "personId", 2 }, { "personName", "Mamie" } });
        for (const char *key : { "right", "down", "down", "left", "up", "down" }) {
            press(key);
        }
        shot("4-photos");
        load("KeysPhotoPage", { { "photos", m_library.getPersonPhotos(2) }, { "start", 3 }, { "personId", 2 },
                                { "personName", "Mamie" } });
        QCOMPARE(m_page->property("photo").toMap().value("photo_id").toInt(), 3);
        press("right");
        QCOMPARE(m_page->property("photo").toMap().value("photo_id").toInt(), 4);
        shot("5-photo");
    }

    void names()
    {
        load("KeysNamePage", { { "title", "Who is this?" } });
        press("down");
        press("down");
        press("down");
        QCOMPARE(m_page->property("row").toInt(), 1);
        shot("6-name");
        press("up");
        press("up");
        QCOMPARE(m_page->property("row").toInt(), -1);
        press("centre");    // nothing typed: nothing chosen
        QVERIFY(!m_page->property("done").toBool());
    }

    // As a key, as a request to close, or as both: asked once
    void leftKey()
    {
        QWindow window;
        window.show();
        window.requestActivate();
        QTRY_VERIFY(window.isActive());
        BackKey key;
        key.watch(&window);
        QSignalSpy asked(&key, SIGNAL(asked()));
        QCloseEvent close;
        QCoreApplication::sendEvent(&window, &close);
        QVERIFY(!close.isAccepted());
        QCOMPARE(asked.count(), 1);
        QKeyEvent down(QEvent::KeyPress, Qt::Key_Back, Qt::NoModifier);
        QCoreApplication::sendEvent(&window, &down);
        QCloseEvent again;
        QCoreApplication::sendEvent(&window, &again);
        QCOMPARE(asked.count(), 2);
        key.leave();
        QTRY_VERIFY(!window.isVisible());
    }

private:
    void load(const char *name, const QVariantMap &with = QVariantMap())
    {
        QQmlComponent component(m_engine.data(),
            QUrl::fromLocalFile(QStringLiteral(QML_DIR "/keys/%1.qml").arg(QLatin1String(name))));
        QVERIFY2(!component.isError(), qPrintable(component.errorString()));
        QObject *object = component.beginCreate(m_engine->rootContext());
        QVERIFY2(object, qPrintable(component.errorString()));
        for (auto it = with.begin(); it != with.end(); ++it) {
            // Unlike setProperty(), takes the default's binding away, as a push does
            QVERIFY(QQmlProperty::write(object, it.key(), it.value()));
        }
        QQuickItem *item = qobject_cast<QQuickItem *>(object);
        item->setParentItem(m_window->contentItem());
        item->setSize(QSizeF(m_window->size()));
        component.completeCreate();
        m_page.reset(item);
        QTest::qWait(100);
    }

    void press(const char *key)
    {
        QVERIFY(QMetaObject::invokeMethod(m_page.data(), "press", Q_ARG(QVariant, QLatin1String(key)),
                                          Q_ARG(QVariant, false)));
        QTest::qWait(30);
    }

    // What it looks like, for a person to check
    void shot(const char *name)
    {
        const QByteArray to = qgetenv("SHOT_DIR");
        if (!to.isEmpty()) {
            QTest::qWait(300);
            m_window->screen()->grabWindow(m_window->winId()).toImage()
                .save(QString::fromLocal8Bit(to) + QLatin1Char('/') + QLatin1String(name) + QStringLiteral(".png"));
        }
    }

    QTemporaryDir m_dir;
    Library m_library;
    BackKey m_backKey;
    QScopedPointer<QQmlEngine> m_engine;
    QScopedPointer<QQuickWindow> m_window;
    QScopedPointer<QQuickItem> m_page;
    QtMessageHandler m_previous = nullptr;
};

int main(int argc, char *argv[])
{
    QQuickWindow::setSceneGraphBackend(QSGRendererInterface::Software);
    QGuiApplication app(argc, argv);
    TstKeysPages test;
    return QTest::qExec(&test, argc, argv);
}

#include "tst_keyspages.moc"
