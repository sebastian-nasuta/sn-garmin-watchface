import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Weather;

class WeatherRenderer {

    public static const CAT_UNKNOWN = 0;
    public static const CAT_CLEAR = 1;
    public static const CAT_PARTLY_CLOUDY = 2;
    public static const CAT_CLOUDY = 3;
    public static const CAT_RAIN = 4;
    public static const CAT_STORM = 5;
    public static const CAT_SNOW = 6;
    public static const CAT_FOG = 7;
    public static const CAT_WIND = 8;

    private var _cachedCategory as Number = -1;
    private var _cachedBitmap as Graphics.BitmapType? = null;

    function initialize() {
    }

    public static function classifyCondition(condition as Number) as Number {
        if (condition == Weather.CONDITION_CLEAR ||
            condition == Weather.CONDITION_FAIR ||
            condition == Weather.CONDITION_MOSTLY_CLEAR) {
            return CAT_CLEAR;
        }
        if (condition == Weather.CONDITION_PARTLY_CLOUDY ||
            condition == Weather.CONDITION_PARTLY_CLEAR ||
            condition == Weather.CONDITION_THIN_CLOUDS) {
            return CAT_PARTLY_CLOUDY;
        }
        if (condition == Weather.CONDITION_MOSTLY_CLOUDY ||
            condition == Weather.CONDITION_CLOUDY ||
            condition == Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN ||
            condition == Weather.CONDITION_CLOUDY_CHANCE_OF_SNOW ||
            condition == Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN_SNOW) {
            return CAT_CLOUDY;
        }
        if (condition == Weather.CONDITION_RAIN ||
            condition == Weather.CONDITION_LIGHT_RAIN ||
            condition == Weather.CONDITION_HEAVY_RAIN ||
            condition == Weather.CONDITION_SHOWERS ||
            condition == Weather.CONDITION_LIGHT_SHOWERS ||
            condition == Weather.CONDITION_HEAVY_SHOWERS ||
            condition == Weather.CONDITION_SCATTERED_SHOWERS ||
            condition == Weather.CONDITION_CHANCE_OF_SHOWERS ||
            condition == Weather.CONDITION_DRIZZLE ||
            condition == Weather.CONDITION_UNKNOWN_PRECIPITATION) {
            return CAT_RAIN;
        }
        if (condition == Weather.CONDITION_THUNDERSTORMS ||
            condition == Weather.CONDITION_SCATTERED_THUNDERSTORMS ||
            condition == Weather.CONDITION_CHANCE_OF_THUNDERSTORMS ||
            condition == Weather.CONDITION_HURRICANE ||
            condition == Weather.CONDITION_TROPICAL_STORM ||
            condition == Weather.CONDITION_TORNADO ||
            condition == Weather.CONDITION_SQUALL) {
            return CAT_STORM;
        }
        if (condition == Weather.CONDITION_SNOW ||
            condition == Weather.CONDITION_LIGHT_SNOW ||
            condition == Weather.CONDITION_HEAVY_SNOW ||
            condition == Weather.CONDITION_FLURRIES ||
            condition == Weather.CONDITION_CHANCE_OF_SNOW ||
            condition == Weather.CONDITION_RAIN_SNOW ||
            condition == Weather.CONDITION_LIGHT_RAIN_SNOW ||
            condition == Weather.CONDITION_HEAVY_RAIN_SNOW ||
            condition == Weather.CONDITION_CHANCE_OF_RAIN_SNOW ||
            condition == Weather.CONDITION_WINTRY_MIX ||
            condition == Weather.CONDITION_SLEET ||
            condition == Weather.CONDITION_HAIL ||
            condition == Weather.CONDITION_ICE ||
            condition == Weather.CONDITION_ICE_SNOW ||
            condition == Weather.CONDITION_FREEZING_RAIN) {
            return CAT_SNOW;
        }
        if (condition == Weather.CONDITION_FOG ||
            condition == Weather.CONDITION_MIST ||
            condition == Weather.CONDITION_HAZE ||
            condition == Weather.CONDITION_HAZY ||
            condition == Weather.CONDITION_SMOKE ||
            condition == Weather.CONDITION_DUST ||
            condition == Weather.CONDITION_SAND ||
            condition == Weather.CONDITION_SANDSTORM ||
            condition == Weather.CONDITION_VOLCANIC_ASH) {
            return CAT_FOG;
        }
        if (condition == Weather.CONDITION_WINDY) {
            return CAT_WIND;
        }
        return CAT_UNKNOWN;
    }

    public function draw(dc as Dc, cx as Number, cy as Number, condition as Number) as Void {
        var cat = classifyCondition(condition);
        var bmp = getBitmapForCategory(cat);
        if (bmp != null) {
            var w = bmp.getWidth();
            var h = bmp.getHeight();
            dc.drawBitmap(cx - (w / 2), cy - (h / 2), bmp);
        }
    }

    public function clearCache() as Void {
        _cachedCategory = -1;
        _cachedBitmap = null;
    }

    private function getBitmapForCategory(cat as Number) as Graphics.BitmapType? {
        if (cat == _cachedCategory && _cachedBitmap != null) {
            return _cachedBitmap;
        }

        var resId = Rez.Drawables.WeatherUnknown;
        if (cat == CAT_CLEAR) {
            resId = Rez.Drawables.WeatherClear;
        } else if (cat == CAT_PARTLY_CLOUDY) {
            resId = Rez.Drawables.WeatherPartlyCloudy;
        } else if (cat == CAT_CLOUDY) {
            resId = Rez.Drawables.WeatherCloudy;
        } else if (cat == CAT_RAIN) {
            resId = Rez.Drawables.WeatherRain;
        } else if (cat == CAT_STORM) {
            resId = Rez.Drawables.WeatherStorm;
        } else if (cat == CAT_SNOW) {
            resId = Rez.Drawables.WeatherSnow;
        } else if (cat == CAT_FOG) {
            resId = Rez.Drawables.WeatherFog;
        } else if (cat == CAT_WIND) {
            resId = Rez.Drawables.WeatherWind;
        }

        _cachedBitmap = WatchUi.loadResource(resId) as Graphics.BitmapType;
        _cachedCategory = cat;
        return _cachedBitmap;
    }

}
