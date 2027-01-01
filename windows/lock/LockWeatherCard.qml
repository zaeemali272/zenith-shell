import QtQuick
import QtQuick.Layouts
import "../.."
import "../../services"
import "../../Settings"

Rectangle {
    id: weatherCard
    required property int panelRadius
    required property color panelColor

    implicitHeight: weatherCol.implicitHeight + Theme.scaled(28)
    radius: panelRadius
    color: panelColor
    visible: WidgetSettings.enableWeather && IdleSettings.lockShowWeather

    readonly property var cur: WeatherService.weatherData?.current_condition?.[0]
    readonly property string area: WeatherService.weatherData?.nearest_area?.[0]?.areaName?.[0]?.value || WeatherService.areaName || "Weather"
    readonly property string temp: (cur?.temp_C || WeatherService.tempC || "0") + "°C"
    readonly property string feelsLike: cur?.FeelsLikeC ? (cur.FeelsLikeC + "°C") : temp
    readonly property string humidity: cur?.humidity ? (cur.humidity + "%") : ""
    readonly property string wind: cur?.windspeedKmph ? (cur.windspeedKmph + " km/h") : ""
    readonly property string desc: cur?.weatherDesc?.[0]?.value || WeatherService.weatherDesc || "Clear"

    ColumnLayout {
        id: weatherCol
        anchors.fill: parent
        anchors.margins: Theme.scaled(14)
        spacing: Theme.scaled(10)

        // Top row: Location & Weather Tag
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.scaled(6)

            Text {
                text: "󰍎"
                font.family: Theme.iconFont
                color: Theme.accentColor
                font.pixelSize: Theme.scaled(12)
                Layout.alignment: Qt.AlignVCenter
            }

            Text {
                text: weatherCard.area
                color: Theme.accentColor
                font.pixelSize: Theme.scaled(11)
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
            }

            Text {
                text: "WEATHER"
                color: Theme.subtext0
                font.pixelSize: Theme.scaled(10)
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }
        }

        // Middle row: Large Icon + Temp + Condition
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.scaled(14)

            Text {
                text: WeatherService.getIcon(WeatherService.weatherCode)
                font.family: Theme.iconFont
                font.pixelSize: Theme.scaled(34)
                color: Theme.accentColor
                Layout.alignment: Qt.AlignVCenter
            }

            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true
                Text {
                    text: weatherCard.temp
                    color: Theme.text
                    font.pixelSize: Theme.scaled(22)
                    font.weight: Font.DemiBold
                }
                Text {
                    text: weatherCard.desc
                    color: Theme.subtext0
                    font.pixelSize: Theme.scaled(12)
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }

        // Bottom row: Metrics Chips (Feels Like, Humidity, Wind)
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.scaled(8)
            visible: weatherCard.cur !== undefined

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Theme.scaled(22)
                radius: height / 2
                color: Qt.alpha(Colors.surface_container_highest, 0.6)

                RowLayout {
                    anchors.centerIn: parent
                    spacing: Theme.scaled(4)
                    Text { text: "󰔏"; font.family: Theme.iconFont; font.pixelSize: Theme.scaled(11); color: Theme.accentColor }
                    Text { text: "Feels " + weatherCard.feelsLike; font.pixelSize: Theme.scaled(10); color: Theme.subtext1; font.weight: Font.Medium }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Theme.scaled(22)
                radius: height / 2
                color: Qt.alpha(Colors.surface_container_highest, 0.6)
                visible: weatherCard.humidity !== ""

                RowLayout {
                    anchors.centerIn: parent
                    spacing: Theme.scaled(4)
                    Text { text: "󰖎"; font.family: Theme.iconFont; font.pixelSize: Theme.scaled(11); color: Colors.secondary }
                    Text { text: weatherCard.humidity; font.pixelSize: Theme.scaled(10); color: Theme.subtext1; font.weight: Font.Medium }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Theme.scaled(22)
                radius: height / 2
                color: Qt.alpha(Colors.surface_container_highest, 0.6)
                visible: weatherCard.wind !== ""

                RowLayout {
                    anchors.centerIn: parent
                    spacing: Theme.scaled(4)
                    Text { text: "󰖐"; font.family: Theme.iconFont; font.pixelSize: Theme.scaled(11); color: Theme.subtext0 }
                    Text { text: weatherCard.wind; font.pixelSize: Theme.scaled(10); color: Theme.subtext1; font.weight: Font.Medium }
                }
            }
        }

        // 3-Day Mini Forecast Strip
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.scaled(6)
            visible: WeatherService.forecastDays.length > 1

            Repeater {
                model: WeatherService.forecastDays.slice(0, 3)
                delegate: Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    implicitHeight: Theme.scaled(26)
                    radius: Theme.scaled(8)
                    color: Qt.alpha(Colors.surface_container_highest, 0.45)

                    Row {
                        anchors.centerIn: parent
                        spacing: Theme.scaled(4)
                        Text {
                            text: index === 0 ? "Today" : Qt.formatDate(new Date(modelData.date + "T12:00:00"), "ddd")
                            color: index === 0 ? Theme.accentColor : Theme.subtext0
                            font.pixelSize: Theme.scaled(9.5)
                            font.weight: Font.DemiBold
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: WeatherService.getIcon(modelData.hourly?.[4]?.weatherCode || "113")
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(11)
                            color: Theme.accentColor
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: modelData.maxtempC + "°"
                            color: Theme.text
                            font.pixelSize: Theme.scaled(9.5)
                            font.weight: Font.DemiBold
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }
            }
        }
    }
}
