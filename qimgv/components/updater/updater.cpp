#include "updater.h"
#include "settings.h"
#include "components/actionmanager/actionmanager.h"
#include <QDialog>
#include <QTimer>
#include <QCoreApplication>
#include <QApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QMessageBox>
#include <QProcess>
#include <QPushButton>
#include <QStandardPaths>
#include <QDebug>
#include <algorithm>

static const char *RELEASES_URL = "https://api.github.com/repos/CalvinWest/Westcut/releases?per_page=20";
static const char *RELEASES_PAGE = "https://github.com/CalvinWest/Westcut/releases";

static std::function<QString()> currentFileProvider;

void Updater::setCurrentFileProvider(std::function<QString()> provider) {
    currentFileProvider = provider;
}

Updater::Updater(QWidget *_dialogParent, QObject *parent) : QObject(parent), dialogParent(_dialogParent) {
}

// WESTCUT_FAKE_VERSION=<build id> pretends to be that build (for testing).
QString Updater::currentVersion() {
    QString fake = qEnvironmentVariable("WESTCUT_FAKE_VERSION");
    return fake.isEmpty() ? QCoreApplication::applicationVersion() : fake;
}

bool Updater::isSupported() {
    if(qEnvironmentVariableIsSet("WESTCUT_FAKE_VERSION"))
        return true;
#ifdef _WIN32
    // local/dev builds have no release to compare against; portable copies
    // aren't touched by the installer
    QString v = currentVersion();
    if(v.isEmpty() || v == "dev" || !v.contains('-'))
        return false;
    return !QFile::exists(QCoreApplication::applicationDirPath() + "/portable.txt");
#else
    return false;
#endif
}

QList<WestcutRelease> Updater::parseReleases(const QByteArray &json) {
    QList<WestcutRelease> list;
    for(const auto &v : QJsonDocument::fromJson(json).array()) {
        QJsonObject r = v.toObject();
        if(r.value("draft").toBool())
            continue;
        WestcutRelease rel;
        rel.tag = r.value("tag_name").toString();
        if(!rel.tag.startsWith("westcut-x64_"))
            continue;
        rel.version = rel.tag.mid(QString("westcut-x64_").length());
        rel.published = QDateTime::fromString(r.value("published_at").toString(), Qt::ISODate);
        for(const auto &a : r.value("assets").toArray()) {
            QJsonObject asset = a.toObject();
            QString name = asset.value("name").toString();
            if(name.startsWith("Westcut-Setup-") && name.endsWith(".exe")) {
                rel.setupUrl = QUrl(asset.value("browser_download_url").toString());
                rel.setupSize = static_cast<qint64>(asset.value("size").toDouble());
            }
        }
        list.append(rel);
    }
    std::sort(list.begin(), list.end(), [](const WestcutRelease &a, const WestcutRelease &b) {
        return a.published > b.published;
    });
    return list;
}

// Newer = published after the release we're running. If ours isn't listed
// (deleted, or a local build), fall back to comparing the date in the id.
bool Updater::isNewer(const WestcutRelease &candidate, const QList<WestcutRelease> &all, const QString &current) {
    if(candidate.version == current)
        return false;
    for(const auto &r : all) {
        if(r.version == current)
            return candidate.published > r.published;
    }
    return candidate.version.left(8) >= current.left(8);
}

void Updater::checkInBackground() {
    if(!isSupported() || !settings->westcutAutoUpdate())
        return;
    QDateTime last = settings->westcutLastUpdateCheck();
    if(last.isValid() && last.secsTo(QDateTime::currentDateTimeUtc()) < 20 * 3600)
        return;
    startCheck(false);
}

void Updater::checkNow() {
    if(!isSupported()) {
        QMessageBox::information(dialogParent, tr("Check for updates"),
            tr("Automatic updates only work in an installed Westcut build.\n"
               "Get the latest version from %1").arg(RELEASES_PAGE));
        return;
    }
    startCheck(true);
}

void Updater::startCheck(bool userAsked) {
    if(checkReply || downloadReply)
        return;
    interactive = userAsked;
    QNetworkRequest req{QUrl(RELEASES_URL)};
    req.setHeader(QNetworkRequest::UserAgentHeader, "Westcut-updater");
    req.setRawHeader("Accept", "application/vnd.github+json");
    checkReply = net.get(req);
    connect(checkReply, &QNetworkReply::finished, this, &Updater::onCheckFinished);
}

void Updater::onCheckFinished() {
    QNetworkReply *reply = checkReply;
    if(!reply)
        return;
    reply->deleteLater();
    if(reply->error() != QNetworkReply::NoError) {
        qDebug() << "[westcut] update check failed:" << reply->errorString();
        if(interactive)
            QMessageBox::warning(dialogParent, tr("Check for updates"),
                                 tr("Couldn't reach GitHub:\n%1").arg(reply->errorString()));
        return;
    }
    settings->setWestcutLastUpdateCheck(QDateTime::currentDateTimeUtc());
    QList<WestcutRelease> releases = parseReleases(reply->readAll());
    auto latest = std::find_if(releases.begin(), releases.end(),
                               [](const WestcutRelease &r) { return r.setupUrl.isValid(); });
    if(latest != releases.end() && isNewer(*latest, releases, currentVersion())) {
        offerUpdate(*latest);
    } else if(interactive) {
        QMessageBox::information(dialogParent, tr("Check for updates"),
                                 tr("You have the latest Westcut (%1).").arg(currentVersion()));
    }
}

void Updater::offerUpdate(const WestcutRelease &release) {
    QMessageBox box(dialogParent);
    box.setWindowTitle(tr("Westcut update"));
    box.setIcon(QMessageBox::Information);
    box.setText(tr("A new version of Westcut is available."));
    box.setInformativeText(tr("New: %1\nYou have: %2\n\nUpdating takes about a minute. "
                              "Westcut will close and reopen.").arg(release.version, currentVersion()));
    QPushButton *updateBtn = box.addButton(tr("Update now"), QMessageBox::AcceptRole);
    box.addButton(tr("Later"), QMessageBox::RejectRole);
    box.setDefaultButton(updateBtn);
    box.exec();
    if(box.clickedButton() == updateBtn)
        download(release);
}

void Updater::download(const WestcutRelease &release) {
    setupPath = QDir(QStandardPaths::writableLocation(QStandardPaths::TempLocation))
                    .filePath(QString("Westcut-Setup-%1.exe").arg(release.version));
    QNetworkRequest req(release.setupUrl);
    req.setHeader(QNetworkRequest::UserAgentHeader, "Westcut-updater");
    req.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    delete setupFile;
    setupFile = new QFile(setupPath, this);
    if(!setupFile->open(QIODevice::WriteOnly)) {
        QMessageBox::warning(dialogParent, tr("Westcut update"), tr("Couldn't save the installer to %1.").arg(setupPath));
        return;
    }
    downloadReply = net.get(req);
    // write to disk as it arrives instead of holding ~200 MB in memory
    connect(downloadReply, &QNetworkReply::readyRead, this, [this]() {
        if(downloadReply && setupFile)
            setupFile->write(downloadReply->readAll());
    });

    progress = new QProgressDialog(tr("Downloading Westcut %1...").arg(release.version), tr("Cancel"),
                                   0, 100, dialogParent);
    progress->setWindowTitle(tr("Westcut update"));
    progress->setWindowModality(Qt::WindowModal);
    progress->setMinimumDuration(0);
    progress->setAutoClose(false);
    progress->setAutoReset(false);
    progress->setValue(0);
    qint64 expected = release.setupSize;
    connect(downloadReply, &QNetworkReply::downloadProgress, this, [this, expected](qint64 got, qint64 total) {
        if(total <= 0)
            total = expected;
        if(progress && total > 0)
            progress->setValue(static_cast<int>(got * 100 / total));
    });
    connect(progress, &QProgressDialog::canceled, this, [this]() {
        if(downloadReply)
            downloadReply->abort();
    });
    connect(downloadReply, &QNetworkReply::finished, this, &Updater::onDownloadFinished);
}

void Updater::onDownloadFinished() {
    QNetworkReply *reply = downloadReply;
    if(!reply)
        return;
    reply->deleteLater();
    if(progress) {
        progress->close();
        progress->deleteLater();
    }
    if(setupFile) {
        setupFile->write(reply->readAll());
        setupFile->close();
    }
    if(reply->error() != QNetworkReply::NoError) {
        QFile::remove(setupPath);
        if(reply->error() != QNetworkReply::OperationCanceledError)
            QMessageBox::warning(dialogParent, tr("Westcut update"),
                                 tr("The download failed:\n%1").arg(reply->errorString()));
        return;
    }
    // a real installer is a Windows executable ("MZ") of a plausible size
    QFile check(setupPath);
    bool ok = check.size() > 1000000 && check.open(QIODevice::ReadOnly) && check.read(2) == "MZ";
    check.close();
    if(!ok) {
        QFile::remove(setupPath);
        QMessageBox::warning(dialogParent, tr("Westcut update"), tr("The downloaded installer looks damaged."));
        return;
    }
    runInstaller();
}

void Updater::runInstaller() {
    QString current = currentFileProvider ? currentFileProvider() : QString();
    // /SILENT: progress window only. The installer closes Westcut if it's
    // still running and reopens it (with the same file) when done.
    QStringList args = {"/SILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/CLOSEAPPLICATIONS", "/relaunch=1"};
    if(!current.isEmpty())
        args << QString("/open=%1").arg(QDir::toNativeSeparators(current));
    if(!QProcess::startDetached(setupPath, args)) {
        QMessageBox::warning(dialogParent, tr("Westcut update"),
                             tr("Couldn't start the installer. You can run it yourself:\n%1")
                                 .arg(QDir::toNativeSeparators(setupPath)));
        return;
    }
    // Quit the normal way so settings and window position are saved. Close any
    // open dialog (e.g. Preferences) first, or the app wouldn't exit.
    QTimer::singleShot(0, qApp, []() {
        for(QWidget *w : QApplication::topLevelWidgets()) {
            if(qobject_cast<QDialog*>(w) && w->isVisible())
                w->close();
        }
        actionManager->invokeAction("exit");
        QTimer::singleShot(3000, qApp, &QCoreApplication::quit); // just in case
    });
}
