#pragma once

// Westcut: crops and/or trims a video with ffmpeg, re-encoding as close to
// the original as possible (codec, bit depth, HDR/colour tags, frame timing,
// bitrate scaled to the cropped area). Audio and metadata are copied.

#include <QObject>
#include <QProcess>
#include <QRect>
#include <QString>
#include <QStringList>
#include <QJsonObject>
#include <QDateTime>

struct VideoExportRequest {
    QString sourcePath;
    QRect crop;            // in displayed (rotation-applied) pixels; null = no crop
    double start = -1;     // seconds, -1 = from beginning
    double end = -1;       // seconds, -1 = to the end
    bool replaceOriginal = false;
};

class VideoExporter : public QObject {
    Q_OBJECT
public:
    explicit VideoExporter(QObject *parent = nullptr);
    ~VideoExporter();
    bool isRunning() const;
    static QString ffmpegPath();
    static QString ffprobePath();

public slots:
    void start(const VideoExportRequest &request);
    void cancel();

signals:
    void progress(int percent);
    // Emitted (synchronously) right before the original is deleted, so the
    // caller can make the player release the file.
    void aboutToReplace(const QString &path);
    void finished(bool success, const QString &outputPath, const QString &error);

private:
    enum class Stage { Idle, Probing, Encoding };
    Stage stage = Stage::Idle;
    QProcess *process = nullptr;
    VideoExportRequest req;
    QStringList encoders;      // remaining encoders to try, best first
    QString currentEncoder;
    QString tmpPath, outputSuffix, lastErrorLines;
    QJsonObject videoStream;
    double srcDuration = 0, expectedDuration = 0;
    qint64 srcVideoBitrate = 0;
    bool cancelled = false;
    bool hwDecode = true;      // GPU decoding; dropped if an attempt fails
    QByteArray progressBuffer;

    void startProbe();
    void onProbeFinished();
    void startEncode();
    void onEncodeFinished(int exitCode, QProcess::ExitStatus status);
    void onEncodeOutput();
    QStringList buildEncodeArgs(const QString &encoder) const;
    bool finalizeOutput(QString &outPath, QString &error);
    void fail(const QString &error);
    void cleanupTmp();
    static QString uniqueEditPath(const QString &sourcePath, const QString &suffix);
};
