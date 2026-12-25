import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

class SnCarbonView extends WatchUi.WatchFace {

    private static const CENTER_X = 227;
    private static const CENTER_Y = 227;
    private static const CLOCK_CY = 230;
    private static const HOURS_RIGHT_X = 210;
    private static const MINS_LEFT_X = 244;
    private static const LASER_R = 221;

    private static const ECG_POINTS = [
        [192, 405], [199, 405], [201, 402], [203, 405],
        [206, 408], [209, 387], [212, 413], [214, 405],
        [218, 401], [221, 405], [233, 405], [235, 402],
        [237, 405], [240, 408], [243, 387], [246, 413],
        [248, 405], [252, 401], [255, 405], [262, 405]
    ];

    private var _isSleeping as Boolean = false;

    private var _dialBg as Graphics.BitmapType? = null;
    private var _colonGlow as Graphics.BitmapType? = null;
    private var _iconAlarm as Graphics.BitmapType? = null;
    private var _iconNotif as Graphics.BitmapType? = null;
    private var _iconSteps as Graphics.BitmapType? = null;
    private var _iconHeart as Graphics.BitmapType? = null;
    private var _iconStress as Graphics.BitmapType? = null;

    private var _fontClockActive as Graphics.FontType? = null;
    private var _fontClockAod as Graphics.FontType? = null;
    private var _fontUi as Graphics.FontType? = null;
    private var _fontUiAod as Graphics.FontType? = null;
    private var _buildTag as String = "";

    private var _weatherRenderer as WeatherRenderer;

    function initialize() {
        WatchFace.initialize();
        _weatherRenderer = new WeatherRenderer();
    }

    function onLayout(dc as Dc) as Void {
        loadResources();
    }

    function onShow() as Void {
        loadResources();
    }

    function onHide() as Void {
    }

    function onEnterSleep() as Void {
        _isSleeping = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _isSleeping = false;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        if (System has :getDisplayMode) {
            var mode = System.getDisplayMode();
            if (mode == System.DISPLAY_MODE_OFF) {
                resetOpaqueColor(dc, 0x000000);
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
                dc.clear();
                return;
            }
            if (_isSleeping || mode == System.DISPLAY_MODE_LOW_POWER) {
                var aodData = DataProvider.readWatchData();
                drawAod(dc, aodData);
                return;
            }
        } else if (_isSleeping) {
            var aodData = DataProvider.readWatchData();
            drawAod(dc, aodData);
            return;
        }

        var data = DataProvider.readWatchData();
        drawActive(dc, data);
    }

    private function loadResources() as Void {
        if (_dialBg == null) {
            _dialBg = WatchUi.loadResource(Rez.Drawables.DialBg) as Graphics.BitmapType;
        }
        if (_colonGlow == null) {
            _colonGlow = WatchUi.loadResource(Rez.Drawables.ColonGlow) as Graphics.BitmapType;
        }
        if (_iconAlarm == null) {
            _iconAlarm = WatchUi.loadResource(Rez.Drawables.IconAlarm) as Graphics.BitmapType;
        }
        if (_iconNotif == null) {
            _iconNotif = WatchUi.loadResource(Rez.Drawables.IconNotif) as Graphics.BitmapType;
        }
        if (_iconSteps == null) {
            _iconSteps = WatchUi.loadResource(Rez.Drawables.IconSteps) as Graphics.BitmapType;
        }
        if (_iconHeart == null) {
            _iconHeart = WatchUi.loadResource(Rez.Drawables.IconHeart) as Graphics.BitmapType;
        }
        if (_iconStress == null) {
            _iconStress = WatchUi.loadResource(Rez.Drawables.IconStress) as Graphics.BitmapType;
        }
        if (_fontClockActive == null) {
            _fontClockActive = WatchUi.loadResource(Rez.Fonts.ClockActive) as Graphics.FontType;
        }
        if (_fontClockAod == null) {
            _fontClockAod = WatchUi.loadResource(Rez.Fonts.ClockAod) as Graphics.FontType;
        }
        if (_fontUi == null) {
            _fontUi = WatchUi.loadResource(Rez.Fonts.UiText) as Graphics.FontType;
        }
        if (_fontUiAod == null) {
            _fontUiAod = WatchUi.loadResource(Rez.Fonts.UiTextAod) as Graphics.FontType;
        }
        if (_buildTag.length() == 0) {
            var tagRes = WatchUi.loadResource(Rez.Strings.BuildTag);
            if (tagRes != null && tagRes instanceof String) {
                _buildTag = tagRes;
            }
        }
    }

    private function drawActive(dc as Dc, data as WatchData) as Void {
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        resetOpaqueColor(dc, 0x000000);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        if (_dialBg != null) {
            var bg = _dialBg as Graphics.BitmapType;
            var bgX = (dc.getWidth() - bg.getWidth()) / 2;
            var bgY = (dc.getHeight() - bg.getHeight()) / 2;
            dc.drawBitmap(bgX, bgY, bg);
        }

        drawTopLeftStatus(dc, data);
        drawTopRightBattery(dc, data);
        drawCenterClockActive(dc, data);
        drawMiddleBar(dc, data);
        drawBottomSteps(dc, data);
        drawBottomHeartRate(dc, data);
        drawBottomStress(dc, data);
        drawBetaBadge(dc);
        drawPerimeterLaser(dc, data.sec);

        resetOpaqueColor(dc, 0xFFFFFF);
        dc.setPenWidth(1);
    }

    private function drawAod(dc as Dc, data as WatchData) as Void {
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(false);
        }
        resetOpaqueColor(dc, 0x000000);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setPenWidth(1);

        var shift = DataProvider.computeAodShift(data.min);
        var dx = shift[0];
        var dy = shift[1];
        var isEven = (data.min % 2 == 0);
        var clockCy = (isEven ? 158 : 294) + dy;
        var dateY = (isEven ? 216 : 352) + dy;

        var clockFont = (_fontClockAod != null) ? (_fontClockAod as Graphics.FontType) : Graphics.FONT_NUMBER_THAI_HOT;
        var uiFont = (_fontUiAod != null) ? (_fontUiAod as Graphics.FontType) : Graphics.FONT_XTINY;

        resetOpaqueColor(dc, 0x5C5C5C);
        dc.drawText(
            HOURS_RIGHT_X + dx,
            clockCy,
            clockFont,
            data.hoursText,
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER
        );
        dc.drawText(
            MINS_LEFT_X + dx,
            clockCy,
            clockFont,
            data.minsText,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
        );

        // Dim thin 1px outlined colon squares matching AOD digits
        resetOpaqueColor(dc, 0x5C5C5C);
        dc.drawRectangle(CENTER_X + dx - 5, (clockCy - 22) - 5, 10, 11);
        dc.drawRectangle(CENTER_X + dx - 5, (clockCy + 22) - 5, 10, 11);

        // Even/odd alternation guarantees zero pixel overlap across consecutive minutes
        resetOpaqueColor(dc, 0x484848);
        dc.drawText(
            CENTER_X + dx,
            dateY,
            uiFont,
            data.dateText,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    private function drawTopLeftStatus(dc as Dc, data as WatchData) as Void {
        var uiFont = (_fontUi != null) ? (_fontUi as Graphics.FontType) : Graphics.FONT_XTINY;

        // Alarms row (cy = 114)
        if (_iconAlarm != null) {
            var bmpAlarm = _iconAlarm as Graphics.BitmapType;
            dc.drawBitmap(86 - (bmpAlarm.getWidth() / 2), 116 - (bmpAlarm.getHeight() / 2), bmpAlarm);
        }
        resetOpaqueColor(dc, (data.alarmCount > 0) ? 0xE6EAEF : 0x7A808C);
        dc.drawText(
            104,
            114,
            uiFont,
            data.alarmCount.toString(),
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
        );

        // Notifications row (cy = 144)
        if (_iconNotif != null) {
            var bmpNotif = _iconNotif as Graphics.BitmapType;
            dc.drawBitmap(86 - (bmpNotif.getWidth() / 2), 146 - (bmpNotif.getHeight() / 2), bmpNotif);
        }
        resetOpaqueColor(dc, (data.notificationCount > 0) ? 0xE6EAEF : 0x7A808C);
        dc.drawText(
            104,
            144,
            uiFont,
            data.notificationCount.toString(),
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    private function drawTopRightBattery(dc as Dc, data as WatchData) as Void {
        var uiFont = (_fontUi != null) ? (_fontUi as Graphics.FontType) : Graphics.FONT_XTINY;

        var bx = 340;
        var by = 108;
        var bw = 28;
        var bh = 15;

        resetOpaqueColor(dc, 0xCBD2DC);
        dc.setPenWidth(2);
        dc.drawRoundedRectangle(bx, by, bw, bh, 2);
        dc.setPenWidth(1);
        dc.fillRectangle(bx + bw, 112, 3, 7);

        var fillColor = 0xE6EAEF;
        if (data.batteryPct <= 20) {
            fillColor = 0xFF2A2A;
        } else if (data.batteryPct <= 50) {
            fillColor = 0xF59E0B;
        }

        var displayLevel = data.batteryPct.toFloat();
        if (data.isCharging) {
            var frame = data.sec % 4;
            if (data.batteryPct < 90) {
                displayLevel = data.batteryPct.toFloat() + ((100.0 - data.batteryPct.toFloat()) * frame / 3.0);
            } else {
                displayLevel = 25.0 * (frame + 1);
            }
        }

        var maxInnerW = bw - 6;
        var innerW = Math.round((maxInnerW * displayLevel) / 100.0).toNumber();
        if (innerW > maxInnerW) {
            innerW = maxInnerW;
        }
        if (innerW > 0) {
            resetOpaqueColor(dc, fillColor);
            dc.fillRectangle(bx + 3, by + 3, innerW, bh - 6);
        }

        if (data.isCharging) {
            drawChargingBolt(dc, bx + (bw / 2), 115);
        }

        resetOpaqueColor(dc, (data.batteryPct <= 20) ? 0xFF3B30 : 0xFFFFFF);
        dc.drawText(
            355,
            144,
            uiFont,
            data.batteryPct.toString() + "%",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    private function drawChargingBolt(dc as Dc, cx as Number, cy as Number) as Void {
        resetOpaqueColor(dc, 0x000000);
        dc.setPenWidth(3);
        dc.drawLine(cx + 2, cy - 5, cx - 2, cy);
        dc.drawLine(cx - 2, cy, cx + 2, cy);
        dc.drawLine(cx + 2, cy, cx - 2, cy + 5);

        resetOpaqueColor(dc, 0xFFFFFF);
        dc.setPenWidth(2);
        dc.drawLine(cx + 2, cy - 5, cx - 2, cy);
        dc.drawLine(cx - 2, cy, cx + 2, cy);
        dc.drawLine(cx + 2, cy, cx - 2, cy + 5);
        dc.setPenWidth(1);
    }

    private function drawCenterClockActive(dc as Dc, data as WatchData) as Void {
        var clockFont = (_fontClockActive != null) ? (_fontClockActive as Graphics.FontType) : Graphics.FONT_NUMBER_THAI_HOT;

        // Subtle dark drop shadow behind digits for 3D depth over metallic SN logo
        resetOpaqueColor(dc, 0x050507);
        dc.drawText(
            HOURS_RIGHT_X + 2,
            CLOCK_CY + 3,
            clockFont,
            data.hoursText,
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER
        );
        dc.drawText(
            MINS_LEFT_X + 2,
            CLOCK_CY + 3,
            clockFont,
            data.minsText,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
        );

        resetOpaqueColor(dc, 0xFFFFFF);
        dc.drawText(
            HOURS_RIGHT_X,
            CLOCK_CY,
            clockFont,
            data.hoursText,
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER
        );
        dc.drawText(
            MINS_LEFT_X,
            CLOCK_CY,
            clockFont,
            data.minsText,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
        );

        // Crisp white colon squares with matching (+2, +3) drop shadow like the digits
        var dotW = 14;
        var dotH = 14;
        var dotX = CENTER_X - (dotW / 2);
        var topY = (CLOCK_CY - 24) - (dotH / 2);
        var botY = (CLOCK_CY + 24) - (dotH / 2);

        resetOpaqueColor(dc, 0x050507);
        dc.fillRoundedRectangle(dotX + 2, topY + 3, dotW, dotH, 3);
        dc.fillRoundedRectangle(dotX + 2, botY + 3, dotW, dotH, 3);

        resetOpaqueColor(dc, 0xFFFFFF);
        dc.fillRoundedRectangle(dotX, topY, dotW, dotH, 3);
        dc.fillRoundedRectangle(dotX, botY, dotW, dotH, 3);
    }

    private function drawMiddleBar(dc as Dc, data as WatchData) as Void {
        var uiFont = (_fontUi != null) ? (_fontUi as Graphics.FontType) : Graphics.FONT_XTINY;

        resetOpaqueColor(dc, 0xF0F2F5);
        dc.drawText(
            146,
            320,
            uiFont,
            data.dateText,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );

        _weatherRenderer.draw(dc, 270, 321, data.weatherCondition);

        resetOpaqueColor(dc, 0xF0F2F5);
        dc.drawText(
            294,
            320,
            uiFont,
            data.tempText,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    private function drawBottomSteps(dc as Dc, data as WatchData) as Void {
        var uiFont = (_fontUi != null) ? (_fontUi as Graphics.FontType) : Graphics.FONT_XTINY;
        var iconW = (_iconSteps != null) ? (_iconSteps as Graphics.BitmapType).getWidth() : 16;
        var iconH = (_iconSteps != null) ? (_iconSteps as Graphics.BitmapType).getHeight() : 16;
        var gap = 2;
        var textW = dc.getTextWidthInPixels(data.stepsText, uiFont);
        var totalW = iconW + gap + textW;
        var startX = 130 - (totalW / 2);
        if (startX + totalW > 166) {
            startX = 166 - totalW;
        }
        if (startX < 74) {
            startX = 74;
        }

        if (_iconSteps != null) {
            dc.drawBitmap(startX, 370 - (iconH / 2), _iconSteps as Graphics.BitmapType);
        }

        resetOpaqueColor(dc, 0xFFFFFF);
        dc.drawText(
            startX + iconW + gap,
            368,
            uiFont,
            data.stepsText,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
        );

        var rawRatio = data.steps.toFloat() / data.stepGoal.toFloat();
        if (rawRatio < 0.0) {
            rawRatio = 0.0;
        }
        var pct = Math.round(rawRatio * 100.0).toNumber();
        var clampedRatio = (rawRatio > 1.0) ? 1.0 : rawRatio;

        // Horizontal progress bar inside bottom-left card with clean margins (x = 112..164, y = 388..394)
        var barX = 112;
        var barY = 388;
        var barW = 52;
        var barH = 6;

        // Recessed dark track + subtle metallic border
        setFillTool(dc, 0xFF1A1E26);
        dc.fillRoundedRectangle(barX, barY, barW, barH, 3);
        setStrokeTool(dc, 0xFF424A58);
        dc.setPenWidth(1);
        dc.drawRoundedRectangle(barX, barY, barW, barH, 3);

        var fillW = Math.round(barW.toFloat() * clampedRatio).toNumber();
        if (fillW > 0) {
            if (fillW < 4) {
                fillW = 4;
            }
            if (fillW > barW) {
                fillW = barW;
            }
            var barColor = (pct >= 100) ? 0xFFF8FAFC : 0xFFE61A1A;
            setFillTool(dc, barColor);
            dc.fillRoundedRectangle(barX, barY, fillW, barH, 3);

            // Subtle laser-style highlight on progress tip
            if (pct < 100) {
                var tipX = barX + fillW - 1;
                var tipY = barY + (barH / 2);
                setFillTool(dc, 0x55FF2A2A);
                dc.fillCircle(tipX, tipY, 4);
                setFillTool(dc, 0xFFFFE6E6);
                dc.fillCircle(tipX, tipY, 2);
            }
        }

        resetOpaqueColor(dc, 0xFFFFFF);
        dc.setPenWidth(1);
    }

    private function drawBottomHeartRate(dc as Dc, data as WatchData) as Void {
        var uiFont = (_fontUi != null) ? (_fontUi as Graphics.FontType) : Graphics.FONT_XTINY;
        var hasHr = (data.heartRate != null);
        var hrText = hasHr ? (data.heartRate as Number).toString() : "--";

        var iconW = (_iconHeart != null) ? (_iconHeart as Graphics.BitmapType).getWidth() : 16;
        var iconH = (_iconHeart != null) ? (_iconHeart as Graphics.BitmapType).getHeight() : 14;
        var gap = 5;
        var textW = dc.getTextWidthInPixels(hrText, uiFont);
        var totalW = iconW + gap + textW;
        var startX = CENTER_X - (totalW / 2);

        if (_iconHeart != null) {
            dc.drawBitmap(startX, 370 - (iconH / 2), _iconHeart as Graphics.BitmapType);
        }

        resetOpaqueColor(dc, hasHr ? 0xFFFFFF : 0x7A808C);
        dc.drawText(
            startX + iconW + gap,
            368,
            uiFont,
            hrText,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
        );

        // ECG Waveform across x = 192..262, baseline y = 405
        if (!hasHr) {
            setStrokeTool(dc, 0xFF4A2024);
            dc.setPenWidth(1);
            dc.drawLine(192, 405, 262, 405);
            resetOpaqueColor(dc, 0xFFFFFF);
            return;
        }

        var nPts = ECG_POINTS.size();
        setStrokeTool(dc, 0x66FF1A1A);
        dc.setPenWidth(3);
        for (var i = 0; i < nPts - 1; i++) {
            var p1 = ECG_POINTS[i] as Array<Number>;
            var p2 = ECG_POINTS[i + 1] as Array<Number>;
            dc.drawLine(p1[0], p1[1], p2[0], p2[1]);
        }

        setStrokeTool(dc, 0xFFFF3838);
        dc.setPenWidth(1);
        for (var i = 0; i < nPts - 1; i++) {
            var p1 = ECG_POINTS[i] as Array<Number>;
            var p2 = ECG_POINTS[i + 1] as Array<Number>;
            dc.drawLine(p1[0], p1[1], p2[0], p2[1]);
        }

        // Scanning pulse dot advancing left-to-right every second
        var scanX = 198 + (data.sec % 6) * 11;
        var scanY = sampleEcgY(scanX);
        setFillTool(dc, 0x66FF2A2A);
        dc.fillCircle(scanX, scanY, 3);
        setFillTool(dc, 0xFFFFD8D8);
        dc.fillCircle(scanX, scanY, 1);

        resetOpaqueColor(dc, 0xFFFFFF);
        dc.setPenWidth(1);
    }

    private function sampleEcgY(x as Number) as Number {
        var nPts = ECG_POINTS.size();
        for (var i = 0; i < nPts - 1; i++) {
            var p1 = ECG_POINTS[i] as Array<Number>;
            var p2 = ECG_POINTS[i + 1] as Array<Number>;
            if (x >= p1[0] && x <= p2[0]) {
                var dx = p2[0] - p1[0];
                if (dx == 0) {
                    return p1[1];
                }
                var t = (x - p1[0]).toFloat() / dx.toFloat();
                return Math.round(p1[1] + (p2[1] - p1[1]) * t).toNumber();
            }
        }
        return 405;
    }

    private function drawBottomStress(dc as Dc, data as WatchData) as Void {
        var uiFont = (_fontUi != null) ? (_fontUi as Graphics.FontType) : Graphics.FONT_XTINY;
        var hasStress = (data.stress != null);
        var stressVal = hasStress ? (data.stress as Number) : 0;
        var stressText = hasStress ? stressVal.toString() : "--";

        var iconW = (_iconStress != null) ? (_iconStress as Graphics.BitmapType).getWidth() : 16;
        var iconH = (_iconStress != null) ? (_iconStress as Graphics.BitmapType).getHeight() : 16;
        var gap = 3;
        var textW = dc.getTextWidthInPixels(stressText, uiFont);
        var totalW = iconW + gap + textW;
        var startX = 318 - (totalW / 2);
        if (startX < 280) {
            startX = 280;
        }
        if (startX + totalW > 356) {
            startX = 356 - totalW;
        }

        if (_iconStress != null) {
            dc.drawBitmap(startX, 370 - (iconH / 2), _iconStress as Graphics.BitmapType);
        }

        resetOpaqueColor(dc, hasStress ? 0xFFFFFF : 0x7A808C);
        dc.drawText(
            startX + iconW + gap,
            368,
            uiFont,
            stressText,
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
        );

        // 10 crisp horizontal-row LED segments (each = 10% stress), symmetrical margins inside bottom-right card
        // x = 290..338 (w=48), y = 387..395 (h=8) -> 10px from left border, 14px+ from curved bezel
        var nSegs = 10;
        var segW = 3;
        var segGap = 2;
        var segH = 8;
        var baseX = 290;
        var baseY = 387;
        var litCount = 0;
        if (hasStress && stressVal > 0) {
            litCount = Math.round((stressVal.toFloat() / 100.0) * nSegs.toFloat()).toNumber();
            if (litCount < 1) {
                litCount = 1;
            } else if (litCount > nSegs) {
                litCount = nSegs;
            }
        }

        for (var i = 0; i < nSegs; i++) {
            var sx = baseX + i * (segW + segGap);
            if (hasStress && i < litCount) {
                if (i == litCount - 1) {
                    // Glowing crimson active segment
                    setFillTool(dc, 0x55FF1A1A);
                    dc.fillRoundedRectangle(sx - 1, baseY - 1, segW + 2, segH + 2, 2);
                    setFillTool(dc, 0xFFFF2E2E);
                    dc.fillRoundedRectangle(sx, baseY, segW, segH, 1);
                } else {
                    // Crisp illuminated silver segment
                    setFillTool(dc, 0xFFD8E0EC);
                    dc.fillRoundedRectangle(sx, baseY, segW, segH, 1);
                }
            } else {
                // Dim recessed inactive segment
                setFillTool(dc, 0xFF282E3A);
                dc.fillRoundedRectangle(sx, baseY, segW, segH, 1);
            }
        }

        resetOpaqueColor(dc, 0xFFFFFF);
        dc.setPenWidth(1);
    }

    private function drawBetaBadge(dc as Dc) as Void {
        if (_buildTag.length() == 0) {
            return;
        }
        var uiFont = (_fontUi != null) ? (_fontUi as Graphics.FontType) : Graphics.FONT_XTINY;
        var textW = dc.getTextWidthInPixels(_buildTag, uiFont);
        var badgeW = textW + 14;
        var badgeX = CENTER_X - (badgeW / 2);
        setFillTool(dc, 0xCC991414);
        dc.fillRoundedRectangle(badgeX, 29, badgeW, 20, 4);
        setStrokeTool(dc, 0xFFFF3B30);
        dc.setPenWidth(1);
        dc.drawRoundedRectangle(badgeX, 29, badgeW, 20, 4);
        resetOpaqueColor(dc, 0xFFFFFF);
        dc.drawText(
            CENTER_X,
            39,
            uiFont,
            _buildTag,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    private function drawPerimeterLaser(dc as Dc, sec as Number) as Void {
        var deg = (sec % 60) * 6.0;

        // Smooth 18-segment tapered neon comet trail spanning 24 deg behind laser head
        var totalTrail = 24.0;
        var steps = 18;
        var segDeg = totalTrail / steps.toFloat();

        for (var i = 0; i < steps; i++) {
            // t = 0.0 at tail tip -> 1.0 right at laser head
            var t = (i + 1).toFloat() / steps.toFloat();
            var t2 = t * t;

            var segEnd = deg - (totalTrail - (i + 1) * segDeg);
            var segStart = deg - (totalTrail - i * segDeg) - 0.6; // 0.6 deg overlap removes any seam

            // Outer soft bloom halo along the trail
            var haloAlpha = Math.round(12.0 + 78.0 * t2).toNumber();
            var haloArgb = (haloAlpha << 24) | 0xE60808;
            var haloW = (t > 0.55) ? 6 : ((t > 0.25) ? 5 : 4);
            setStrokeTool(dc, haloArgb);
            dc.setPenWidth(haloW);
            dc.drawArc(
                CENTER_X,
                CENTER_Y,
                LASER_R,
                Graphics.ARC_COUNTER_CLOCKWISE,
                clockDegToCiqDeg(segEnd),
                clockDegToCiqDeg(segStart)
            );

            // Inner core beam smoothly brightening & thickening toward head
            var coreAlpha = Math.round(24.0 + 231.0 * t2).toNumber();
            var rCol = Math.round(170.0 + 85.0 * t).toNumber();
            var gbCol = Math.round(8.0 + 72.0 * (t2 * t)).toNumber();
            var coreArgb = (coreAlpha << 24) | (rCol << 16) | (gbCol << 8) | gbCol;
            var coreW = (t > 0.70) ? 3 : ((t > 0.30) ? 2 : 1);
            setStrokeTool(dc, coreArgb);
            dc.setPenWidth(coreW);
            dc.drawArc(
                CENTER_X,
                CENTER_Y,
                LASER_R,
                Graphics.ARC_COUNTER_CLOCKWISE,
                clockDegToCiqDeg(segEnd),
                clockDegToCiqDeg(segStart)
            );
        }

        // Multi-layer radial bloom laser head at r = 215
        var headPos = pointOnCircleClock(CENTER_X, CENTER_Y, LASER_R.toFloat(), deg);
        setFillTool(dc, 0x26FF1010);
        dc.fillCircle(headPos[0], headPos[1], 9);
        setFillTool(dc, 0x55FF1A1A);
        dc.fillCircle(headPos[0], headPos[1], 6);
        setFillTool(dc, 0xEEFF2626);
        dc.fillCircle(headPos[0], headPos[1], 4);
        setFillTool(dc, 0xFFFFEFEF);
        dc.fillCircle(headPos[0], headPos[1], 2);

        resetOpaqueColor(dc, 0xFFFFFF);
        dc.setPenWidth(1);
    }

    private function clockDegToCiqDeg(clockDeg as Float) as Float {
        var deg = 90.0 - clockDeg;
        while (deg < 0.0) {
            deg += 360.0;
        }
        while (deg >= 360.0) {
            deg -= 360.0;
        }
        return deg;
    }

    private function pointOnCircleClock(cx as Number, cy as Number, r as Float, clockDeg as Float) as [Number, Number] {
        var rad = Math.toRadians(clockDeg);
        var x = Math.round(cx + r * Math.sin(rad)).toNumber();
        var y = Math.round(cy - r * Math.cos(rad)).toNumber();
        return [x, y];
    }

    private function setFillTool(dc as Dc, argb as Number) as Void {
        if (dc has :setFill) {
            dc.setFill(argb);
        } else {
            dc.setColor(argb & 0x00FFFFFF, Graphics.COLOR_TRANSPARENT);
        }
    }

    private function setStrokeTool(dc as Dc, argb as Number) as Void {
        if (dc has :setStroke) {
            dc.setStroke(argb);
        } else {
            dc.setColor(argb & 0x00FFFFFF, Graphics.COLOR_TRANSPARENT);
        }
    }

    private function resetOpaqueColor(dc as Dc, rgb as Number) as Void {
        var cleanRgb = rgb & 0x00FFFFFF;
        // Avoid 0xFFFFFFFF (-1 == Graphics.COLOR_TRANSPARENT) in 32-bit ARGB setFill/setStroke
        var argb = (cleanRgb == 0x00FFFFFF) ? 0xFFFEFEFE : (0xFF000000 | cleanRgb);
        if (dc has :setFill) {
            dc.setFill(argb);
        }
        if (dc has :setStroke) {
            dc.setStroke(argb);
        }
        dc.setColor(cleanRgb, Graphics.COLOR_TRANSPARENT);
    }

}
