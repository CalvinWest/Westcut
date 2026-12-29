#pragma once

// Westcut: checks GitHub Releases for a newer Westcut build and installs it
// (downloads Westcut-Setup-*.exe, runs it silently, Westcut reopens).

#include <QObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QPointer>
#include <QProgressDialog>
#include <QWidget>
#include <QDateTime>
#include <QFile>
#include <functional>

struct WestcutRelease {
    QString tag;         // westcut-x64_20261229-abc1234
    QString version;     // 20261229-abc1234
    QDateTime published;
    QUrl setupUrl;
    qint64 setupSize = 0;
};

class Updater : public QObject {
    Q_OBJECT
public:
    explicit Updater(QWidget *dialogParent, QObject *parent = nullptr);
    static bool isSupported();          // installed Windows build with a real build id
    static QString currentVersion();
    static bool isNewer(const WestcutRelease &candidate, const QList<WestcutRelease> &all, const QString &current);
    static QList<WestcutRelease> parseReleases(const QByteArray &json);
    // lets the updated Westcut reopen the file that was being viewed
    static void setCurrentFileProvider(std::function<QString()> provider);

public slots:
    void checkInBackground();           // at most once a day, silent unless an update exists
    void checkNow();                    // user asked: always reports the result

private:
    QWidget *dialogParent;
    QNetworkAccessManager net;
    QPointer<QNetworkReply> checkReply, downloadReply;
    QPointer<QProgressDialog> progress;
    bool interactive = false;
    QString setupPath;
    QFile *setupFile = nullptr;

    void startCheck(bool userAsked);
    void onCheckFinished();
    void offerUpdate(const WestcutRelease &release);
    void download(const WestcutRelease &release);
    void onDownloadFinished();
    void runInstaller();
};
