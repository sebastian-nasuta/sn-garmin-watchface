import Toybox.Lang;
import Toybox.Test;
import Toybox.Weather;

module SnCarbonTests {

    function absNum(v as Number) as Number {
        return (v < 0) ? -v : v;
    }

    (:test)
    function testFormatTime24And12Hour(logger as Test.Logger) as Boolean {
        // 24-hour mode
        Test.assertEqualMessage("00:00", DataProvider.formatTime(0, 0, true), "24h midnight");
        Test.assertEqualMessage("09:05", DataProvider.formatTime(9, 5, true), "24h single-digit pad");
        Test.assertEqualMessage("12:00", DataProvider.formatTime(12, 0, true), "24h noon");
        Test.assertEqualMessage("13:45", DataProvider.formatTime(13, 45, true), "24h afternoon");
        Test.assertEqualMessage("23:59", DataProvider.formatTime(23, 59, true), "24h late night");

        // 12-hour mode
        Test.assertEqualMessage("12:00", DataProvider.formatTime(0, 0, false), "12h midnight 0 -> 12");
        Test.assertEqualMessage("01:05", DataProvider.formatTime(1, 5, false), "12h 1am zero-pad");
        Test.assertEqualMessage("12:30", DataProvider.formatTime(12, 30, false), "12h noon 12 -> 12");
        Test.assertEqualMessage("01:15", DataProvider.formatTime(13, 15, false), "12h 13 -> 01");
        Test.assertEqualMessage("10:10", DataProvider.formatTime(22, 10, false), "12h 22 -> 10");
        Test.assertEqualMessage("11:59", DataProvider.formatTime(23, 59, false), "12h 23 -> 11");

        // Wrapping bounds
        Test.assertEqualMessage("23:59", DataProvider.formatTime(-1, -1, true), "Negative wrap");
        return true;
    }

    (:test)
    function testFormatPolishDateAllDaysMonthsAndClamp(logger as Test.Logger) as Boolean {
        // All 7 Polish weekdays (1 = Sunday .. 7 = Saturday)
        Test.assertEqualMessage("NIE 01 STY", DataProvider.formatPolishDate(1, 1, 1), "Sunday + Jan");
        Test.assertEqualMessage("PON 02 LUT", DataProvider.formatPolishDate(2, 2, 2), "Monday + Feb");
        Test.assertEqualMessage("WTO 03 MAR", DataProvider.formatPolishDate(3, 3, 3), "Tuesday + Mar");
        Test.assertEqualMessage("ŚRO 09 GRU", DataProvider.formatPolishDate(4, 9, 12), "Wednesday 09 Dec");
        Test.assertEqualMessage("CZW 10 KWI", DataProvider.formatPolishDate(5, 10, 4), "Thursday + Apr");
        Test.assertEqualMessage("PIĄ 15 PAŹ", DataProvider.formatPolishDate(6, 15, 10), "Friday + Oct PAŹ");
        Test.assertEqualMessage("SOB 31 MAJ", DataProvider.formatPolishDate(7, 31, 5), "Saturday + May");

        // Remaining months
        Test.assertEqualMessage("PON 05 CZE", DataProvider.formatPolishDate(2, 5, 6), "June");
        Test.assertEqualMessage("WTO 06 LIP", DataProvider.formatPolishDate(3, 6, 7), "July");
        Test.assertEqualMessage("ŚRO 07 SIE", DataProvider.formatPolishDate(4, 7, 8), "August");
        Test.assertEqualMessage("CZW 08 WRZ", DataProvider.formatPolishDate(5, 8, 9), "September");
        Test.assertEqualMessage("PIĄ 11 LIS", DataProvider.formatPolishDate(6, 11, 11), "November");

        // Out-of-range clamping
        Test.assertEqualMessage("NIE 01 STY", DataProvider.formatPolishDate(0, 0, 0), "Lower clamp");
        Test.assertEqualMessage("NIE 01 STY", DataProvider.formatPolishDate(-5, -3, -2), "Negative clamp");
        Test.assertEqualMessage("SOB 31 GRU", DataProvider.formatPolishDate(99, 99, 99), "Upper clamp");
        return true;
    }

    (:test)
    function testFormatStepsGroupingAndClamp(logger as Test.Logger) as Boolean {
        Test.assertEqualMessage("0", DataProvider.formatSteps(0), "Zero steps");
        Test.assertEqualMessage("0", DataProvider.formatSteps(-125), "Negative steps clamp to 0");
        Test.assertEqualMessage("850", DataProvider.formatSteps(850), "Three-digit steps");
        Test.assertEqualMessage("999", DataProvider.formatSteps(999), "999 boundary");
        Test.assertEqualMessage("1 000", DataProvider.formatSteps(1000), "1000 space grouping");
        Test.assertEqualMessage("8 450", DataProvider.formatSteps(8450), "8450 reference value");
        Test.assertEqualMessage("10 005", DataProvider.formatSteps(10005), "Zero-padded lower group");
        Test.assertEqualMessage("12 345", DataProvider.formatSteps(12345), "Five-digit steps");
        Test.assertEqualMessage("1 000 000", DataProvider.formatSteps(1000000), "Million steps");
        return true;
    }

    (:test)
    function testFormatTemperatureCelsiusFahrenheitAndNull(logger as Test.Logger) as Boolean {
        // Null handling
        Test.assertEqualMessage("--°C", DataProvider.formatTemperature(null, false), "Null Celsius");
        Test.assertEqualMessage("--°F", DataProvider.formatTemperature(null, true), "Null Fahrenheit");

        // Metric (Celsius)
        Test.assertEqualMessage("0°C", DataProvider.formatTemperature(0, false), "0 C");
        Test.assertEqualMessage("16°C", DataProvider.formatTemperature(16, false), "16 C");
        Test.assertEqualMessage("-5°C", DataProvider.formatTemperature(-5, false), "Negative -5 C");
        Test.assertEqualMessage("16°C", DataProvider.formatTemperature(15.6f, false), "Float round up C");
        Test.assertEqualMessage("15°C", DataProvider.formatTemperature(15.4f, false), "Float round down C");

        // Statute (Fahrenheit)
        Test.assertEqualMessage("32°F", DataProvider.formatTemperature(0, true), "0 C -> 32 F");
        Test.assertEqualMessage("61°F", DataProvider.formatTemperature(16, true), "16 C -> 61 F");
        Test.assertEqualMessage("14°F", DataProvider.formatTemperature(-10, true), "-10 C -> 14 F");
        Test.assertEqualMessage("61°F", DataProvider.formatTemperature(16.2f, true), "16.2 C -> 61 F");
        return true;
    }

    (:test)
    function testComputeAodShiftNonOverlapInvariant(logger as Test.Logger) as Boolean {
        for (var m = 0; m < 60; m++) {
            var s1 = DataProvider.computeAodShift(m);
            var s2 = DataProvider.computeAodShift((m + 1) % 60);
            var s3 = DataProvider.computeAodShift((m + 2) % 60);

            var dx1 = s1[0];
            var dy1 = s1[1];
            var dx2 = s2[0];
            var dy2 = s2[1];
            var dx3 = s3[0];
            var dy3 = s3[1];

            // Coordinates must remain within [-10, 10] in 5px grid steps
            Test.assertMessage(dx1 >= -10 && dx1 <= 10 && (dx1 % 5) == 0, "dx1 grid bound");
            Test.assertMessage(dy1 >= -10 && dy1 <= 10 && (dy1 % 5) == 0, "dy1 grid bound");

            // Consecutive transition m -> (m + 1) % 60 (including 59 -> 0) must have |dx2-dx1| >= 10 AND |dy2-dy1| >= 5
            var ddx = absNum(dx2 - dx1);
            var ddy = absNum(dy2 - dy1);
            Test.assertMessage(
                ddx >= 10 && ddy >= 5,
                Lang.format("Consecutive shift failed at m=$1$: ($2$,$3$)->($4$,$5$)", [m, dx1, dy1, dx2, dy2])
            );

            // Two-minute span m -> (m + 2) % 60 must be distinct [dx, dy]
            Test.assertMessage(
                dx3 != dx1 || dy3 != dy1,
                Lang.format("2-minute shift collision at m=$1$", [m])
            );
        }
        return true;
    }

    (:test)
    function testWeatherClassifierAndDataSnapshotSmoke(logger as Test.Logger) as Boolean {
        Test.assertEqualMessage(WeatherRenderer.CAT_CLEAR, WeatherRenderer.classifyCondition(Weather.CONDITION_CLEAR), "Clear");
        Test.assertEqualMessage(WeatherRenderer.CAT_PARTLY_CLOUDY, WeatherRenderer.classifyCondition(Weather.CONDITION_PARTLY_CLOUDY), "Partly cloudy");
        Test.assertEqualMessage(WeatherRenderer.CAT_CLOUDY, WeatherRenderer.classifyCondition(Weather.CONDITION_CLOUDY), "Cloudy");
        Test.assertEqualMessage(WeatherRenderer.CAT_RAIN, WeatherRenderer.classifyCondition(Weather.CONDITION_RAIN), "Rain");
        Test.assertEqualMessage(WeatherRenderer.CAT_STORM, WeatherRenderer.classifyCondition(Weather.CONDITION_THUNDERSTORMS), "Storm");
        Test.assertEqualMessage(WeatherRenderer.CAT_SNOW, WeatherRenderer.classifyCondition(Weather.CONDITION_SNOW), "Snow");
        Test.assertEqualMessage(WeatherRenderer.CAT_FOG, WeatherRenderer.classifyCondition(Weather.CONDITION_FOG), "Fog");
        Test.assertEqualMessage(WeatherRenderer.CAT_WIND, WeatherRenderer.classifyCondition(Weather.CONDITION_WINDY), "Wind");
        Test.assertEqualMessage(WeatherRenderer.CAT_UNKNOWN, WeatherRenderer.classifyCondition(-1), "Unknown -1");
        Test.assertEqualMessage(WeatherRenderer.CAT_UNKNOWN, WeatherRenderer.classifyCondition(999), "Unknown 999");

        var renderer = new WeatherRenderer();
        renderer.clearCache();

        var snap = DataProvider.readWatchData();
        Test.assertMessage(snap != null, "WatchData snapshot non-null");
        Test.assertMessage(snap.hoursText.length() == 2, "hoursText 2 chars");
        Test.assertMessage(snap.minsText.length() == 2, "minsText 2 chars");
        Test.assertMessage(snap.dateText.length() >= 8, "dateText formatted");
        Test.assertMessage(snap.batteryPct >= 0 && snap.batteryPct <= 100, "batteryPct clamped");
        Test.assertMessage(snap.steps >= 0, "steps non-negative");
        Test.assertMessage(snap.tempText.length() >= 4, "tempText formatted");
        if (snap.heartRate != null) {
            Test.assertMessage((snap.heartRate as Number) > 0, "heartRate positive when present");
        }
        if (snap.stress != null) {
            var st = snap.stress as Number;
            Test.assertMessage(st >= 0 && st <= 100, "stress in 0..100 when present");
        }
        return true;
    }

}
