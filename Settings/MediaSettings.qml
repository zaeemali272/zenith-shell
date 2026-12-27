pragma Singleton
import "."
import QtQuick

QtObject {
    property bool truncateTrackTitle: true
    property int maxTrackTitleLength: 40
    property bool autoManageMediaFocus: true
    property int barMargins: 10
    property bool earbudsControlsEnabled: true
    // "music_first" (Spotify / YT-Music / Limusic first) or "last_played" (most recent active player)
    property string earbudsMediaFocus: "music_first"
    }
