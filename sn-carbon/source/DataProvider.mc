import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.Math;
import Toybox.SensorHistory;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;

class WatchData {
    public var hour as Number = 0;
    public var min as Number = 0;
    public var sec as Number = 0;
    public var is24Hour as Boolean = true;
    public var hoursText as String = "00";
    public var minsText as String = "00";
    public var dateText as String = "PON 01 STY";

    public var alarmCount as Number = 0;
    public var notificationCount as Number = 0;

    public var batteryPct as Number = 0;
    public var isCharging as Boolean = false;

    public var tempText as String = "--°C";
    public var weatherCondition as Number = -1;

    public var steps as Number = 0;
    public var stepGoal as Number = 10000;
    public var stepsText as String = "0";

    public var heartRate as Number? = null;
    public var stress as Number? = null;
}

class DataProvider {

    private static const DAYS_PL = ["NIE", "PON", "WTO", "ŚRO", "CZW", "PIĄ", "SOB"];
    private static const MONTHS_PL = ["STY", "LUT", "MAR", "KWI", "MAJ", "CZE", "LIP", "SIE", "WRZ", "PAŹ", "LIS", "GRU"];

    public static function formatHours(hour as Number, is24Hour as Boolean) as String {
        var h = ((hour % 24) + 24) % 24;
        if (!is24Hour) {
            if (h == 0) {
                h = 12;
            } else if (h > 12) {
                h = h - 12;
            }
        }
        return h.format("%02d");
    }

    public static function formatMinutes(min as Number) as String {
        var m = ((min % 60) + 60) % 60;
        return m.format("%02d");
    }

    public static function formatTime(hour as Number, min as Number, is24Hour as Boolean) as String {
        return Lang.format("$1$:$2$", [
            formatHours(hour, is24Hour),
            formatMinutes(min)
        ]);
    }

    public static function formatPolishDate(dayOfWeek as Number, day as Number, month as Number) as String {
        var dIdx = dayOfWeek - 1;
        if (dIdx < 0) {
            dIdx = 0;
        } else if (dIdx > 6) {
            dIdx = 6;
        }

        var mIdx = month - 1;
        if (mIdx < 0) {
            mIdx = 0;
        } else if (mIdx > 11) {
            mIdx = 11;
        }

        var dayVal = day;
        if (dayVal < 1) {
            dayVal = 1;
        } else if (dayVal > 31) {
            dayVal = 31;
        }

        return Lang.format("$1$ $2$ $3$", [
            DAYS_PL[dIdx],
            dayVal.format("%02d"),
            MONTHS_PL[mIdx]
        ]);
    }

    public static function formatSteps(steps as Number) as String {
        var val = (steps < 0) ? 0 : steps;
        if (val < 1000) {
            return val.toString();
        }
        var result = "";
        while (val >= 1000) {
            var chunk = (val % 1000).format("%03d");
            result = (result.length() == 0) ? chunk : (chunk + " " + result);
            val = (val / 1000).toNumber();
        }
        return val.toString() + " " + result;
    }

    public static function formatTemperature(tempC as Number or Float or Null, isStatute as Boolean) as String {
        if (tempC == null) {
            return isStatute ? "--°F" : "--°C";
        }
        var cVal = tempC.toFloat();
        if (isStatute) {
            var tempF = Math.round((cVal * 9.0) / 5.0 + 32.0).toNumber();
            return tempF.toString() + "°F";
        }
        var cRounded = Math.round(cVal).toNumber();
        return cRounded.toString() + "°C";
    }

    public static function computeAodShift(min as Number) as [Number, Number] {
        var m = ((min % 60) + 60) % 60;
        var slot = (m * 7) % 25;
        var dx = ((slot % 5) - 2) * 5;
        var dy = ((slot / 5).toNumber() - 2) * 5;
        return [dx, dy];
    }

    public static function readWatchData() as WatchData {
        var data = new WatchData();

        var clockTime = System.getClockTime();
        data.hour = clockTime.hour;
        data.min = clockTime.min;
        data.sec = clockTime.sec;

        var settings = System.getDeviceSettings();
        var isStatute = false;
        if (settings != null) {
            data.is24Hour = settings.is24Hour;
            if (settings has :alarmCount && settings.alarmCount != null) {
                data.alarmCount = settings.alarmCount;
            }
            if (settings has :notificationCount && settings.notificationCount != null) {
                data.notificationCount = settings.notificationCount;
            }
            if (settings has :temperatureUnits && settings.temperatureUnits == System.UNIT_STATUTE) {
                isStatute = true;
            }
        }

        data.hoursText = formatHours(data.hour, data.is24Hour);
        data.minsText = formatMinutes(data.min);

        var dateInfo = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var dow = (dateInfo.day_of_week instanceof Number) ? (dateInfo.day_of_week as Number) : 1;
        var mon = (dateInfo.month instanceof Number) ? (dateInfo.month as Number) : 1;
        var dom = (dateInfo.day instanceof Number) ? (dateInfo.day as Number) : 1;
        data.dateText = formatPolishDate(dow, dom, mon);

        var stats = System.getSystemStats();
        if (stats != null) {
            if (stats.battery != null) {
                var bat = stats.battery.toNumber();
                if (bat < 0) {
                    bat = 0;
                } else if (bat > 100) {
                    bat = 100;
                }
                data.batteryPct = bat;
            }
            if (stats has :charging && stats.charging == true) {
                data.isCharging = true;
            }
        }

        data.tempText = formatTemperature(null, isStatute);
        if (Toybox has :Weather) {
            try {
                var cond = Weather.getCurrentConditions();
                if (cond != null) {
                    if (cond.temperature != null) {
                        data.tempText = formatTemperature(cond.temperature.toFloat(), isStatute);
                    }
                    if (cond.condition != null) {
                        data.weatherCondition = cond.condition as Number;
                    }
                }
            } catch (ex) {
            }
        }

        var actInfo = null;
        try {
            actInfo = ActivityMonitor.getInfo();
        } catch (ex) {
            actInfo = null;
        }
        if (actInfo != null) {
            if (actInfo.steps != null) {
                data.steps = actInfo.steps as Number;
            }
            if (actInfo.stepGoal != null && (actInfo.stepGoal as Number) > 0) {
                data.stepGoal = actInfo.stepGoal as Number;
            }
            if (actInfo has :stressScore && actInfo.stressScore != null) {
                var sVal = actInfo.stressScore as Number;
                if (sVal >= 0) {
                    data.stress = (sVal > 100) ? 100 : sVal;
                }
            }
        }
        data.stepsText = formatSteps(data.steps);

        data.heartRate = readHeartRate();
        if (data.stress == null) {
            data.stress = readStressFallback();
        }

        return data;
    }

    private static function readHeartRate() as Number? {
        try {
            var activityInfo = Activity.getActivityInfo();
            if (activityInfo != null && activityInfo.currentHeartRate != null) {
                var hr = activityInfo.currentHeartRate as Number;
                if (hr > 0) {
                    return hr;
                }
            }
        } catch (ex) {
        }

        try {
            if (ActivityMonitor has :getHeartRateHistory) {
                var hrIter = ActivityMonitor.getHeartRateHistory(1, true);
                if (hrIter != null) {
                    var sample = hrIter.next();
                    if (sample != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE && sample.heartRate > 0) {
                        return sample.heartRate;
                    }
                }
            }
        } catch (ex) {
        }

        return null;
    }

    private static function readStressFallback() as Number? {
        try {
            if (Toybox has :SensorHistory && SensorHistory has :getStressHistory) {
                var sIter = SensorHistory.getStressHistory({
                    :period => 1,
                    :order => SensorHistory.ORDER_NEWEST_FIRST
                });
                if (sIter != null) {
                    var sample = sIter.next();
                    if (sample != null && sample.data != null) {
                        var sVal = sample.data.toNumber();
                        if (sVal >= 0) {
                            return (sVal > 100) ? 100 : sVal;
                        }
                    }
                }
            }
        } catch (ex) {
        }
        return null;
    }

}
