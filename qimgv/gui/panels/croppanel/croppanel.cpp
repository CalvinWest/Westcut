#include "croppanel.h"
#include "ui_croppanel.h"

CropPanel::CropPanel(CropOverlay *_overlay, QWidget *parent) :
    SidePanelWidget(parent),
    ui(new Ui::CropPanel),
    overlay(_overlay)
{
    ui->setupUi(this);
    setFocusPolicy(Qt::NoFocus);

    ui->ARcomboBox->setItemDelegate(new QStyledItemDelegate(ui->ARcomboBox));
    ui->ARcomboBox->view()->setTextElideMode(Qt::ElideNone);

    ui->headerIcon->setIconPath(":/res/icons/common/other/image-crop48.png");

    ui->ARcomboBox->setIconPath(":res/icons/common/other/dropDownArrow.png");

    hide();

    if(settings->defaultCropAction() == ACTION_CROP)
        setFocusCropBtn();
    else
        setFocusCropSaveBtn();

    connect(ui->cropButton, &PushButtonFocusInd::rightPressed, this, &CropPanel::setFocusCropBtn);
    connect(ui->cropSaveButton, &PushButtonFocusInd::rightPressed, this, &CropPanel::setFocusCropSaveBtn);

    connect(ui->cancelButton, SIGNAL(clicked()), this, SIGNAL(cancel()));
    connect(ui->cropButton, SIGNAL(clicked()), this, SLOT(doCrop()));
    connect(ui->cropSaveButton, SIGNAL(clicked()), this, SLOT(doCropSave()));
    connect(ui->width, SIGNAL(valueChanged(int)), this, SLOT(onSelectionChange()));
    connect(ui->height, SIGNAL(valueChanged(int)), this, SLOT(onSelectionChange()));
    connect(ui->posX, SIGNAL(valueChanged(int)), this, SLOT(onSelectionChange()));
    connect(ui->posY, SIGNAL(valueChanged(int)), this, SLOT(onSelectionChange()));
    connect(ui->ARX, SIGNAL(valueChanged(double)), this, SLOT(onAspectRatioChange()));
    connect(ui->ARY, SIGNAL(valueChanged(double)), this, SLOT(onAspectRatioChange()));
    connect(ui->ARcomboBox, SIGNAL(currentIndexChanged(int)), this, SLOT(onAspectRatioSelected()));

    connect(overlay, SIGNAL(selectionChanged(QRect)),
            this, SLOT(onSelectionOutsideChange(QRect)));
    connect(this, SIGNAL(selectionChanged(QRect)),
            overlay, SLOT(onSelectionOutsideChange(QRect)));
    connect(this, SIGNAL(aspectRatioChanged(QPointF)),
            overlay, SLOT(setAspectRatio(QPointF)));
    connect(overlay, SIGNAL(escPressed()), this, SIGNAL(cancel()));
    connect(overlay, SIGNAL(cropDefault()), this, SLOT(doCropDefaultAction()));
    connect(overlay, SIGNAL(cropSave()), this, SLOT(doCropSave()));
    connect(this, SIGNAL(selectAll()), overlay, SLOT(selectAll()));

    setupTrimUi();
}

// ---------------------------------------------------------------- Westcut trim

void CropPanel::setupTrimUi() {
    trimBox = new QGroupBox(this);
    auto vbox = new QVBoxLayout(trimBox);
    vbox->setSpacing(6);

    auto title = new QLabel(tr("Trim"), trimBox);
    title->setAlignment(Qt::AlignCenter);
    vbox->addWidget(title);

    trimSlider = new TrimSlider(trimBox);
    trimSlider->setRange(0, 0);
    vbox->addWidget(trimSlider);

    auto transport = new QHBoxLayout();
    auto prevBtn = new QPushButton("<", trimBox);
    auto playBtn = new QPushButton(tr("Play/Pause"), trimBox);
    auto nextBtn = new QPushButton(">", trimBox);
    prevBtn->setToolTip(tr("Previous frame (,)"));
    nextBtn->setToolTip(tr("Next frame (.)"));
    playBtn->setToolTip(tr("Play / pause (Space)"));
    prevBtn->setFixedWidth(32);
    nextBtn->setFixedWidth(32);
    transport->addWidget(prevBtn);
    transport->addWidget(playBtn, 1);
    transport->addWidget(nextBtn);
    vbox->addLayout(transport);

    positionLabel = new QLabel(trimBox);
    positionLabel->setAlignment(Qt::AlignCenter);
    vbox->addWidget(positionLabel);

    // "Keep: 0:05.83 -> 0:07.80"
    auto rangeRow = new QHBoxLayout();
    startLabel = new QLabel(trimBox);
    endLabel = new QLabel(trimBox);
    auto arrow = new QLabel("->", trimBox);
    startLabel->setAlignment(Qt::AlignRight | Qt::AlignVCenter);
    endLabel->setAlignment(Qt::AlignLeft | Qt::AlignVCenter);
    rangeRow->addWidget(new QLabel(tr("Keep:"), trimBox));
    rangeRow->addWidget(startLabel, 1);
    rangeRow->addWidget(arrow);
    rangeRow->addWidget(endLabel, 1);
    vbox->addLayout(rangeRow);

    auto markRow = new QHBoxLayout();
    auto startBtn = new QPushButton(tr("Start (I)"), trimBox);
    auto endBtn = new QPushButton(tr("End (O)"), trimBox);
    auto clearBtn = new QPushButton(tr("Clear"), trimBox);
    startBtn->setToolTip(tr("Set trim start at the current position (I)"));
    endBtn->setToolTip(tr("Set trim end at the current position (O)"));
    clearBtn->setToolTip(tr("Remove trim points"));
    markRow->addWidget(startBtn);
    markRow->addWidget(endBtn);
    markRow->addWidget(clearBtn);
    vbox->addLayout(markRow);

    exportLabel = new QLabel(trimBox);
    exportLabel->setAlignment(Qt::AlignCenter);
    exportLabel->setWordWrap(true);
    exportLabel->hide();
    vbox->addWidget(exportLabel);
    cancelExportBtn = new QPushButton(tr("Cancel export"), trimBox);
    cancelExportBtn->setFocusPolicy(Qt::NoFocus);
    cancelExportBtn->hide();
    vbox->addWidget(cancelExportBtn);
    connect(cancelExportBtn, &QPushButton::clicked, this, &CropPanel::videoExportCancelRequested);

    for(auto b : {prevBtn, playBtn, nextBtn, startBtn, endBtn, clearBtn})
        b->setFocusPolicy(Qt::NoFocus);

    // insert below the aspect ratio box
    int idx = ui->verticalLayout_2->indexOf(ui->groupBox_3);
    ui->verticalLayout_2->insertWidget(idx + 1, trimBox);
    trimBox->hide();

    // while dragging: cheap keyframe seeks, and show the time under the cursor;
    // on release: exact seek to the chosen frame
    connect(trimSlider, &QSlider::sliderMoved, this, [this](int ms) {
        videoPos = ms / 1000.0;
        positionLabel->setText(formatTime(videoPos) + " / " + formatTime(videoDuration));
        emit videoSeekRequested(videoPos, false);
    });
    connect(trimSlider, &QSlider::sliderReleased, this, [this]() {
        videoPos = trimSlider->value() / 1000.0;
        seekTarget = videoPos;
        seekTimer.start();
        emit videoSeekRequested(videoPos, true);
    });
    connect(prevBtn, &QPushButton::clicked, this, [this]() { emit videoFrameStepRequested(false); });
    connect(nextBtn, &QPushButton::clicked, this, [this]() { emit videoFrameStepRequested(true); });
    connect(playBtn, &QPushButton::clicked, this, &CropPanel::videoPlayPauseRequested);
    connect(startBtn, &QPushButton::clicked, this, &CropPanel::setTrimStartHere);
    connect(endBtn, &QPushButton::clicked, this, &CropPanel::setTrimEndHere);
    connect(clearBtn, &QPushButton::clicked, this, &CropPanel::clearTrim);

    updateTrimUi();
    qApp->installEventFilter(this);
}

bool CropPanel::eventFilter(QObject *watched, QEvent *event) {
    if(event->type() == QEvent::KeyPress && videoMode && isVisible()) {
        auto keyEvent = static_cast<QKeyEvent*>(event);
        if(!keyEvent->isAutoRepeat() || keyEvent->key() == Qt::Key_Comma || keyEvent->key() == Qt::Key_Period) {
            if(handleVideoKey(keyEvent))
                return true;
        } else if(keyEvent->key() == Qt::Key_I || keyEvent->key() == Qt::Key_O || keyEvent->key() == Qt::Key_Space) {
            return true; // swallow auto-repeat of the editing keys
        }
    }
    return SidePanelWidget::eventFilter(watched, event);
}

// Keyboard shortcuts while editing a video. Caught application-wide (see
// eventFilter) so they work whatever has focus and override the normal
// shortcuts, e.g. "I" (image info).
bool CropPanel::handleVideoKey(QKeyEvent *event) {
    if(!videoMode || !isVisible())
        return false;
    // let number fields receive "," and "." while typing
    QWidget *fw = QApplication::focusWidget();
    bool typing = fw && (qobject_cast<QAbstractSpinBox*>(fw) || qobject_cast<QLineEdit*>(fw));
    if(typing && (event->key() == Qt::Key_Comma || event->key() == Qt::Key_Period))
        return false;
    if(event->modifiers() & (Qt::ControlModifier | Qt::AltModifier | Qt::MetaModifier))
        return false;
    switch(event->key()) {
    case Qt::Key_I:      setTrimStartHere(); return true;
    case Qt::Key_O:      setTrimEndHere(); return true;
    case Qt::Key_Space:  emit videoPlayPauseRequested(); return true;
    case Qt::Key_Comma:  emit videoFrameStepRequested(false); return true;
    case Qt::Key_Period: emit videoFrameStepRequested(true); return true;
    default:             return false;
    }
}

QString CropPanel::formatTime(double seconds) {
    if(seconds < 0)
        return "-";
    int totalCs = qRound(seconds * 100);
    int cs = totalCs % 100;
    int s = (totalCs / 100) % 60;
    int m = (totalCs / 6000) % 60;
    int h = totalCs / 360000;
    QString str = QString("%1:%2.%3").arg(m).arg(s, 2, 10, QChar('0')).arg(cs, 2, 10, QChar('0'));
    if(h > 0)
        str = QString("%1:%2").arg(h).arg(str.rightJustified(8, '0'));
    return str;
}

void CropPanel::setVideoPosition(double seconds, double duration) {
    if(!videoMode)
        return;
    bool durationChanged = !qFuzzyCompare(duration + 1, videoDuration + 1);
    videoDuration = duration;
    if(durationChanged)
        trimSlider->setRange(0, qMax(0, static_cast<int>(duration * 1000)));
    // While scrubbing, and briefly after a seek, the player still reports the
    // old position; don't let that drag the slider back.
    bool seeking = trimSlider->isSliderDown() ||
                   (seekTimer.isValid() && seekTimer.elapsed() < 600 && qAbs(seconds - seekTarget) > 0.1);
    if(seeking)
        return;
    videoPos = seconds;
    trimSlider->setValue(static_cast<int>(seconds * 1000));
    positionLabel->setText(formatTime(seconds) + " / " + formatTime(duration));
}

void CropPanel::setTrimStartHere() {
    mTrimStart = videoPos;
    if(mTrimEnd >= 0 && mTrimEnd <= mTrimStart)
        mTrimEnd = -1;
    updateTrimUi();
}

void CropPanel::setTrimEndHere() {
    mTrimEnd = videoPos;
    if(mTrimStart >= 0 && mTrimStart >= mTrimEnd)
        mTrimStart = -1;
    updateTrimUi();
}

void CropPanel::clearTrim() {
    mTrimStart = mTrimEnd = -1;
    updateTrimUi();
}

void CropPanel::updateTrimUi() {
    startLabel->setText(mTrimStart < 0 ? tr("beginning") : formatTime(mTrimStart));
    endLabel->setText(mTrimEnd < 0 ? tr("end") : formatTime(mTrimEnd));
    trimSlider->setTrimRange(mTrimStart < 0 ? -1 : static_cast<int>(mTrimStart * 1000),
                             mTrimEnd < 0 ? -1 : static_cast<int>(mTrimEnd * 1000));
}

double CropPanel::trimStart() const {
    return mTrimStart;
}

double CropPanel::trimEnd() const {
    return mTrimEnd;
}

CropPanel::~CropPanel() {
    delete ui;
}

void CropPanel::setImageRealSize(QSize sz) {
    ui->width->setMaximum(sz.width());
    ui->height->setMaximum(sz.height());
    realSize = sz;
    // reset to free mode on image change
    ui->ARcomboBox->setCurrentIndex(0);
    // update aspect ratio in input fields

    onAspectRatioSelected();
}

// Westcut: videos are exported via ffmpeg instead (not wired up yet),
// so the image crop actions are disabled while a video is shown.
void CropPanel::setVideoMode(bool mode) {
    videoMode = mode;
    trimBox->setVisible(mode);
    videoPos = videoDuration = 0;
    clearTrim();
    ui->cropButton->setText(mode ? tr("Save as new") : tr("Crop"));
    ui->cropSaveButton->setText(mode ? tr("Replace original") : tr("Crop & Save"));
    ui->cropButton->setEnabled(!(mode && exportRunning));
    ui->cropSaveButton->setEnabled(!(mode && exportRunning));
}

void CropPanel::requestVideoExport(bool replace) {
    if(exportRunning)
        return;
    QRect target(ui->posX->value(), ui->posY->value(), ui->width->value(), ui->height->value());
    if(target.width() <= 0 || target.height() <= 0 || target.size() == realSize)
        target = QRect();
    emit videoExportRequested(target, mTrimStart, mTrimEnd, replace);
}

void CropPanel::setExportRunning(bool running) {
    exportRunning = running;
    cancelExportBtn->setVisible(running);
    exportLabel->setVisible(running);
    if(running)
        exportLabel->setText(tr("Exporting..."));
    if(videoMode) {
        ui->cropButton->setEnabled(!running);
        ui->cropSaveButton->setEnabled(!running);
    }
}

void CropPanel::setExportProgress(int percent) {
    if(exportRunning)
        exportLabel->setText(tr("Exporting... %1%").arg(percent));
}

void CropPanel::doCropDefaultAction() {
    if(videoMode)
        return;
    if(settings->defaultCropAction() == ACTION_CROP)
        doCrop();
    else
        doCropSave();
}

void CropPanel::doCrop() {
    if(videoMode) {
        requestVideoExport(false);
        return;
    }
    QRect target(ui->posX->value(), ui->posY->value(),
                 ui->width->value(), ui->height->value());
    if(target.width() > 0 && target.height() > 0 && target.size() != realSize)
        emit crop(target);
    else
        emit cancel();
}

void CropPanel::doCropSave() {
    if(videoMode) {
        requestVideoExport(true);
        return;
    }
    QRect target(ui->posX->value(), ui->posY->value(),
                 ui->width->value(), ui->height->value());
    if(target.width() > 0 && target.height() > 0 && target.size() != realSize)
        emit cropAndSave(target);
    else
        emit cancel();
}

// on user input
void CropPanel::onSelectionChange() {
    emit selectionChanged(QRect(ui->posX->value(),
                                ui->posY->value(),
                                ui->width->value(),
                                ui->height->value()));
}

void CropPanel::onAspectRatioChange() {
    ui->ARcomboBox->setCurrentIndex(1); // "Custom"
    if(ui->ARX->value() && ui->ARY->value())
        emit aspectRatioChanged(QPointF(ui->ARX->value(), ui->ARY->value()));
}

// 0 == free
// 1 == custom (from input fields)
// 2 == current image
// 3 == current screen
// 4 ...
void CropPanel::onAspectRatioSelected() {
    QPointF newAR(1, 1);

    int index = ui->ARcomboBox->currentIndex();
    switch(index) {
    case 0:
    {
        overlay->setLockAspectRatio(false);
        if(realSize.height() != 0)
            newAR = QPointF(qreal(realSize.width()) / realSize.height(), 1.0);
        break;
    }
    case 1:
    {
        newAR = QPointF(ui->ARX->value(), ui->ARY->value());
        break;
    }
    case 2:
    {
        newAR = QPointF(qreal(realSize.width()) / realSize.height(), 1.0);
        break;
    }
    case 3:
    {
        QScreen* screen = nullptr;
#if QT_VERSION >= 0x050A00
        screen = QGuiApplication::screenAt(mapToGlobal(ui->ARcomboBox->geometry().topLeft()));
        if(!screen)
            screen = QGuiApplication::primaryScreen();
#else
        screen = QGuiApplication::primaryScreen();
#endif
        newAR = QPointF(qreal(screen->geometry().width()) / screen->geometry().height(), 1.0);
        break;
    }
    case 4:
    {
        newAR = QPointF(1.0, 1.0);
        break;
    }
    case 5:
    {
        newAR = QPointF(4.0, 3.0);
        break;
    }
    case 6:
    {
        newAR = QPointF(16.0, 9.0);
        break;
    }
    case 7:
    {
        newAR = QPointF(16.0, 10.0);
        break;
    }
    default: // apply aspect ratio; update input fields
    {
        break;
    }
    }

    ui->ARX->blockSignals(true);
    ui->ARY->blockSignals(true);
    ui->ARX->setValue(newAR.x());
    ui->ARY->setValue(newAR.y());
    ui->ARX->blockSignals(false);
    ui->ARY->blockSignals(false);
    if(index)
        overlay->setAspectRatio(newAR);
}

void CropPanel::setFocusCropBtn() {
    settings->setDefaultCropAction(ACTION_CROP);
    ui->cropSaveButton->setHighlighted(false);
    ui->cropButton->setHighlighted(true);
}

void CropPanel::setFocusCropSaveBtn() {
    settings->setDefaultCropAction(ACTION_CROP_SAVE);
    ui->cropSaveButton->setHighlighted(true);
    ui->cropButton->setHighlighted(false);
}

// update input box values
void CropPanel::onSelectionOutsideChange(QRect rect) {
    ui->width->blockSignals(true);
    ui->height->blockSignals(true);
    ui->posX->blockSignals(true);
    ui->posY->blockSignals(true);

    ui->width->setValue(rect.width());
    ui->height->setValue(rect.height());
    ui->posX->setValue(rect.left());
    ui->posY->setValue(rect.top());

    ui->width->blockSignals(false);
    ui->height->blockSignals(false);
    ui->posX->blockSignals(false);
    ui->posY->blockSignals(false);
}

void CropPanel::paintEvent(QPaintEvent *) {
    QStyleOption opt;
    opt.initFrom(this);
    QPainter p(this);
    style()->drawPrimitive(QStyle::PE_Widget, &opt, &p, this);
}

void CropPanel::show() {
    QWidget::show();
    // stackoverflow sorcery
    QTimer::singleShot(0,ui->width,SLOT(setFocus()));
}

void CropPanel::keyPressEvent(QKeyEvent *event) {
    if(event->key() == Qt::Key_Enter || event->key() == Qt::Key_Return) {
        if(event->modifiers() == Qt::ShiftModifier)
            doCropSave();
        else
            doCropDefaultAction();
    } else if(event->key() == Qt::Key_Escape) {
        emit cancel();
    } else if(event->matches(QKeySequence::SelectAll)) {
        emit selectAll();
    } else {
        event->ignore();
    }
}

void CropPanel::wheelEvent(QWheelEvent *event) {
    event->accept();
}
