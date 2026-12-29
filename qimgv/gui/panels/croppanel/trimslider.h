#pragma once

#include <QSlider>

// Westcut: seek slider that also shows the kept (trimmed) range.
// Values are milliseconds.
class TrimSlider : public QSlider {
    Q_OBJECT
public:
    explicit TrimSlider(QWidget *parent = nullptr);
    void setTrimRange(int startMs, int endMs); // -1 = not set

protected:
    void paintEvent(QPaintEvent *event) override;
    void mousePressEvent(QMouseEvent *event) override;

private:
    int startMs = -1, endMs = -1;
    int xForValue(int value) const;
};
