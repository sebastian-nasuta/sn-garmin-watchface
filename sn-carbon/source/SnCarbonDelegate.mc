import Toybox.Complications;
import Toybox.Lang;
import Toybox.WatchUi;

class SnCarbonDelegate extends WatchUi.WatchFaceDelegate {

    function initialize() {
        WatchFaceDelegate.initialize();
    }

    function onPress(clickEvent as WatchUi.ClickEvent) as Boolean {
        if (!(Toybox has :Complications) || !(Complications has :exitTo)) {
            return false;
        }

        var coords = clickEvent.getCoordinates();
        var x = coords[0];
        var y = coords[1];

        var compType = getComplicationTypeForPoint(x, y);
        if (compType == null) {
            return false;
        }

        try {
            Complications.exitTo(new Complications.Id(compType));
            return true;
        } catch (ex) {
            return false;
        }
    }

    private function getComplicationTypeForPoint(x as Number, y as Number) as Complications.Type? {
        // Top-left: Notifications (Alarms have no native Connect IQ complication)
        if (x >= 60 && x <= 145 && y >= 130 && y <= 172) {
            return Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT;
        }

        // Top-right: Battery
        if (x >= 300 && x <= 395 && y >= 92 && y <= 172) {
            return Complications.COMPLICATION_TYPE_BATTERY;
        }

        // Middle bar left: Date -> Calendar
        if (x >= 45 && x <= 227 && y >= 295 && y <= 342) {
            return Complications.COMPLICATION_TYPE_CALENDAR_EVENTS;
        }

        // Middle bar right: Weather / Temperature
        if (x >= 228 && x <= 408 && y >= 295 && y <= 342) {
            return Complications.COMPLICATION_TYPE_CURRENT_WEATHER;
        }

        // Bottom-left card: Steps
        if (x >= 55 && x <= 178 && y >= 343 && y <= 430) {
            return Complications.COMPLICATION_TYPE_STEPS;
        }

        // Bottom-center card: Heart Rate / ECG
        if (x >= 179 && x <= 276 && y >= 343 && y <= 430) {
            return Complications.COMPLICATION_TYPE_HEART_RATE;
        }

        // Bottom-right card: Stress
        if (x >= 277 && x <= 398 && y >= 343 && y <= 430) {
            return Complications.COMPLICATION_TYPE_STRESS;
        }

        return null;
    }

}
