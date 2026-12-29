#pragma once

#include <QWidget>
#include <QSize>

class VideoPlayer : public QWidget {
    Q_OBJECT
public:
    explicit VideoPlayer(QWidget *parent = nullptr);
    virtual bool showVideo(QString file) = 0;
    virtual void seek(int pos) = 0;
    virtual void seekRelative(int pos) = 0;
    virtual void pauseResume() = 0;
    virtual void frameStep() = 0;
    virtual void frameStepBack() = 0;
    virtual void stop() = 0;
    virtual void setPaused(bool mode) = 0;
    virtual void setMuted(bool) = 0;
    virtual bool muted() = 0;
    virtual void volumeUp() = 0;
    virtual void volumeDown() = 0;
    virtual void setVolume(int) = 0;
    virtual int volume() = 0;
    virtual void setVideoUnscaled(bool mode) = 0;
    virtual void setLoopPlayback(bool mode) = 0;
    // Westcut: precise geometry/timing for video editing
    virtual QSize videoSize() = 0;          // display size, rotation applied; empty if unknown
    virtual double positionSeconds() = 0;
    virtual double durationSeconds() = 0;
    virtual void seekExact(double seconds) = 0;
    virtual void seekFast(double seconds) = 0; // nearest keyframe, for scrubbing

signals:
    void durationChanged(int value);
    void positionChanged(int value);
    void videoPaused(bool);
    void playbackFinished();
    void videoSizeChanged(QSize size);

public slots:
    virtual void show();
    virtual void hide();
};
