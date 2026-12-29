#pragma once

#include <QWidget>
#include <QScreen>
#include <QStyleOption>
#include <QStyledItemDelegate>
#include <QAbstractItemView>
#include <QPainter>
#include <QtGlobal>
#include "gui/customwidgets/sidepanelwidget.h"
#include "gui/customwidgets/iconwidget.h"
#include "gui/customwidgets/spinboxinputfix.h"
#include "gui/overlays/cropoverlay.h"
#include <QTimer>
#include <QVBoxLayout>
#include <functional>
#include <QElapsedTimer>
#include <QLabel>
#include <QPushButton>
#include <QGroupBox>
#include <QKeyEvent>
#include <QApplication>
#include <QAbstractSpinBox>
#include <QLineEdit>
#include "trimslider.h"
#include <QDebug>

namespace Ui {
class CropPanel;
}

class CropPanel : public SidePanelWidget
{
    Q_OBJECT

public:
    explicit CropPanel(CropOverlay *_overlay, QWidget *parent = nullptr);
    ~CropPanel();
    void setImageRealSize(QSize);
    void setVideoMode(bool mode);
    // Westcut trim: called periodically while a video is shown
    void setVideoPosition(double seconds, double duration);
    double trimStart() const; // -1 if not set
    double trimEnd() const;   // -1 if not set
    bool handleVideoKey(QKeyEvent *event);
    bool eventFilter(QObject *watched, QEvent *event) override;
    void setExportRunning(bool running);
    void setExportProgress(int percent);

public slots:
    void onSelectionOutsideChange(QRect rect);
    void show();

signals:
    void videoSeekRequested(double seconds, bool exact);
    void videoPlayPauseRequested();
    void videoFrameStepRequested(bool forward);
    // crop is null for "no crop"; start/end are -1 when not set
    void videoExportRequested(QRect crop, double start, double end, bool replaceOriginal);
    void videoExportCancelRequested();
    void crop(QRect);
    void cropAndSave(QRect);
    void cancel();
    void cropClicked();
    void selectionChanged(QRect);
    void selectAll();
    void aspectRatioChanged(QPointF);

protected:
    void paintEvent(QPaintEvent *);
    void keyPressEvent(QKeyEvent *event);
    void wheelEvent(QWheelEvent *event);

private slots:
    void doCrop();
    void doCropSave();
    void onSelectionChange();
    void onAspectRatioChange(); // via manual input
    void onAspectRatioSelected(); // via ComboBox
    void setFocusCropBtn();
    void setFocusCropSaveBtn();

    void doCropDefaultAction();
private:
    bool videoMode = false;
    // trim UI (built in code, shown only for videos)
    QGroupBox *trimBox = nullptr;
    TrimSlider *trimSlider = nullptr;
    QLabel *positionLabel = nullptr, *startLabel = nullptr, *endLabel = nullptr, *exportLabel = nullptr;
    QPushButton *cancelExportBtn = nullptr;
    bool exportRunning = false;
    void requestVideoExport(bool replace);
    double videoPos = 0, videoDuration = 0;
    double mTrimStart = -1, mTrimEnd = -1;
    double seekTarget = 0;
    QElapsedTimer seekTimer;
    void setupTrimUi();
    void updateTrimUi();
    static QString formatTime(double seconds);
    void setTrimStartHere();
    void setTrimEndHere();
    void clearTrim();

    Ui::CropPanel *ui;
    QRect cropRect;
    CropOverlay *overlay;
    QSize realSize;
};
