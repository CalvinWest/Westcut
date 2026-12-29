#include "videoexporter.h"
#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QThread>
#include <QDebug>
#include <cmath>

VideoExporter::VideoExporter(QObject *parent) : QObject(parent) {
}

VideoExporter::~VideoExporter() {
    if(process && process->state() != QProcess::NotRunning) {
        cancelled = true;
        process->kill();
        process->waitForFinished(2000);
    }
    cleanupTmp();
}

bool VideoExporter::isRunning() const {
    return stage != Stage::Idle;
}

static QString bundledTool(const QString &name) {
#ifdef _WIN32
    QString path = QCoreApplication::applicationDirPath() + "/" + name + ".exe";
#else
    QString path = QCoreApplication::applicationDirPath() + "/" + name;
#endif
    return QFileInfo::exists(path) ? path : name; // fall back to PATH
}

QString VideoExporter::ffmpegPath() {
    return bundledTool("ffmpeg");
}

QString VideoExporter::ffprobePath() {
    return bundledTool("ffprobe");
}

void VideoExporter::start(const VideoExportRequest &request) {
    if(isRunning())
        return;
    req = request;
    cancelled = false;
    hwDecode = true;
    encoders.clear();
    currentEncoder.clear();
    lastErrorLines.clear();
    videoStream = QJsonObject();
    srcDuration = expectedDuration = 0;
    srcVideoBitrate = 0;
    startProbe();
}

void VideoExporter::cancel() {
    if(!isRunning())
        return;
    cancelled = true;
    if(process)
        process->kill();
}

// ---------------------------------------------------------------- probing

void VideoExporter::startProbe() {
    stage = Stage::Probing;
    emit progress(0);
    delete process;
    process = new QProcess(this);
    connect(process, qOverload<int, QProcess::ExitStatus>(&QProcess::finished), this, [this](int, QProcess::ExitStatus) {
        onProbeFinished();
    });
    connect(process, &QProcess::errorOccurred, this, [this](QProcess::ProcessError err) {
        if(err == QProcess::FailedToStart)
            fail(tr("Could not run ffprobe (%1).").arg(ffprobePath()));
    });
    process->start(ffprobePath(), {"-v", "error", "-print_format", "json",
                                   "-show_streams", "-show_format", req.sourcePath});
}

static qint64 jsonInt(const QJsonValue &v) {
    return v.isString() ? v.toString().toLongLong() : static_cast<qint64>(v.toDouble());
}

void VideoExporter::onProbeFinished() {
    if(stage != Stage::Probing)
        return;
    if(cancelled) {
        fail(tr("Export cancelled."));
        return;
    }
    QJsonDocument doc = QJsonDocument::fromJson(process->readAllStandardOutput());
    QJsonObject root = doc.object();
    QJsonArray streams = root.value("streams").toArray();
    QJsonObject format = root.value("format").toObject();
    qint64 audioBitrate = 0;
    for(const auto &s : streams) {
        QJsonObject o = s.toObject();
        QString type = o.value("codec_type").toString();
        bool attachedPic = o.value("disposition").toObject().value("attached_pic").toInt() == 1;
        if(type == "video" && !attachedPic && videoStream.isEmpty())
            videoStream = o;
        else if(type == "audio")
            audioBitrate += jsonInt(o.value("bit_rate"));
    }
    if(videoStream.isEmpty()) {
        fail(tr("No video stream found."));
        return;
    }
    srcDuration = format.value("duration").toString().toDouble();
    if(srcDuration <= 0)
        srcDuration = videoStream.value("duration").toString().toDouble();

    // video bitrate: stream value, mkv BPS tag, container minus audio, or size/duration
    srcVideoBitrate = jsonInt(videoStream.value("bit_rate"));
    if(srcVideoBitrate <= 0)
        srcVideoBitrate = videoStream.value("tags").toObject().value("BPS").toString().toLongLong();
    if(srcVideoBitrate <= 0 && jsonInt(format.value("bit_rate")) > 0)
        srcVideoBitrate = jsonInt(format.value("bit_rate")) - audioBitrate;
    if(srcVideoBitrate <= 0 && srcDuration > 0)
        srcVideoBitrate = static_cast<qint64>(QFileInfo(req.sourcePath).size() * 8 / srcDuration * 0.95);
    if(srcVideoBitrate <= 0)
        srcVideoBitrate = 8000000;

    // displayed size (rotation applied) to validate the crop
    int w = videoStream.value("width").toInt();
    int h = videoStream.value("height").toInt();
    for(const auto &sd : videoStream.value("side_data_list").toArray()) {
        int rot = qAbs(sd.toObject().value("rotation").toInt());
        if(rot % 180 == 90)
            std::swap(w, h);
    }
    if(!req.crop.isNull()) {
        // 4:2:0 video needs even sizes/offsets
        QRect c = req.crop.intersected(QRect(0, 0, w, h));
        c = QRect(c.x() & ~1, c.y() & ~1, c.width() & ~1, c.height() & ~1);
        if(c.width() < 16 || c.height() < 16) {
            fail(tr("Crop area is too small."));
            return;
        }
        req.crop = (c.size() == QSize(w, h)) ? QRect() : c;
    }
    if(w > 0 && h > 0 && !req.crop.isNull()) {
        double areaRatio = static_cast<double>(req.crop.width()) * req.crop.height() / (static_cast<double>(w) * h);
        srcVideoBitrate = qMax<qint64>(300000, static_cast<qint64>(srcVideoBitrate * areaRatio));
    }

    double from = req.start > 0 ? req.start : 0;
    double to = (req.end > 0 && (srcDuration <= 0 || req.end < srcDuration)) ? req.end : srcDuration;
    expectedDuration = qMax(0.1, to - from);

    QString codec = videoStream.value("codec_name").toString();
    bool tenBit = videoStream.value("pix_fmt").toString().contains("10");
    if(codec == "h264")
        encoders = tenBit ? QStringList{"libx264"} : QStringList{"h264_nvenc", "libx264"};
    else
        encoders = {"hevc_nvenc", "libx265"}; // hevc, and anything else becomes hevc

    QString suffix = QFileInfo(req.sourcePath).suffix();
    outputSuffix = QStringList({"mp4", "mov", "m4v"}).contains(suffix.toLower()) ? suffix : "mp4";
    tmpPath = QFileInfo(req.sourcePath).dir().filePath(
                QString(".westcut-tmp-%1.%2").arg(QDateTime::currentMSecsSinceEpoch()).arg(outputSuffix));
    startEncode();
}

// ---------------------------------------------------------------- encoding

QStringList VideoExporter::buildEncodeArgs(const QString &encoder) const {
    auto num = [](double v) { return QString::number(v, 'f', 3); };
    bool tenBit = videoStream.value("pix_fmt").toString().contains("10");
    bool nvenc = encoder.endsWith("_nvenc");
    bool hevc = encoder.startsWith("hevc") || encoder == "libx265";
    qint64 b = srcVideoBitrate;

    QStringList args;
    args << "-hide_banner" << "-nostdin" << "-y" << "-loglevel" << "error"
         << "-progress" << "pipe:1" << "-nostats";
    // Decode on the GPU when possible (4K HEVC decoding is the slow part on the
    // CPU). Frames are copied back to memory, so crop/rotation work as usual;
    // ffmpeg falls back to software decoding if there's no suitable decoder.
    if(hwDecode)
        args << "-hwaccel" << "auto";
    if(req.start > 0)
        args << "-ss" << num(req.start);
    args << "-i" << req.sourcePath;
    if(req.end > 0)
        args << "-t" << num(req.end - qMax(0.0, req.start));
    args << "-map" << "0:v:0" << "-map" << "0:a?" << "-map_metadata" << "0";
    // ffmpeg applies the rotation before filters, so crop is in displayed pixels
    if(!req.crop.isNull())
        args << "-vf" << QString("crop=%1:%2:%3:%4").arg(req.crop.width()).arg(req.crop.height())
                                                   .arg(req.crop.x()).arg(req.crop.y());
    args << "-c:v" << encoder;
    if(nvenc)
        args << "-preset" << "p5" << "-tune" << "hq" << "-rc" << "vbr";
    else
        args << "-preset" << "medium";
    args << "-b:v" << QString::number(b) << "-maxrate" << QString::number(b * 3 / 2)
         << "-bufsize" << QString::number(b * 2);
    if(encoder == "hevc_nvenc")
        args << "-pix_fmt" << (tenBit ? "p010le" : "yuv420p") << "-profile:v" << (tenBit ? "main10" : "main");
    else if(encoder == "h264_nvenc")
        args << "-pix_fmt" << "yuv420p" << "-profile:v" << "high";
    else
        args << "-pix_fmt" << (tenBit ? "yuv420p10le" : "yuv420p");
    if(encoder == "libx265")
        args << "-x265-params" << "log-level=error";
    // keep colour description (HDR/HLG, BT.2020 etc.)
    const QList<QPair<QString, QString>> colorTags = {
        {"color_primaries", "-color_primaries"}, {"color_transfer", "-color_trc"},
        {"color_space", "-colorspace"}, {"color_range", "-color_range"}};
    for(const auto &t : colorTags) {
        QString v = videoStream.value(t.first).toString();
        if(!v.isEmpty() && v != "unknown" && v != "reserved")
            args << t.second << v;
    }
    if(hevc && outputSuffix.toLower() != "mkv")
        args << "-tag:v" << "hvc1";
    args << "-fps_mode" << "passthrough" << "-c:a" << "copy";
    if(QStringList({"mp4", "mov", "m4v"}).contains(outputSuffix.toLower()))
        args << "-movflags" << "+faststart";
    args << tmpPath;
    return args;
}

void VideoExporter::startEncode() {
    if(encoders.isEmpty()) {
        fail(tr("Video encoding failed:\n%1").arg(lastErrorLines.trimmed()));
        return;
    }
    stage = Stage::Encoding;
    currentEncoder = encoders.takeFirst();
    progressBuffer.clear();
    delete process;
    process = new QProcess(this);
    connect(process, &QProcess::readyReadStandardOutput, this, &VideoExporter::onEncodeOutput);
    connect(process, &QProcess::readyReadStandardError, this, [this]() {
        lastErrorLines = (lastErrorLines + QString::fromUtf8(process->readAllStandardError())).right(1500);
    });
    connect(process, qOverload<int, QProcess::ExitStatus>(&QProcess::finished), this, &VideoExporter::onEncodeFinished);
    connect(process, &QProcess::errorOccurred, this, [this](QProcess::ProcessError err) {
        if(err == QProcess::FailedToStart)
            fail(tr("Could not run ffmpeg (%1).").arg(ffmpegPath()));
    });
    QStringList args = buildEncodeArgs(currentEncoder);
    qDebug() << "[westcut] ffmpeg" << args;
    process->start(ffmpegPath(), args);
}

void VideoExporter::onEncodeOutput() {
    progressBuffer += process->readAllStandardOutput();
    int nl;
    while((nl = progressBuffer.indexOf('\n')) >= 0) {
        QByteArray line = progressBuffer.left(nl).trimmed();
        progressBuffer.remove(0, nl + 1);
        if(line.startsWith("out_time_us=") || line.startsWith("out_time_ms=")) { // both are microseconds
            double secs = line.mid(line.indexOf('=') + 1).toDouble() / 1000000.0;
            emit progress(qBound(0, static_cast<int>(secs / expectedDuration * 100), 99));
        }
    }
}

void VideoExporter::onEncodeFinished(int exitCode, QProcess::ExitStatus status) {
    if(stage != Stage::Encoding)
        return;
    if(cancelled) {
        fail(tr("Export cancelled."));
        return;
    }
    if(status != QProcess::NormalExit || exitCode != 0) {
        qDebug() << "[westcut]" << currentEncoder << (hwDecode ? "(gpu decode)" : "") << "failed:" << lastErrorLines;
        QFile::remove(tmpPath);
        if(hwDecode) {
            // retry the same encoder with software decoding first
            hwDecode = false;
            encoders.prepend(currentEncoder);
        }
        startEncode(); // next attempt (e.g. CPU encoder when NVENC is unavailable)
        return;
    }
    QString outPath, error;
    if(!finalizeOutput(outPath, error)) {
        fail(error);
        return;
    }
    stage = Stage::Idle;
    emit progress(100);
    emit finished(true, outPath, QString());
}

// ---------------------------------------------------------------- output

QString VideoExporter::uniqueEditPath(const QString &sourcePath, const QString &suffix) {
    QFileInfo fi(sourcePath);
    QString base = fi.dir().filePath(fi.completeBaseName() + "_edit");
    QString path = base + "." + suffix;
    for(int i = 2; QFileInfo::exists(path); i++)
        path = base + QString::number(i) + "." + suffix;
    return path;
}

bool VideoExporter::finalizeOutput(QString &outPath, QString &error) {
    QFileInfo tmpInfo(tmpPath);
    if(!tmpInfo.exists() || tmpInfo.size() == 0) {
        error = tr("Export produced no output.");
        return false;
    }
    // keep the original's modification date so files still sort by date
    QDateTime srcModified = QFileInfo(req.sourcePath).lastModified();
    {
        QFile f(tmpPath);
        if(f.open(QIODevice::Append)) {
            f.setFileTime(srcModified, QFileDevice::FileModificationTime);
            f.close();
        }
    }

    if(req.replaceOriginal) {
        QFileInfo src(req.sourcePath);
        QString target = src.dir().filePath(src.completeBaseName() + "." + outputSuffix);
        emit aboutToReplace(req.sourcePath);
        // the player may need a moment to release the file (Windows locks open files)
        bool removed = false;
        for(int i = 0; i < 30 && !removed; i++) {
            removed = QFile::remove(req.sourcePath);
            if(!removed) {
                QCoreApplication::processEvents();
                QThread::msleep(100);
            }
        }
        if(!removed) {
            outPath = uniqueEditPath(req.sourcePath, outputSuffix);
            if(!QFile::rename(tmpPath, outPath)) {
                error = tr("Could not save the exported video.");
                return false;
            }
            error = tr("Could not replace the original (file in use). Saved as %1 instead.")
                        .arg(QFileInfo(outPath).fileName());
            tmpPath.clear();
            return false;
        }
        if(target != req.sourcePath && QFileInfo::exists(target))
            target = uniqueEditPath(req.sourcePath, outputSuffix);
        outPath = target;
    } else {
        outPath = uniqueEditPath(req.sourcePath, outputSuffix);
    }
    if(!QFile::rename(tmpPath, outPath)) {
        error = tr("Could not save the exported video to %1.").arg(outPath);
        return false;
    }
    tmpPath.clear();
    return true;
}

void VideoExporter::fail(const QString &error) {
    if(stage == Stage::Idle && error.isEmpty())
        return;
    stage = Stage::Idle;
    if(process && process->state() != QProcess::NotRunning)
        process->kill();
    cleanupTmp();
    emit finished(false, QString(), error);
}

void VideoExporter::cleanupTmp() {
    if(!tmpPath.isEmpty() && QFileInfo::exists(tmpPath))
        QFile::remove(tmpPath);
    tmpPath.clear();
}
