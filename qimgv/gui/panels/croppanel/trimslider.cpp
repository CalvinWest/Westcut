#include "trimslider.h"
#include <QPainter>
#include <QMouseEvent>
#include <QStyle>
#include <QStyleOptionSlider>

TrimSlider::TrimSlider(QWidget *parent) : QSlider(Qt::Horizontal, parent) {
    setMinimumHeight(22);
    setFocusPolicy(Qt::NoFocus);
}

void TrimSlider::setTrimRange(int start, int end) {
    startMs = start;
    endMs = end;
    update();
}

int TrimSlider::xForValue(int value) const {
    QStyleOptionSlider opt;
    initStyleOption(&opt);
    QRect groove = style()->subControlRect(QStyle::CC_Slider, &opt, QStyle::SC_SliderGroove, this);
    QRect handle = style()->subControlRect(QStyle::CC_Slider, &opt, QStyle::SC_SliderHandle, this);
    int span = groove.width() - handle.width();
    return groove.x() + handle.width() / 2 +
           QStyle::sliderPositionFromValue(minimum(), maximum(), value, span);
}

void TrimSlider::paintEvent(QPaintEvent *event) {
    QSlider::paintEvent(event);
    if(startMs < 0 && endMs < 0)
        return;
    int x1 = xForValue(startMs < 0 ? minimum() : startMs);
    int x2 = xForValue(endMs < 0 ? maximum() : endMs);
    QPainter p(this);
    QColor band(255, 170, 40, 90);
    p.fillRect(QRect(QPoint(x1, height() / 2 - 5), QPoint(x2, height() / 2 + 5)), band);
    QPen pen(QColor(255, 170, 40));
    pen.setWidth(2);
    p.setPen(pen);
    if(startMs >= 0)
        p.drawLine(x1, 2, x1, height() - 3);
    if(endMs >= 0)
        p.drawLine(x2, 2, x2, height() - 3);
}

// jump straight to the clicked position instead of paging
void TrimSlider::mousePressEvent(QMouseEvent *event) {
    if(event->button() == Qt::LeftButton && maximum() > minimum()) {
        QStyleOptionSlider opt;
        initStyleOption(&opt);
        QRect groove = style()->subControlRect(QStyle::CC_Slider, &opt, QStyle::SC_SliderGroove, this);
        QRect handle = style()->subControlRect(QStyle::CC_Slider, &opt, QStyle::SC_SliderHandle, this);
        if(!handle.contains(event->pos())) {
            int span = groove.width() - handle.width();
            int pos = event->pos().x() - groove.x() - handle.width() / 2;
            setValue(QStyle::sliderValueFromPosition(minimum(), maximum(), pos, span));
            emit sliderMoved(value());
        }
    }
    QSlider::mousePressEvent(event);
}
