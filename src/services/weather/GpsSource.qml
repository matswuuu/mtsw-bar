import QtQuick
import QtPositioning

// Optional Qt Positioning location source. This file is loaded only when
// Weather is configured to use GPS, so QtPositioning is not required
// otherwise.
QtObject {
    id: root

    property bool active: false
    property int updateInterval: 60000
    property string name: ""

    signal fixReceived(var latitude, var longitude)

    PositionSource {
        id: source

        active: root.active
        updateInterval: Math.max(1000, root.updateInterval)
        name: root.name

        onPositionChanged: {
            const position = source.position;
            if (!position || !position.latitudeValid || !position.longitudeValid) return;
            root.fixReceived(position.coordinate.latitude, position.coordinate.longitude);
        }
    }
}
