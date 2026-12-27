// Breeze, with buttons, fields, sliders, menus and KDE's Places panel drawn as bricks in the accent colour.
// SPDX-License-Identifier: GPL-3.0-or-later
#include <QApplication>
#include <QEvent>
#include <QPainter>
#include <QPainterPath>
#include <QProxyStyle>
#include <QSettings>
#include <QStandardPaths>
#include <QSlider>
#include <QStyleOption>
#include <QStylePlugin>
#include <QWidget>
#include <cmath>

class BrickByBrickStyle : public QProxyStyle
{
    Q_OBJECT
public:
    BrickByBrickStyle() : QProxyStyle(QStringLiteral("breeze")) {}

    void drawPrimitive(PrimitiveElement element, const QStyleOption *option, QPainter *painter, const QWidget *widget) const override
    {
        if (element == PE_PanelItemViewItem) {
            const auto item = qstyleoption_cast<const QStyleOptionViewItem *>(option);
            if (item && !widget && item->widget && item->widget->inherits("KFilePlacesView")) {
                drawBrick(item, painter);
                return;
            }
        }
        switch (element) {
        case PE_PanelButtonCommand:
            drawButton(option, painter);
            return;
        case PE_PanelButtonTool:
            drawToolButton(option, painter);
            return;
        case PE_FrameLineEdit:
            if (widget && widget->property("_breeze_borders_sides").isValid()) {
                break;
            }
            drawField(option, painter);
            return;
        case PE_PanelMenu:
            if (widget && !widget->isWindow()) {
                return;
            }
            QProxyStyle::drawPrimitive(element, option, painter, widget);
            drawFrame(painter, option->rect, accentColor(), 5);
            return;
        case PE_PanelTipLabel:
            QProxyStyle::drawPrimitive(element, option, painter, widget);
            drawFrame(painter, option->rect, accentColor(), 5);
            return;
        case PE_IndicatorCheckBox:
        case PE_IndicatorRadioButton:
            drawIndicator(option, painter, element == PE_IndicatorRadioButton);
            return;
        default:
            break;
        }
        QProxyStyle::drawPrimitive(element, option, painter, widget);
    }

    void drawControl(ControlElement element, const QStyleOption *option, QPainter *painter, const QWidget *widget) const override
    {
        if (const auto button = qstyleoption_cast<const QStyleOptionButton *>(option)) {
            if (element == CE_PushButtonBevel) {
                drawButton(option, painter);
                return;
            }
            if (element == CE_PushButtonLabel) {
                QStyleOptionButton label(*button);
                colorText(label);
                QProxyStyle::drawControl(element, &label, painter, widget);
                return;
            }
        }
        if (element == CE_ComboBoxLabel) {
            const auto combo = qstyleoption_cast<const QStyleOptionComboBox *>(option);
            if (combo && !combo->editable) {
                QStyleOptionComboBox label(*combo);
                colorText(label);
                QProxyStyle::drawControl(element, &label, painter, widget);
                return;
            }
        }
        if (element == CE_ProgressBar) {
            const auto bar = qstyleoption_cast<const QStyleOptionProgressBar *>(option);
            if (bar && bar->maximum > bar->minimum) {
                drawProgress(bar, painter, widget);
                return;
            }
        }
        QProxyStyle::drawControl(element, option, painter, widget);
    }

    void drawComplexControl(ComplexControl control, const QStyleOptionComplex *option, QPainter *painter, const QWidget *widget) const override
    {
        if (const auto combo = qstyleoption_cast<const QStyleOptionComboBox *>(option); combo && control == CC_ComboBox && combo->frame) {
            QStyleOptionComboBox rest(*combo);
            if (rest.subControls & SC_ComboBoxFrame) {
                combo->editable ? drawField(option, painter) : drawButton(option, painter);
                rest.subControls &= ~SC_ComboBoxFrame;
            }
            QProxyStyle::drawComplexControl(control, &rest, painter, widget);
            return;
        }
        if (const auto spin = qstyleoption_cast<const QStyleOptionSpinBox *>(option); spin && control == CC_SpinBox && spin->frame) {
            QStyleOptionSpinBox rest(*spin);
            if (rest.subControls & SC_SpinBoxFrame) {
                drawField(option, painter);
                rest.subControls &= ~SC_SpinBoxFrame;
            }
            QProxyStyle::drawComplexControl(control, &rest, painter, widget);
            return;
        }
        if (const auto tool = qstyleoption_cast<const QStyleOptionToolButton *>(option); tool && control == CC_ToolButton) {
            drawToolButton(option, painter);
            QStyleOptionToolButton rest(*tool); // Breeze draws no frame of its own in this state
            rest.state |= State_AutoRaise;
            rest.state &= ~(State_MouseOver | State_Sunken | State_On);
            QProxyStyle::drawComplexControl(control, &rest, painter, widget);
            return;
        }
        if (const auto slider = qstyleoption_cast<const QStyleOptionSlider *>(option); slider && control == CC_Slider) {
            drawSlider(slider, painter, widget);
            return;
        }
        QProxyStyle::drawComplexControl(control, option, painter, widget);
    }

    QSize sizeFromContents(ContentsType type, const QStyleOption *option, const QSize &size, const QWidget *widget) const override
    {
        QSize result = QProxyStyle::sizeFromContents(type, option, size, widget);
        const auto button = qstyleoption_cast<const QStyleOptionButton *>(option);
        if (type == CT_PushButton && button && !button->text.isEmpty()) {
            result.rwidth() += 10; // room for the brackets
        }
        return result;
    }

    using QProxyStyle::polish;
    void polish(QWidget *widget) override
    {
        QProxyStyle::polish(widget);
        if (widget->inherits("KFilePlacesView")) {
            colorTitles(widget);
            widget->installEventFilter(this);
        }
    }

    bool eventFilter(QObject *object, QEvent *event) override
    {
        if (event->type() == QEvent::PaletteChange && object->inherits("KFilePlacesView")) {
            colorTitles(static_cast<QWidget *>(object));
        }
        return QProxyStyle::eventFilter(object, event);
    }

private:
    // The section titles are a mix of WindowText and Window: use the accent for both
    static void colorTitles(QWidget *view)
    {
        const QColor accent = accentColor();
        QPalette palette = view->palette();
        if (palette.color(QPalette::WindowText) != accent || palette.color(QPalette::Window) != accent) {
            palette.setColor(QPalette::WindowText, accent);
            palette.setColor(QPalette::Window, accent);
            view->setPalette(palette);
        }
    }

    // Runs a drawing function in real pixels, so lines stay sharp at any scaling
    template<typename Draw>
    static void inPixels(QPainter *painter, const QRectF &rect, Draw draw)
    {
        const qreal scale = painter->device()->devicePixelRatioF();
        const auto px = [scale](qreal v) { return std::max(1.0, std::round(v * scale)); };
        painter->save();
        const QTransform device = painter->deviceTransform();
        const QRect r = device.mapRect(rect).toRect();
        painter->setWorldTransform(device.inverted() * painter->worldTransform());
        painter->setRenderHint(QPainter::Antialiasing);
        painter->setPen(Qt::NoPen);
        draw(QRectF(r), px);
        painter->restore();
    }

    static QColor faded(QColor color, qreal alpha)
    {
        color.setAlphaF(color.alphaF() * alpha);
        return color;
    }

    // The accent, dimmed when the control is disabled
    static QColor controlColor(const QStyleOption *option)
    {
        return faded(accentColor(), option->state & State_Enabled ? 1.0 : 0.35);
    }

    static void colorText(QStyleOption &option)
    {
        const QColor color = controlColor(&option);
        option.palette.setColor(QPalette::ButtonText, color);
        option.palette.setColor(QPalette::WindowText, color);
    }

    static void drawFrame(QPainter *painter, const QRectF &rect, const QColor &border, qreal radius = 3, const QColor &fill = Qt::transparent)
    {
        inPixels(painter, rect, [&](const QRectF &r, auto px) {
            const qreal line = px(1.6), round = px(radius);
            QPainterPath outer, inner;
            outer.addRoundedRect(r, round, round);
            inner.addRoundedRect(r.adjusted(line, line, -line, -line), std::max(0.0, round - line), std::max(0.0, round - line));
            painter->fillPath(outer, fill);
            painter->fillPath(outer.subtracted(inner), border);
        });
    }

    static qreal fillAlpha(const QStyleOption *option)
    {
        if (!(option->state & State_Enabled)) {
            return 0;
        }
        return option->state & (State_Sunken | State_On) ? 0.34 : option->state & State_MouseOver ? 0.16 : 0.0;
    }

    static bool hasRoomForBrackets(const QStyleOptionButton *button)
    {
        if (button->text.isEmpty()) {
            return false;
        }
        int contents = button->fontMetrics.size(Qt::TextShowMnemonic, button->text).width();
        if (!button->icon.isNull()) {
            contents += button->iconSize.width() + 4;
        }
        return button->rect.width() >= std::max(48, contents + 24);
    }

    static void drawButton(const QStyleOption *option, QPainter *painter)
    {
        const auto button = qstyleoption_cast<const QStyleOptionButton *>(option);
        const qreal alpha = fillAlpha(option);
        if (button && button->features & QStyleOptionButton::Flat && alpha == 0 && !(option->state & State_HasFocus)) {
            return;
        }
        const QColor color = controlColor(option);
        const bool marked = button && (option->state & State_HasFocus || button->features & QStyleOptionButton::DefaultButton);
        drawFrame(painter, QRectF(option->rect).adjusted(1, 1, -1, -1), color, 3, faded(accentColor(), alpha == 0 && marked ? 0.1 : alpha));
        if (button && hasRoomForBrackets(button) && !(button->features & QStyleOptionButton::HasMenu)) {
            inPixels(painter, QRectF(option->rect).adjusted(1, 1, -1, -1), [&](const QRectF &r, auto px) {
                painter->setRenderHint(QPainter::Antialiasing, false);
                const int t = int(px(1.2)), hook = int(px(3.5)), x = int(px(5));
                const int height = std::min(int(r.height()) - 2 * int(px(6)), int(px(16)));
                const int top = int(r.top()) + (int(r.height()) - height) / 2;
                for (const bool left : {true, false}) {
                    const int bar = left ? int(r.left()) + x : int(r.left() + r.width()) - x - t;
                    const int cap = left ? bar + t : bar + t - hook; // the bar covers the rest, so nothing overlaps
                    painter->fillRect(bar, top, t, height, color);
                    painter->fillRect(cap, top, hook - t, t, color);
                    painter->fillRect(cap, top + height - t, hook - t, t, color);
                }
            });
        }
    }

    static void drawToolButton(const QStyleOption *option, QPainter *painter)
    {
        const qreal alpha = fillAlpha(option);
        if (option->state & State_AutoRaise && alpha == 0) {
            return;
        }
        drawFrame(painter, QRectF(option->rect).adjusted(1, 1, -1, -1), controlColor(option), 3, faded(accentColor(), alpha));
    }

    static void drawField(const QStyleOption *option, QPainter *painter)
    {
        const bool active = option->state & (State_HasFocus | State_MouseOver);
        drawFrame(painter, QRectF(option->rect).adjusted(1, 1, -1, -1), faded(controlColor(option), active ? 1.0 : 0.6), 3,
                  faded(option->palette.color(QPalette::Base), 0.5));
    }

    static void drawIndicator(const QStyleOption *option, QPainter *painter, bool round)
    {
        const qreal size = std::min(option->rect.width(), option->rect.height()) - 2;
        QRectF rect(0, 0, size, size);
        rect.moveCenter(QRectF(option->rect).center());
        const QColor color = controlColor(option);
        drawFrame(painter, rect, color, round ? size / 2 : 2, faded(accentColor(), option->state & State_MouseOver ? 0.16 : 0.0));
        if (option->state & (State_On | State_NoChange)) {
            inPixels(painter, rect, [&](const QRectF &r, auto px) {
                const qreal gap = px(4);
                QRectF mark = r.adjusted(gap, gap, -gap, -gap);
                if (option->state & State_NoChange) {
                    const qreal cut = std::floor((mark.height() - px(2.4)) / 2);
                    mark.adjust(0, cut, 0, -cut);
                }
                painter->setBrush(color);
                const qreal corner = round ? mark.width() / 2 : px(1);
                painter->drawRoundedRect(mark, corner, corner);
            });
        }
    }

    // The segments of the panel meters: lit up to 'value' (0 to 1), dim after it
    static void drawSegments(QPainter *painter, const QRectF &rect, bool horizontal, bool reverse, qreal value, const QColor &color)
    {
        inPixels(painter, rect, [&](const QRectF &r, auto px) {
            painter->setRenderHint(QPainter::Antialiasing, false);
            const int cell = int(px(4)), step = cell + int(px(1));
            const int length = int(horizontal ? r.width() : r.height());
            const int lit = int(std::round(std::clamp(value, 0.0, 1.0) * length));
            for (int from = 0; from < length; from += step) {
                const int to = std::min(from + cell, length), split = std::clamp(lit, from, to);
                const auto part = [&](int a, int b, const QColor &c) {
                    if (b <= a) {
                        return;
                    }
                    const int start = reverse ? length - b : a;
                    painter->fillRect(horizontal ? QRect(int(r.left()) + start, int(r.top()), b - a, int(r.height()))
                                                 : QRect(int(r.left()), int(r.top()) + start, int(r.width()), b - a), c);
                };
                part(from, split, color);
                part(split, to, faded(color, 0.25));
            }
        });
    }

    void drawSlider(const QStyleOptionSlider *slider, QPainter *painter, const QWidget *widget) const
    {
        if (slider->tickPosition != QSlider::NoTicks && slider->subControls & SC_SliderTickmarks) {
            QStyleOptionSlider ticks(*slider);
            ticks.subControls = SC_SliderTickmarks;
            QProxyStyle::drawComplexControl(CC_Slider, &ticks, painter, widget);
        }
        const QColor color = controlColor(slider);
        const bool horizontal = slider->orientation == Qt::Horizontal;
        const QRectF handle = proxy()->subControlRect(CC_Slider, slider, SC_SliderHandle, widget);
        if (slider->subControls & SC_SliderGroove) {
            QRectF groove = proxy()->subControlRect(CC_Slider, slider, SC_SliderGroove, widget);
            const qreal thickness = 8;
            groove = horizontal ? QRectF(groove.left(), handle.center().y() - thickness / 2, groove.width(), thickness)
                                : QRectF(handle.center().x() - thickness / 2, groove.top(), thickness, groove.height());
            const qreal pos = horizontal ? (handle.center().x() - groove.left()) / groove.width() : (handle.center().y() - groove.top()) / groove.height();
            // upsideDown: the smallest value is at the right or bottom end
            const bool reverse = slider->upsideDown;
            drawSegments(painter, groove, horizontal, reverse, reverse ? 1 - pos : pos, color);
        }
        if (slider->subControls & SC_SliderHandle) {
            const bool active = slider->state & State_Enabled && (slider->state & State_Sunken || (slider->state & State_MouseOver && slider->activeSubControls & SC_SliderHandle));
            QRectF brick(0, 0, horizontal ? 10 : 18, horizontal ? 18 : 10);
            brick.moveCenter(handle.center());
            QColor base = slider->palette.color(QPalette::Window);
            base.setAlphaF(1);
            drawFrame(painter, brick, active ? accentColor() : slider->state & State_Enabled ? accentColor() : accentColor().darker(200), 3, base);
            if (active) {
                drawFrame(painter, brick, Qt::transparent, 3, faded(accentColor(), 0.5));
            }
        }
    }

    void drawProgress(const QStyleOptionProgressBar *bar, QPainter *painter, const QWidget *widget) const
    {
        const bool horizontal = bar->state & State_Horizontal;
        QRectF groove = subElementRect(SE_ProgressBarGroove, bar, widget);
        const qreal thickness = std::min(8.0, horizontal ? groove.height() : groove.width());
        groove = horizontal ? QRectF(groove.left(), groove.center().y() - thickness / 2, groove.width(), thickness)
                            : QRectF(groove.center().x() - thickness / 2, groove.top(), thickness, groove.height());
        bool reverse = horizontal ? bar->direction == Qt::RightToLeft : true;
        reverse ^= bar->invertedAppearance;
        const qreal value = (qreal(bar->progress) - bar->minimum) / (qreal(bar->maximum) - bar->minimum);
        drawSegments(painter, groove, horizontal, reverse, value, controlColor(bar));
        if (bar->textVisible) {
            QStyleOptionProgressBar label(*bar);
            label.rect = subElementRect(SE_ProgressBarLabel, bar, widget);
            QProxyStyle::drawControl(CE_ProgressBarLabel, &label, painter, widget);
        }
    }

    static constexpr int Indent = 11; // room for a bracket on each side

    // KDE's accent colour, read again only when the application's palette changes
    static QColor accentColor()
    {
        static qint64 key = -1;
        const QPalette palette = QApplication::palette();
        static QColor color;
        if (key != palette.cacheKey()) {
            key = palette.cacheKey();
            color = QColor(0xf0, 0x8c, 0x1b);
            const QSettings globals(QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
                                        + QStringLiteral("/kdeglobals"), QSettings::IniFormat);
            const QStringList rgb = globals.value(QStringLiteral("Colors:View/DecorationFocus")).toStringList();
            if (rgb.size() >= 3) {
                color = QColor(rgb[0].toInt(), rgb[1].toInt(), rgb[2].toInt());
            }
        }
        return color;
    }

    static void drawBrick(const QStyleOptionViewItem *item, QPainter *painter)
    {
        const QColor accent = accentColor();
        const qreal scale = painter->device()->devicePixelRatioF();
        const auto px = [scale](qreal v) { return std::max(1.0, std::round(v * scale)); };

        // Work in real pixels, so the lines stay sharp at any scaling
        painter->save();
        const QTransform device = painter->deviceTransform();
        const QRect r = device.mapRect(QRectF(item->rect).adjusted(3, 1.5, -3, -1.5)).toRect();
        painter->setWorldTransform(device.inverted() * painter->worldTransform());
        painter->setRenderHint(QPainter::Antialiasing);
        painter->setPen(Qt::NoPen);

        // Only the hovered or selected entry gets a soft background
        if (item->state & (State_Selected | State_MouseOver)) {
            QColor fill = accent;
            fill.setAlphaF(item->state & State_Selected ? 0.34 : 0.16);
            painter->setBrush(fill);
            painter->drawRoundedRect(r, px(3), px(3));
        }

        painter->setRenderHint(QPainter::Antialiasing, false);
        const int t = int(px(1.2)), hook = int(px(3.5)), x = int(px(5)), y = int(px(6));
        const int top = r.top() + y, height = r.height() - 2 * y;
        for (const bool left : {true, false}) {
            const int bar = left ? r.left() + x : r.right() + 1 - x - t;
            const int cap = left ? bar : bar + t - hook;
            painter->fillRect(bar, top, t, height, accent);
            painter->fillRect(cap, top, hook, t, accent);
            painter->fillRect(cap, top + height - t, hook, t, accent);
        }
        painter->restore();

        // KFilePlacesView passes its own local copy of the option and uses it for the icon and text
        // afterwards: narrow it to make room for the brackets, and colour the icon and text.
        // It restores the painter itself.
        painter->translate(Indent, 0);
        auto *own = const_cast<QStyleOptionViewItem *>(item);
        own->rect.setWidth(own->rect.width() - 2 * Indent);
        const QColor plain = own->palette.color(QPalette::Text);
        own->palette.setColor(QPalette::HighlightedText, plain);
        // A selected entry is drawn with Text instead of HighlightedText once the file list has the focus
        const QColor color = item->state & State_Selected ? plain : accent;
        own->palette.setColor(QPalette::Text, color);
        own->palette.setColor(QPalette::WindowText, color); // used by the icon
    }
};

class BrickByBrickPlugin : public QStylePlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QStyleFactoryInterface_iid FILE "brickbybrick.json")
public:
    QStyle *create(const QString &key) override
    {
        return key.compare(QLatin1String("BrickByBrick"), Qt::CaseInsensitive) == 0 ? new BrickByBrickStyle : nullptr;
    }
};

#include "brickbybrick.moc"
