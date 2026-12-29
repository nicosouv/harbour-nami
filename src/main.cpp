#ifdef QT_QML_DEBUG
#include <QtQuick>
#endif

#include <QGuiApplication>
#include <QQuickView>
#include <QQmlContext>
#include <QQmlEngine>
#include <QStandardPaths>
#include <QDir>
#include <QCoreApplication>
#include <QTranslator>
#include <QLocale>
#include <QScreen>

#include "facepipeline.h"
#include "facedetector.h"
#include "facerecognizer.h"
#include "facedatabase.h"
#include "faceimageprovider.h"
#include "logging.h"
#include "backkey.h"

#include <csignal>
#include <cstring>
#include <exception>
#include <execinfo.h>
#include <unistd.h>

namespace {

// Writes a native backtrace straight to stderr, which journald records
// alongside the app's other output. Deliberately allocation-free and
// lock-free: it runs from a terminate or signal handler, where the process
// is already in no state to be doing anything clever.
void dumpBacktrace(const char *reason)
{
    ssize_t written = write(STDERR_FILENO, reason, strlen(reason));
    written = write(STDERR_FILENO, "\n", 1);
    (void)written;

    void *frames[64];
    int count = backtrace(frames, 64);
    backtrace_symbols_fd(frames, count, STDERR_FILENO);
}

// "pure virtual method called" ends up here, with the stack still holding
// whoever made the call - which is exactly what we cannot see otherwise
void onTerminate()
{
    dumpBacktrace("=== nami: std::terminate ===");
    std::_Exit(134);
}

void onFatalSignal(int signum)
{
    dumpBacktrace(signum == SIGSEGV ? "=== nami: SIGSEGV ===" : "=== nami: SIGABRT ===");
    signal(signum, SIG_DFL);
    raise(signum);
}

}

int main(int argc, char *argv[])
{
    std::set_terminate(onTerminate);
    signal(SIGSEGV, onFatalSignal);
    signal(SIGABRT, onFatalSignal);

    // Setup application
    QScopedPointer<QGuiApplication> app(new QGuiApplication(argc, argv));
    app->setApplicationName("harbour-nami");
    app->setOrganizationName("harbour-nami");

    // Create QML view
    QScopedPointer<QQuickView> view(new QQuickView);

    // Get application data paths
    QString dataDir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QString cacheDir = QStandardPaths::writableLocation(QStandardPaths::CacheLocation);
    QString picturesDir = QStandardPaths::writableLocation(QStandardPaths::PicturesLocation);

    // Create directories if needed
    QDir().mkpath(dataDir);
    QDir().mkpath(cacheDir);

    // Model paths (bundled with app)
    QString appDir = QCoreApplication::applicationDirPath() + "/../share/harbour-nami";
    QString detectorModelPath = appDir + "/models/face_detection_yunet_2023mar.onnx";
    QString recognizerModelPath = appDir + "/models/face_recognition_sface_2021dec.onnx";
    QString databasePath = dataDir + "/nami.db";

    // Under the app's logging category rather than plain qDebug: this ran on
    // every launch and put the user's private paths in the system journal.
    // Enable with QT_LOGGING_RULES="nami.pipeline.debug=true".
    qCDebug(lcNami) << "=== Harbour Nami Face Recognition ===";
    qCDebug(lcNami) << "Application directory:" << appDir;
    qCDebug(lcNami) << "Data directory:" << dataDir;
    qCDebug(lcNami) << "Cache directory:" << cacheDir;
    qCDebug(lcNami) << "Pictures directory:" << picturesDir;
    qCDebug(lcNami) << "Detector model:" << detectorModelPath;
    qCDebug(lcNami) << "Recognizer model:" << recognizerModelPath;
    qCDebug(lcNami) << "Database:" << databasePath;

    // Create face pipeline
    FacePipeline *pipeline = new FacePipeline(app.data());

    // Bundled clip music and the beat grids computed for it at build time
    pipeline->setMediaDir(appDir + "/media");

    // Initialize pipeline
    bool initialized = pipeline->initialize(
        detectorModelPath,
        recognizerModelPath,
        databasePath
    );

    if (!initialized) {
        qCritical() << "Failed to initialize face pipeline!";
        qCritical() << "Make sure ML models are present in:" << appDir + "/models/";
        // Continue anyway - QML will show error page
    }

    // Load translations (falls back to source English strings).
    // The user can override the system locale via Settings ("language" key).
    QTranslator *translator = new QTranslator(app.data());
    QString languageOverride = pipeline->getSetting("language", "system");
    QString locale = (languageOverride.isEmpty() || languageOverride == "system")
        ? QLocale::system().name()  // e.g. "fr_FR"
        : languageOverride;
    QString i18nDir = appDir + "/translations";
    if (translator->load("harbour-nami-" + locale, i18nDir) ||
        translator->load("harbour-nami-" + locale.section('_', 0, 0), i18nDir)) {
        app->installTranslator(translator);
        qCDebug(lcNami) << "Loaded translation for" << locale;
    }

    // Face thumbnail provider (crops cached in the app cache dir)
    view->engine()->addImageProvider("faces", new FaceImageProvider(cacheDir));

    // Expose to QML
    view->rootContext()->setContextProperty("facePipeline", pipeline);
    view->rootContext()->setContextProperty("appDataDir", dataDir);
    view->rootContext()->setContextProperty("appCacheDir", cacheDir);
    view->rootContext()->setContextProperty("defaultGalleryPath", picturesDir);
#ifdef APP_VERSION
    view->rootContext()->setContextProperty("appVersion", QStringLiteral(APP_VERSION));
#else
    view->rootContext()->setContextProperty("appVersion", QStringLiteral("dev"));
#endif

    // The Commodore Callback is a flip phone: a small screen, keys under it
    const QSize screen = app->primaryScreen()->size();
    const bool hasKeys = qMax(screen.width(), screen.height()) < 800;
    BackKey backKey;
    if (hasKeys) {
        backKey.watch(view.data());
    }
    view->rootContext()->setContextProperty("hasKeys", hasKeys);
    view->rootContext()->setContextProperty("backKey", &backKey);

    // Set QML source
    view->setSource(QUrl::fromLocalFile(appDir + "/qml/harbour-nami.qml"));

    // Show view
    view->showFullScreen();

    return app->exec();
}
