// The inside of the lock card: weather + media on the left, the clock /
// profile / password column in the middle, system resources on the right.
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "../.."
import "../../components"
import "../../services"
import "../../Settings"

Item {
    id: root

    required property var surface
    readonly property var player: MediaPlayerService.trackedPlayer
    readonly property real centerScale: surface.centerScale
    readonly property int centerWidth: surface.centerWidth
    readonly property int sideWidth: Math.max(Theme.scaled(260), Math.min(Theme.scaled(330), Math.round((width - centerWidth) / 2) - Theme.scaled(48)))
    readonly property int panelRadius: Theme.scaled(20)
    readonly property color panelColor: Qt.alpha(Colors.surface_container, 0.42)

    // ---- Left: weather (top-left), media (bottom-left) -------------------
    ColumnLayout {
        id: leftCol
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: root.sideWidth
        spacing: Theme.scaled(16)
        transform: Translate {
            x: root.opacity < 0.1 ? -Theme.scaled(36) : 0
            Behavior on x { NumberAnimation { duration: Theme.animSlow; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
        }

        Rectangle {
            id: weatherCard
            Layout.fillWidth: true
            implicitHeight: weatherCol.implicitHeight + Theme.scaled(28)
            radius: root.panelRadius
            color: root.panelColor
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

        Item { Layout.fillHeight: true }

        // Automated Pixelated Snake Mini-Game
        Rectangle {
            id: pixelArcade
            visible: IdleSettings.lockShowSnake
            Layout.fillWidth: true
            implicitHeight: Theme.scaled(148)
            radius: root.panelRadius
            color: root.panelColor
            border.color: Theme.glassBorder
            border.width: 1
            clip: true

            property int cols: 20
            property int rows: 8
            property var snake: [{x: 5, y: 4}, {x: 4, y: 4}, {x: 3, y: 4}]
            property var foods: [{x: 14, y: 4, kind: "apple"}, {x: 10, y: 2, kind: "berry"}, {x: 16, y: 6, kind: "star"}]
            readonly property var snackKinds: ["apple", "berry", "star", "melon"]
            property int dirX: 1
            property int dirY: 0
            property int score: 0
            property int highScore: 0

            function resetGame() {
                snake = [{x: 5, y: 4}, {x: 4, y: 4}, {x: 3, y: 4}];
                dirX = 1; dirY = 0; score = 0;
                foods = [];
                for (let k = 0; k < 3; k++) spawnOneFood();
            }

            function spawnOneFood() {
                for (let tries = 0; tries < 40; tries++) {
                    let fx = Math.floor(Math.random() * cols);
                    let fy = Math.floor(Math.random() * rows);
                    let hit = false;
                    for (let i = 0; i < snake.length; i++) {
                        if (snake[i].x === fx && snake[i].y === fy) { hit = true; break; }
                    }
                    if (!hit) {
                        for (let j = 0; j < foods.length; j++) {
                            if (foods[j].x === fx && foods[j].y === fy) { hit = true; break; }
                        }
                    }
                    if (!hit) {
                        let kind = snackKinds[Math.floor(Math.random() * snackKinds.length)];
                        foods = foods.concat([{x: fx, y: fy, kind: kind}]);
                        return;
                    }
                }
            }

            function stepAI() {
                if (!foods || foods.length === 0) spawnOneFood();
                let head = snake[0];
                let target = foods[0] || {x: 14, y: 4, kind: "apple"};
                let bestFoodDist = 99999;
                for (let f of foods) {
                    let fd = Math.abs(head.x - f.x) + Math.abs(head.y - f.y);
                    if (fd < bestFoodDist) { bestFoodDist = fd; target = f; }
                }
                let dirs = [
                    {dx: 1, dy: 0}, {dx: -1, dy: 0},
                    {dx: 0, dy: 1}, {dx: 0, dy: -1}
                ];
                let best = null;
                let bestDist = 99999;

                for (let d of dirs) {
                    if (d.dx === -dirX && d.dy === -dirY) continue;
                    let nx = head.x + d.dx;
                    let ny = head.y + d.dy;
                    if (nx < 0 || nx >= cols || ny < 0 || ny >= rows) continue;
                    let selfHit = false;
                    for (let i = 0; i < snake.length - 1; i++) {
                        if (snake[i].x === nx && snake[i].y === ny) { selfHit = true; break; }
                    }
                    if (selfHit) continue;
                    let dist = Math.abs(nx - target.x) + Math.abs(ny - target.y);
                    if (dist < bestDist) {
                        bestDist = dist;
                        best = d;
                    }
                }

                if (!best) { resetGame(); return; }
                dirX = best.dx;
                dirY = best.dy;

                let newHead = { x: head.x + dirX, y: head.y + dirY };
                let nextSnake = [newHead].concat(snake);
                let eatenIdx = -1;
                for (let j = 0; j < foods.length; j++) {
                    if (foods[j].x === newHead.x && foods[j].y === newHead.y) { eatenIdx = j; break; }
                }
                if (eatenIdx >= 0) {
                    let eaten = foods[eatenIdx];
                    let pts = eaten.kind === "star" ? 3 : ((eaten.kind === "berry" || eaten.kind === "melon") ? 2 : 1);
                    score += pts;
                    if (score > highScore) highScore = score;
                    snake = nextSnake;
                    let rem = foods.slice();
                    rem.splice(eatenIdx, 1);
                    foods = rem;
                    spawnOneFood();
                } else {
                    nextSnake.pop();
                    snake = nextSnake;
                }
                arcadeCanvas.requestPaint();
            }

            Timer {
                interval: 130
                running: LockService.locked && !root.surface.unlocking
                repeat: true
                onTriggered: pixelArcade.stepAI()
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.scaled(12)
                spacing: Theme.scaled(8)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.scaled(6)
                    Text { text: "󰊗"; font.family: Theme.iconFont; font.pixelSize: Theme.scaled(13); color: Colors.primary }
                    Text { text: "SNAKE ARCADE"; color: Theme.subtext0; font.pixelSize: Theme.scaled(9.5); font.weight: Font.DemiBold; font.letterSpacing: 1 }
                    Item { Layout.fillWidth: true }
                    Text { text: "SCORE " + pixelArcade.score + (pixelArcade.highScore > 0 ? "  •  HI " + pixelArcade.highScore : ""); color: Colors.primary; font.pixelSize: Theme.scaled(9.5); font.weight: Font.DemiBold }
                }

                Canvas {
                    id: arcadeCanvas
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    antialiasing: true
                    onPaint: {
                        let ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        let cellW = Math.floor(width / pixelArcade.cols);
                        let cellH = Math.floor(height / pixelArcade.rows);
                        let cell = Math.max(4, Math.min(cellW, cellH));
                        let ox = Math.floor((width - cell * pixelArcade.cols) / 2);
                        let oy = Math.floor((height - cell * pixelArcade.rows) / 2);

                        // Subtle grid dots
                        ctx.fillStyle = Qt.rgba(1, 1, 1, 0.06);
                        for (let gx = 0; gx < pixelArcade.cols; gx++) {
                            for (let gy = 0; gy < pixelArcade.rows; gy++) {
                                ctx.beginPath();
                                ctx.arc(ox + gx * cell + cell / 2, oy + gy * cell + cell / 2, 1, 0, Math.PI * 2);
                                ctx.fill();
                            }
                        }

                        // Multiple dynamic rounded snacks
                        for (let j = 0; j < pixelArcade.foods.length; j++) {
                            let f = pixelArcade.foods[j];
                            let fx = ox + f.x * cell + cell / 2;
                            let fy = oy + f.y * cell + cell / 2;
                            let r = cell * 0.34;
                            if (f.kind === "star") {
                                ctx.fillStyle = "#facc15";
                                ctx.beginPath();
                                for (let p = 0; p < 5; p++) {
                                    let a1 = -Math.PI / 2 + p * (Math.PI * 2 / 5);
                                    let a2 = a1 + Math.PI / 5;
                                    let px1 = fx + Math.cos(a1) * r * 1.15;
                                    let py1 = fy + Math.sin(a1) * r * 1.15;
                                    let px2 = fx + Math.cos(a2) * r * 0.5;
                                    let py2 = fy + Math.sin(a2) * r * 0.5;
                                    if (p === 0) ctx.moveTo(px1, py1); else ctx.lineTo(px1, py1);
                                    ctx.lineTo(px2, py2);
                                }
                                ctx.closePath();
                                ctx.fill();
                            } else if (f.kind === "berry") {
                                ctx.fillStyle = "#a855f7";
                                ctx.beginPath();
                                ctx.arc(fx, fy, r * 0.95, 0, Math.PI * 2);
                                ctx.fill();
                                ctx.fillStyle = "#e9d5ff";
                                ctx.beginPath();
                                ctx.arc(fx - r * 0.28, fy - r * 0.28, r * 0.25, 0, Math.PI * 2);
                                ctx.fill();
                            } else if (f.kind === "melon") {
                                ctx.fillStyle = "#4ade80";
                                ctx.beginPath();
                                ctx.arc(fx, fy, r, 0, Math.PI);
                                ctx.closePath();
                                ctx.fill();
                                ctx.fillStyle = "#fb7185";
                                ctx.beginPath();
                                ctx.arc(fx, fy, r * 0.72, 0, Math.PI);
                                ctx.closePath();
                                ctx.fill();
                            } else {
                                ctx.fillStyle = "#ef4444";
                                ctx.beginPath();
                                ctx.arc(fx, fy, r, 0, Math.PI * 2);
                                ctx.fill();
                                ctx.fillStyle = "#4ade80";
                                ctx.beginPath();
                                ctx.arc(fx + r * 0.2, fy - r * 0.85, r * 0.3, 0, Math.PI * 2);
                                ctx.fill();
                            }
                        }

                        // Smooth rounded connected snake body
                        if (pixelArcade.snake.length >= 2) {
                            ctx.strokeStyle = String(Colors.secondary);
                            ctx.lineWidth = cell * 0.68;
                            ctx.lineCap = "round";
                            ctx.lineJoin = "round";
                            ctx.beginPath();
                            for (let i = pixelArcade.snake.length - 1; i >= 0; i--) {
                                let seg = pixelArcade.snake[i];
                                let sx = ox + seg.x * cell + cell / 2;
                                let sy = oy + seg.y * cell + cell / 2;
                                if (i === pixelArcade.snake.length - 1) ctx.moveTo(sx, sy);
                                else ctx.lineTo(sx, sy);
                            }
                            ctx.stroke();
                        }

                        // Rounded snake head + eyes
                        let hd = pixelArcade.snake[0];
                        let hx = ox + hd.x * cell + cell / 2;
                        let hy = oy + hd.y * cell + cell / 2;
                        let hr = cell * 0.42;
                        ctx.fillStyle = String(Colors.primary);
                        ctx.beginPath();
                        ctx.arc(hx, hy, hr, 0, Math.PI * 2);
                        ctx.fill();

                        let exOff = pixelArcade.dirX * hr * 0.35;
                        let eyOff = pixelArcade.dirY * hr * 0.35;
                        let perpX = -pixelArcade.dirY * hr * 0.38;
                        let perpY = pixelArcade.dirX * hr * 0.38;
                        ctx.fillStyle = String(Colors.on_primary);
                        ctx.beginPath();
                        ctx.arc(hx + exOff + perpX, hy + eyOff + perpY, Math.max(1.2, hr * 0.22), 0, Math.PI * 2);
                        ctx.arc(hx + exOff - perpX, hy + eyOff - perpY, Math.max(1.2, hr * 0.22), 0, Math.PI * 2);
                        ctx.fill();
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        Rectangle {
            id: mediaCard
            readonly property string effectiveIdleWidget: (IdleSettings.lockIdleWidget === "commits" || IdleSettings.lockIdleWidget === "countdown" || IdleSettings.lockIdleWidget === "hide") ? IdleSettings.lockIdleWidget : "quote"
            visible: IdleSettings.lockShowMedia && (root.player !== null || effectiveIdleWidget !== "hide")
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.scaled(292)
            radius: root.panelRadius
            color: root.panelColor
            border.color: (root.player && MediaPlayerService.isActuallyPlaying) ? Qt.alpha(Colors.primary, 0.32) : Theme.glassBorder
            border.width: 1
            clip: true

            function formatSecs(sec) {
                let s = Math.max(0, Math.floor(sec || 0));
                let h = Math.floor(s / 3600);
                let m = Math.floor((s % 3600) / 60);
                let r = s % 60;
                let mm = (h > 0 && m < 10) ? ("0" + m) : ("" + m);
                let ss = (r < 10 ? "0" : "") + r;
                return h > 0 ? (h + ":" + mm + ":" + ss) : (mm + ":" + ss);
            }

            // 30-day git commit stats for Idle "commits" mode
            property var gitDays: []
            property int gitTotal: 0
            property int gitActiveDays: 0
            property string gitRepoName: {
                let p = String(IdleSettings.lockGitRepo || "~/zenith").replace(/\/+$/, "");
                let parts = p.split("/");
                return parts.length > 0 ? parts[parts.length - 1] : "repo";
            }

            Process {
                id: gitLogProc
                property string buf: ""
                command: [
                    "bash", "-c",
                    "REPO=\"$1\"; REPO=\"${REPO/#\\~/$HOME}\"; " +
                    "git -C \"$REPO\" log --since='29 days ago' --format='%ad' --date=short 2>/dev/null || true",
                    "--", IdleSettings.lockGitRepo || "~/zenith"
                ]
                stdout: SplitParser {
                    onRead: (line) => { gitLogProc.buf += line + "\n"; }
                }
                onRunningChanged: {
                    if (running) {
                        gitLogProc.buf = "";
                    } else {
                        let counts = {};
                        let lines = gitLogProc.buf.split("\n");
                        for (let i = 0; i < lines.length; i++) {
                            let d = lines[i].trim();
                            if (d.length === 10) counts[d] = (counts[d] || 0) + 1;
                        }
                        let days = [];
                        let total = 0;
                        let active = 0;
                        let now = new Date();
                        for (let off = 29; off >= 0; off--) {
                            let dt = new Date(now.getFullYear(), now.getMonth(), now.getDate() - off);
                            let y = dt.getFullYear();
                            let m = (dt.getMonth() + 1 < 10 ? "0" : "") + (dt.getMonth() + 1);
                            let day = (dt.getDate() < 10 ? "0" : "") + dt.getDate();
                            let key = y + "-" + m + "-" + day;
                            let c = counts[key] || 0;
                            total += c;
                            if (c > 0) active++;
                            days.push({ date: key, count: c });
                        }
                        mediaCard.gitDays = days;
                        mediaCard.gitTotal = total;
                        mediaCard.gitActiveDays = active;
                    }
                }
            }

            Connections {
                target: LockService
                function onLockedChanged() {
                    if (LockService.locked && root.player === null && IdleSettings.lockIdleWidget === "commits") {
                        gitLogProc.running = true;
                    }
                }
            }
            Component.onCompleted: {
                if (IdleSettings.lockIdleWidget === "commits") gitLogProc.running = true;
            }

            property int quoteIdx: new Date().getDate() % 10
            readonly property var quotes: [
                { text: "Simplicity is prerequisite for reliability.", author: "Edsger W. Dijkstra", tag: "SYSTEMS" },
                { text: "Make it work, make it right, make it fast.", author: "Kent Beck", tag: "CRAFT" },
                { text: "First, solve the problem. Then, write the code.", author: "John Johnson", tag: "FOCUS" },
                { text: "Clean code always looks like it was written by someone who cares.", author: "Robert C. Martin", tag: "CRAFT" },
                { text: "Premature optimization is the root of all evil.", author: "Donald Knuth", tag: "DESIGN" },
                { text: "Talk is cheap. Show me the code.", author: "Linus Torvalds", tag: "SHIP" },
                { text: "Perfection is achieved not when there is nothing more to add, but nothing left to take away.", author: "Antoine de Saint-Exupéry", tag: "MINIMAL" },
                { text: "Programs must be written for people to read, and only incidentally for machines to execute.", author: "Harold Abelson", tag: "CLARITY" },
                { text: "Everything should be made as simple as possible, but not simpler.", author: "Albert Einstein", tag: "ESSENCE" },
                { text: "Details are not the details. They make the design.", author: "Charles Eames", tag: "DESIGN" }
            ]

            // Ambient blurred album-art backdrop (masked to panelRadius so corners stay rounded)
            Rectangle {
                id: backdropMask
                anchors.fill: parent
                radius: root.panelRadius
                color: "black"
                layer.enabled: true
                visible: false
            }
            Item {
                anchors.fill: parent
                visible: root.player !== null && art.status === Image.Ready
                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: backdropMask
                }

                Image {
                    id: artBackdrop
                    anchors.fill: parent
                    source: art.source
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: 0.24
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        blurEnabled: true
                        blur: 0.8
                        blurMax: 32
                    }
                }
            }
            Rectangle {
                anchors.fill: parent
                radius: root.panelRadius
                visible: root.player !== null && art.status === Image.Ready
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.18) }
                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.62) }
                }
            }

            // ---- Active Media Player View ----
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.scaled(14)
                spacing: Theme.scaled(10)
                visible: root.player !== null

                Item {
                    id: artBox
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    readonly property int artRadius: Theme.scaled(12)

                    Rectangle {
                        anchors.fill: parent
                        radius: artBox.artRadius
                        color: Qt.alpha(Colors.surface_container_high, 0.72)
                        border.color: MediaPlayerService.isActuallyPlaying ? Qt.alpha(Colors.primary, 0.28) : Theme.glassBorder
                        border.width: 1
                    }

                    Rectangle {
                        id: artMask
                        anchors.fill: parent
                        radius: artBox.artRadius
                        color: "black"
                        layer.enabled: true
                        visible: false
                    }

                    Image {
                        id: art
                        anchors.fill: parent
                        source: root.player ? String(root.player.trackArtUrl || "") : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: status === Image.Ready

                        layer.enabled: true
                        layer.effect: MultiEffect {
                            maskEnabled: true
                            maskSource: artMask
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: art.status !== Image.Ready
                        text: "󰎆"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(58)
                        color: Colors.on_surface_variant
                    }

                    // Clickable player badge + 4-bar equalizer overlay
                    Rectangle {
                        visible: root.player !== null
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.margins: Theme.scaled(8)
                        height: Theme.scaled(22)
                        width: badgeRow.implicitWidth + Theme.scaled(14)
                        radius: height / 2
                        color: badgeM.containsMouse ? Qt.rgba(0, 0, 0, 0.76) : Qt.rgba(0, 0, 0, 0.58)
                        border.color: Qt.rgba(255, 255, 255, 0.14)
                        border.width: 1

                        RowLayout {
                            id: badgeRow
                            anchors.centerIn: parent
                            spacing: Theme.scaled(6)

                            Row {
                                visible: IdleSettings.lockShowVisualizer
                                spacing: Theme.scaled(2)
                                Layout.alignment: Qt.AlignVCenter
                                Repeater {
                                    model: [0, 1, 2, 3]
                                    Rectangle {
                                        width: Theme.scaled(2.4)
                                        radius: width / 2
                                        color: MediaPlayerService.isActuallyPlaying ? Colors.primary : Theme.subtext0
                                        anchors.bottom: parent.bottom
                                        height: MediaPlayerService.isActuallyPlaying ? Theme.scaled(10) : Theme.scaled(4)
                                        SequentialAnimation on height {
                                            running: LockService.locked && MediaPlayerService.isActuallyPlaying && IdleSettings.lockShowVisualizer
                                            loops: Animation.Infinite
                                            NumberAnimation { to: Theme.scaled(4 + (index % 2) * 3); duration: 240 + index * 70; easing.type: Easing.InOutSine }
                                            NumberAnimation { to: Theme.scaled(11 - (index % 3)); duration: 260 + index * 55; easing.type: Easing.InOutSine }
                                        }
                                    }
                                }
                            }

                            Text {
                                text: root.player && root.player.identity ? String(root.player.identity) : "Media"
                                color: "#ffffff"
                                font.pixelSize: Theme.scaled(10)
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                                Layout.maximumWidth: Theme.scaled(90)
                            }
                        }

                        MouseArea {
                            id: badgeM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Mpris.players.values.length > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                let list = Mpris.players.values;
                                if (list.length <= 1) return;
                                let idx = list.indexOf(root.player);
                                MediaPlayerService.trackedPlayer = list[(idx + 1) % list.length];
                            }
                        }
                    }

                    // Progress % pill (top-right)
                    Rectangle {
                        visible: root.player !== null && root.player.length > 0
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: Theme.scaled(8)
                        height: Theme.scaled(20)
                        width: pctLbl.implicitWidth + Theme.scaled(12)
                        radius: height / 2
                        color: Qt.rgba(0, 0, 0, 0.58)
                        border.color: Qt.rgba(255, 255, 255, 0.14)
                        border.width: 1

                        Text {
                            id: pctLbl
                            anchors.centerIn: parent
                            text: (root.player && root.player.length > 0)
                                ? Math.round(Math.max(0, Math.min(1, MediaPlayerService.currentPos / root.player.length)) * 100) + "%"
                                : "0%"
                            color: Colors.primary
                            font.pixelSize: Theme.scaled(9.5)
                            font.weight: Font.DemiBold
                            font.family: Theme.monoFont
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.scaled(2)

                    Text {
                        Layout.fillWidth: true
                        text: root.player ? MediaPlayerService.formatMediaTitle(String(root.player.trackTitle || "Media"), root.player.identity) : "Nothing playing"
                        color: Theme.text
                        font.pixelSize: Theme.scaled(13.5)
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: {
                            if (!root.player) return "";
                            let a = String(root.player.trackArtist || "");
                            let alb = String(root.player.trackAlbum || "");
                            if (a && alb && alb !== String(root.player.trackTitle || "")) return a + " · " + alb;
                            return a;
                        }
                        visible: text !== ""
                        color: Theme.subtext0
                        font.pixelSize: Theme.scaled(11)
                        elide: Text.ElideRight
                    }
                }

                // Squiggly seek bar + elapsed/duration timestamps
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.scaled(2)
                    visible: root.player !== null && root.player.length > 0

                    Item {
                        Layout.fillWidth: true
                        implicitHeight: Theme.scaled(14)

                        SquigglyLine {
                            anchors.fill: parent
                            progress: (root.player && root.player.length > 0) ? Math.max(0, Math.min(1, MediaPlayerService.currentPos / root.player.length)) : 0
                            active: LockService.locked && MediaPlayerService.isActuallyPlaying
                            activeColor: Colors.primary
                            trackColor: Qt.rgba(255, 255, 255, 0.16)
                            strokeWidth: Theme.scaled(2.4)
                            trackWidth: Theme.scaled(2.0)
                            waveAmplitude: Theme.scaled(1.4)
                            waveFrequency: 0.24
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: root.player !== null && root.player.canSeek && root.player.length > 0
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            function seekToX(mx) {
                                if (!root.player || !root.player.canSeek || root.player.length <= 0) return;
                                let ratio = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                                let target = ratio * root.player.length;
                                let cur = Number(root.player.position !== undefined ? root.player.position : MediaPlayerService.currentPos) || 0;
                                if (root.player.seek) root.player.seek(target - cur);
                                else root.player.position = target;
                            }
                            onPressed: (mouse) => seekToX(mouse.x)
                            onPositionChanged: (mouse) => { if (pressed) seekToX(mouse.x); }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: mediaCard.formatSecs(MediaPlayerService.currentPos)
                            color: Theme.subtext0
                            font.pixelSize: Theme.scaled(10)
                            font.family: Theme.monoFont
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: mediaCard.formatSecs(root.player ? root.player.length : 0)
                            color: Theme.subtext0
                            font.pixelSize: Theme.scaled(10)
                            font.family: Theme.monoFont
                        }
                    }
                }

                RowLayout {
                    id: lockMediaControls
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Theme.scaled(10)
                    visible: root.player !== null
                    property real savedVol: 1.0
                    readonly property bool isPlayerMuted: root.player && root.player.volume !== undefined && root.player.volume <= 0.01

                    // Seek -10s
                    Rectangle {
                        visible: !lockVolWrap.volOpen
                        implicitWidth: Theme.scaled(30); implicitHeight: Theme.scaled(30)
                        radius: width / 2
                        color: seekBackM.containsMouse ? Qt.alpha(Colors.primary, 0.2) : Qt.alpha(Colors.surface_container_highest, 0.55)
                        opacity: (root.player && root.player.canSeek && root.player.length > 0) ? 1.0 : 0.4
                        Text {
                            anchors.centerIn: parent
                            text: "󰒫"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(15)
                            color: seekBackM.containsMouse ? Colors.primary : Theme.text
                        }
                        MouseArea {
                            id: seekBackM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (!root.player || !root.player.canSeek || root.player.length <= 0) return;
                                if (root.player.seek) root.player.seek(-10);
                                else root.player.position = Math.max(0, Number(root.player.position || 0) - 10);
                            }
                        }
                    }

                    Rectangle {
                        implicitWidth: Theme.scaled(32); implicitHeight: Theme.scaled(32)
                        radius: width / 2
                        color: prevM.containsMouse ? Qt.alpha(Colors.primary, 0.2) : Qt.alpha(Colors.surface_container_highest, 0.55)
                        opacity: (root.player && root.player.canGoPrevious) ? 1.0 : 0.45
                        Text {
                            anchors.centerIn: parent
                            text: "󰒮"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(15)
                            color: prevM.containsMouse ? Colors.primary : Theme.text
                        }
                        MouseArea {
                            id: prevM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (root.player && root.player.canGoPrevious) root.player.previous()
                        }
                    }

                    Rectangle {
                        implicitWidth: Theme.scaled(42); implicitHeight: Theme.scaled(36)
                        radius: MediaPlayerService.isActuallyPlaying ? Theme.scaled(12) : width / 2
                        color: Colors.primary
                        scale: playM.pressed ? 0.92 : 1.0
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on scale { NumberAnimation { duration: Theme.animInstant } }
                        Text {
                            anchors.centerIn: parent
                            text: MediaPlayerService.isActuallyPlaying ? "󰏤" : "󰐊"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(17)
                            color: Colors.on_primary
                        }
                        MouseArea {
                            id: playM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (!root.player) return;
                                if (MediaPlayerService.isActuallyPlaying) root.player.pause();
                                else root.player.play();
                            }
                        }
                    }

                    Rectangle {
                        implicitWidth: Theme.scaled(32); implicitHeight: Theme.scaled(32)
                        radius: width / 2
                        color: nextM.containsMouse ? Qt.alpha(Colors.primary, 0.2) : Qt.alpha(Colors.surface_container_highest, 0.55)
                        opacity: (root.player && root.player.canGoNext) ? 1.0 : 0.45
                        Text {
                            anchors.centerIn: parent
                            text: "󰒭"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(15)
                            color: nextM.containsMouse ? Colors.primary : Theme.text
                        }
                        MouseArea {
                            id: nextM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (root.player && root.player.canGoNext) root.player.next()
                        }
                    }

                    // Seek +10s
                    Rectangle {
                        visible: !lockVolWrap.volOpen
                        implicitWidth: Theme.scaled(30); implicitHeight: Theme.scaled(30)
                        radius: width / 2
                        color: seekFwdM.containsMouse ? Qt.alpha(Colors.primary, 0.2) : Qt.alpha(Colors.surface_container_highest, 0.55)
                        opacity: (root.player && root.player.canSeek && root.player.length > 0) ? 1.0 : 0.4
                        Text {
                            anchors.centerIn: parent
                            text: "󰒬"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(15)
                            color: seekFwdM.containsMouse ? Colors.primary : Theme.text
                        }
                        MouseArea {
                            id: seekFwdM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (!root.player || !root.player.canSeek || root.player.length <= 0) return;
                                if (root.player.seek) root.player.seek(10);
                                else root.player.position = Math.min(root.player.length, Number(root.player.position || 0) + 10);
                            }
                        }
                    }

                    // Player Volume button (mute/unmute player) + inline horizontal slider
                    RowLayout {
                        id: lockVolWrap
                        spacing: volOpen ? Theme.scaled(6) : 0
                        readonly property bool canVol: root.player !== null && root.player.volume !== undefined
                        readonly property real playerVol: canVol ? Math.max(0, Math.min(1, Number(root.player.volume))) : 1.0
                        readonly property bool isHoveringAny: canVol && (volBtnM.containsMouse || volDragM.containsMouse || volDragM.pressed)
                        property bool volOpen: false
                        onIsHoveringAnyChanged: {
                            if (isHoveringAny) {
                                volCloseTimer.stop();
                                volOpen = true;
                            } else {
                                volCloseTimer.restart();
                            }
                        }
                        Timer {
                            id: volCloseTimer
                            interval: 260
                            onTriggered: if (!lockVolWrap.isHoveringAny) lockVolWrap.volOpen = false
                        }

                        Rectangle {
                            implicitWidth: Theme.scaled(30); implicitHeight: Theme.scaled(30)
                            radius: width / 2
                            opacity: lockVolWrap.canVol ? 1.0 : 0.4
                            color: lockVolWrap.volOpen ? Qt.alpha(Colors.primary, 0.2) : Qt.alpha(Colors.surface_container_highest, 0.55)
                            Text {
                                anchors.centerIn: parent
                                text: lockMediaControls.isPlayerMuted ? "󰖁" : (lockVolWrap.playerVol < 0.5 ? "󰖀" : "󰕾")
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.scaled(14)
                                color: lockMediaControls.isPlayerMuted ? Theme.subtext0 : (lockVolWrap.volOpen ? Colors.primary : Theme.text)
                            }
                            MouseArea {
                                id: volBtnM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: lockVolWrap.canVol ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (!lockVolWrap.canVol) return;
                                    if (root.player.volume > 0.01) {
                                        lockMediaControls.savedVol = root.player.volume;
                                        root.player.volume = 0;
                                    } else {
                                        root.player.volume = lockMediaControls.savedVol > 0.05 ? lockMediaControls.savedVol : 1.0;
                                    }
                                }
                            }
                        }

                        // Inline Horizontal Slider
                        Rectangle {
                            visible: implicitWidth > 1
                            implicitWidth: lockVolWrap.volOpen ? Theme.scaled(86) : 0
                            implicitHeight: Theme.scaled(26)
                            radius: height / 2
                            clip: true
                            color: Qt.alpha(Colors.surface_container_highest, 0.72)
                            border.color: Theme.glassBorder
                            border.width: 1
                            Behavior on implicitWidth { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: Math.max(Theme.scaled(8), parent.width * lockVolWrap.playerVol)
                                radius: parent.radius
                                color: Qt.alpha(Colors.primary, 0.45)
                            }

                            MouseArea {
                                id: volDragM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                function applyX(mx) {
                                    if (!lockVolWrap.canVol) return;
                                    let ratio = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                                    root.player.volume = ratio;
                                }
                                onPressed: (mouse) => applyX(mouse.x)
                                onPositionChanged: (mouse) => { if (pressed) applyX(mouse.x); }
                            }
                        }
                    }
                }
            }

            // ---- Idle Fallback View (when no media is playing) ----
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.scaled(16)
                spacing: Theme.scaled(10)
                visible: root.player === null && mediaCard.effectiveIdleWidget !== "hide"

                // 1) Git Commit Monthly Heatmap
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Theme.scaled(10)
                    visible: mediaCard.effectiveIdleWidget === "commits"

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.scaled(8)
                        Text {
                            text: "󰊢"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(16)
                            color: Colors.primary
                        }
                        Text {
                            text: "30D COMMITS · " + mediaCard.gitRepoName.toUpperCase()
                            color: Theme.subtext0
                            font.pixelSize: Theme.scaled(10)
                            font.weight: Font.DemiBold
                            font.letterSpacing: 0.8
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            text: mediaCard.gitTotal
                            color: Colors.primary
                            font.pixelSize: Theme.scaled(14)
                            font.weight: Font.Bold
                            font.family: Theme.monoFont
                        }
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        columns: 6
                        rowSpacing: Theme.scaled(6)
                        columnSpacing: Theme.scaled(6)

                        Repeater {
                            model: mediaCard.gitDays.length > 0 ? mediaCard.gitDays : 30
                            delegate: Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: Theme.scaled(6)
                                readonly property int cnt: (typeof modelData === "object" && modelData) ? (modelData.count || 0) : 0
                                color: cnt === 0
                                    ? Qt.rgba(255, 255, 255, 0.06)
                                    : Qt.alpha(Colors.primary, Math.min(1.0, 0.28 + cnt * 0.22))
                                border.color: cnt > 0 ? Qt.alpha(Colors.primary, 0.35) : Qt.rgba(255, 255, 255, 0.05)
                                border.width: 1
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Text {
                            text: mediaCard.gitActiveDays + " active days"
                            color: Theme.subtext0
                            font.pixelSize: Theme.scaled(10.5)
                        }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: "No media playing"
                            color: Theme.subtext0
                            font.pixelSize: Theme.scaled(10)
                            opacity: 0.7
                        }
                    }
                }

                // 2) Daily Quote
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: mediaCard.effectiveIdleWidget === "quote"

                    // Subtle decorative watermark quote glyph
                    Text {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.topMargin: Theme.scaled(12)
                        anchors.rightMargin: Theme.scaled(4)
                        text: "”"
                        font.pixelSize: Theme.scaled(96)
                        font.weight: Font.Bold
                        color: Colors.primary
                        opacity: 0.08
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: Theme.scaled(10)

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.scaled(8)
                            Text {
                                text: "󰝗"
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.scaled(15)
                                color: Colors.primary
                            }
                            Text {
                                text: "DAILY QUOTE"
                                color: Theme.subtext0
                                font.pixelSize: Theme.scaled(10)
                                font.weight: Font.DemiBold
                                font.letterSpacing: 1
                            }
                            Item { Layout.fillWidth: true }
                            Rectangle {
                                implicitWidth: tagLbl.implicitWidth + Theme.scaled(12)
                                implicitHeight: Theme.scaled(18)
                                radius: height / 2
                                color: Qt.alpha(Colors.primary, 0.16)
                                border.color: Qt.alpha(Colors.primary, 0.32)
                                border.width: 1
                                Text {
                                    id: tagLbl
                                    anchors.centerIn: parent
                                    text: mediaCard.quotes[mediaCard.quoteIdx].tag
                                    color: Colors.primary
                                    font.pixelSize: Theme.scaled(8.5)
                                    font.weight: Font.Bold
                                    font.letterSpacing: 0.6
                                }
                            }
                        }

                        // Framed quote block with accent bar
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Theme.scaled(14)
                            color: Qt.alpha(Colors.surface_container_high, 0.38)
                            border.color: Theme.glassBorder
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: Theme.scaled(14)
                                spacing: Theme.scaled(12)

                                Rectangle {
                                    Layout.fillHeight: true
                                    Layout.topMargin: Theme.scaled(2)
                                    Layout.bottomMargin: Theme.scaled(2)
                                    implicitWidth: Theme.scaled(3)
                                    radius: width / 2
                                    color: Colors.primary
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    spacing: Theme.scaled(8)

                                    Item { Layout.fillHeight: true }

                                    Text {
                                        Layout.fillWidth: true
                                        text: "“" + mediaCard.quotes[mediaCard.quoteIdx].text + "”"
                                        color: Theme.text
                                        font.pixelSize: Theme.scaled(13.5)
                                        font.weight: Font.Medium
                                        wrapMode: Text.WordWrap
                                        lineHeight: 1.38
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: "— " + mediaCard.quotes[mediaCard.quoteIdx].author
                                        color: Colors.primary
                                        font.pixelSize: Theme.scaled(11)
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Item { Layout.fillHeight: true }
                                }
                            }
                        }

                        // Footer bar: status + shuffle button
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.scaled(8)

                            Text {
                                text: "󰎈  Idle · " + (mediaCard.quoteIdx + 1) + "/" + mediaCard.quotes.length
                                font.family: Theme.iconFont
                                color: Theme.subtext0
                                font.pixelSize: Theme.scaled(10)
                                opacity: 0.75
                            }

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                implicitWidth: nextQRow.implicitWidth + Theme.scaled(16)
                                implicitHeight: Theme.scaled(24)
                                radius: height / 2
                                color: nextQM.containsMouse ? Qt.alpha(Colors.primary, 0.22) : Qt.alpha(Colors.surface_container_highest, 0.55)
                                border.color: nextQM.containsMouse ? Qt.alpha(Colors.primary, 0.45) : Theme.glassBorder
                                border.width: 1

                                RowLayout {
                                    id: nextQRow
                                    anchors.centerIn: parent
                                    spacing: Theme.scaled(5)
                                    Text {
                                        text: "󰑐"
                                        font.family: Theme.iconFont
                                        font.pixelSize: Theme.scaled(11)
                                        color: nextQM.containsMouse ? Colors.primary : Theme.subtext0
                                    }
                                    Text {
                                        text: "Next"
                                        color: nextQM.containsMouse ? Colors.primary : Theme.text
                                        font.pixelSize: Theme.scaled(10)
                                        font.weight: Font.DemiBold
                                    }
                                }

                                MouseArea {
                                    id: nextQM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: mediaCard.quoteIdx = (mediaCard.quoteIdx + 1) % mediaCard.quotes.length
                                }
                            }
                        }
                    }
                }

                // 3) Day / Month / Year Progress
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Theme.scaled(10)
                    visible: mediaCard.effectiveIdleWidget === "countdown"

                    readonly property real dayFrac: (clock.date.getHours() * 60 + clock.date.getMinutes()) / 1440.0
                    readonly property real monthDays: new Date(clock.date.getFullYear(), clock.date.getMonth() + 1, 0).getDate()
                    readonly property real monthFrac: clock.date.getDate() / Math.max(1, monthDays)
                    readonly property real yearFrac: (Math.floor((clock.date - new Date(clock.date.getFullYear(), 0, 0)) / 86400000)) / 365.0

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.scaled(8)
                        Text {
                            text: "󰔚"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(16)
                            color: Colors.primary
                        }
                        Text {
                            text: "TIME PROGRESS"
                            color: Theme.subtext0
                            font.pixelSize: Theme.scaled(10)
                            font.weight: Font.DemiBold
                            font.letterSpacing: 1
                        }
                    }

                    Repeater {
                        model: [
                            { label: "Today", p: parent.dayFrac, col: Colors.primary },
                            { label: "This Month", p: parent.monthFrac, col: Theme.lavender },
                            { label: "This Year", p: parent.yearFrac, col: Theme.peach }
                        ]
                        ColumnLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: Theme.scaled(4)
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: modelData ? (modelData.label || "") : ""; color: Theme.subtext0; font.pixelSize: Theme.scaled(11) }
                                Item { Layout.fillWidth: true }
                                Text { text: modelData ? (Math.round((modelData.p || 0) * 100) + "%") : "0%"; color: Theme.text; font.pixelSize: Theme.scaled(11); font.weight: Font.DemiBold; font.family: Theme.monoFont }
                            }
                            SquigglyLine {
                                Layout.fillWidth: true
                                implicitHeight: Theme.scaled(10)
                                progress: modelData ? Math.max(0, Math.min(1, modelData.p || 0)) : 0
                                active: LockService.locked && modelData && modelData.p > 0
                                activeColor: (modelData && modelData.col) ? modelData.col : Colors.primary
                                trackColor: Qt.rgba(255, 255, 255, 0.10)
                                strokeWidth: Theme.scaled(2.4)
                                trackWidth: Theme.scaled(2.0)
                                waveAmplitude: Theme.scaled(1.3)
                                waveFrequency: 0.22
                            }
                        }
                    }
                    Item { Layout.fillHeight: true }
                }
            }
        }
    }

    // ---- Center ----------------------------------------------------------
    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: Theme.scaled(12)
        anchors.bottomMargin: Theme.scaled(12)
        width: root.centerWidth
        spacing: Theme.scaled(22)

        // Clock (12-hour format with AM/PM pill below minutes)
        RowLayout {
            id: clockRow
            visible: IdleSettings.lockShowClock
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Theme.scaled(8) * root.centerScale
            spacing: Theme.scaled(8)

            readonly property int digitSize: Math.round((ClockSettings.use24Hour ? 148 : 132) * root.centerScale)
            readonly property int rawHours: clock.date.getHours()
            readonly property int hours12: (rawHours % 12 === 0) ? 12 : (rawHours % 12)
            readonly property string hoursStr: (hours12 < 10 ? "0" : "") + hours12
            readonly property string ampmStr: rawHours >= 12 ? "PM" : "AM"

            Text {
                Layout.alignment: Qt.AlignTop
                text: ClockSettings.use24Hour ? Qt.formatDateTime(clock.date, "HH") : clockRow.hoursStr
                color: Colors.primary
                font.pixelSize: clockRow.digitSize
                font.weight: Font.DemiBold
                font.letterSpacing: -4
            }

            Text {
                text: ":"
                color: Qt.alpha(Colors.primary, 0.45)
                font.pixelSize: Math.round(clockRow.digitSize * 0.75)
                font.weight: Font.Light
                Layout.alignment: Qt.AlignTop
                Layout.topMargin: Theme.scaled(6) * root.centerScale
            }

            ColumnLayout {
                spacing: 0

                Text {
                    id: minutesText
                    text: Qt.formatDateTime(clock.date, "mm")
                    color: Colors.secondary
                    font.pixelSize: clockRow.digitSize
                    font.weight: Font.DemiBold
                    font.letterSpacing: -4
                }

                Rectangle {
                    visible: !ClockSettings.use24Hour
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: -Theme.scaled(14)
                    implicitWidth: minutesText.implicitWidth - Theme.scaled(8)
                    implicitHeight: ampm.implicitHeight + Theme.scaled(10)
                    radius: Theme.scaled(12)
                    color: Qt.alpha(Colors.surface_container_high, 0.9)

                    Text {
                        id: ampm
                        anchors.centerIn: parent
                        text: clockRow.ampmStr
                        color: Theme.text
                        font.pixelSize: Theme.scaled(18)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 2
                    }
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: Qt.formatDateTime(clock.date, "dddd • d MMM").toUpperCase()
            color: Theme.text
            font.pixelSize: Theme.scaled(15)
            font.weight: Font.DemiBold
            font.letterSpacing: 2
        }

        // Greeting + User Pill
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: greetRow.implicitWidth + Theme.scaled(18)
            height: Theme.scaled(26)
            radius: 999
            color: Qt.alpha(Colors.surface_container_high, 0.75)
            border.color: Theme.glassBorder
            border.width: 1

            Row {
                id: greetRow
                anchors.centerIn: parent
                spacing: Theme.scaled(6)
                Text {
                    text: {
                        let h = clock.date.getHours();
                        return h < 12 ? "󰖙" : (h < 18 ? "󰖕" : "󰖔");
                    }
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.scaled(12)
                    color: Colors.primary
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: {
                        let h = clock.date.getHours();
                        let g = h < 12 ? "Good morning" : (h < 18 ? "Good afternoon" : "Good evening");
                        let user = Quickshell.env("USER") || "User";
                        return g + ", " + user;
                    }
                    color: Theme.text
                    font.pixelSize: Theme.scaled(11)
                    font.weight: Font.DemiBold
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }

        // Profile picture
        Item { Layout.fillHeight: true }
        Item {
            id: pfpBox
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Theme.scaled(14) * root.centerScale
            Layout.bottomMargin: Theme.scaled(8) * root.centerScale
            readonly property int size: Math.round(root.centerWidth * 0.44)
            Layout.preferredWidth: size
            Layout.preferredHeight: size
            implicitWidth: size
            implicitHeight: size
            width: size
            height: size
            property bool hasFace: false

            Process {
                running: true
                command: ["test", "-f", PathSettings.home + "/.face"]
                onExited: (code) => pfpBox.hasFace = (code === 0)
            }

            // Outer ring border (reacts to typing & auth)
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: Qt.alpha(Colors.surface_container_highest, 0.9)
                border.color: LockService.authenticating ? Colors.secondary
                            : (LockService.buffer.length > 0 ? Colors.primary : Qt.alpha(Colors.primary, 0.55))
                border.width: LockService.buffer.length > 0 ? 3.5 : 2.5
                Behavior on border.width { NumberAnimation { duration: Theme.animInstant } }
                Behavior on border.color { ColorAnimation { duration: Theme.animInstant } }
            }

            // Fallback glyph
            Text {
                anchors.centerIn: parent
                visible: pfp.status !== Image.Ready
                text: "󰀄"
                font.family: Theme.iconFont
                font.pixelSize: parent.size / 2
                color: Colors.on_surface_variant
            }

            // Circular mask
            Rectangle {
                id: pfpMask
                anchors.fill: parent
                anchors.margins: 3
                radius: width / 2
                color: "black"
                layer.enabled: true
                visible: false
            }

            // Avatar source image
            Image {
                id: pfp
                anchors.fill: pfpMask
                source: {
                    const custom = IdleSettings.profilePicture;
                    if (custom !== "") return custom.startsWith("file://") ? custom : "file://" + custom;
                    if (pfpBox.hasFace) return "file://" + PathSettings.home + "/.face";
                    return "file://" + PathSettings.shellDir + "/pp.png";
                }
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: status === Image.Ready

                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: pfpMask
                }

                onStatusChanged: {
                    if (status === Image.Error && source.toString().endsWith("/pp.png")) {
                        source = "file://" + PathSettings.shellDir + "/pp";
                    }
                }
            }
        }

        // User identification
        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: Theme.scaled(10) * root.centerScale
            spacing: Theme.scaled(2)

            Text {
                id: userNameDisplay
                Layout.alignment: Qt.AlignHCenter
                text: Variables.user
                color: Theme.text
                font.pixelSize: Theme.scaled(20)
                font.weight: Font.DemiBold
                font.capitalization: Font.Capitalize
                font.letterSpacing: 0.5
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "@" + Variables.hostname
                color: Theme.subtext0
                font.pixelSize: Theme.scaled(12)
                font.weight: Font.Medium
                opacity: 0.75
            }
        }

        // Password pill
        Rectangle {
            id: field
            property bool revealPassword: false
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Math.round(root.centerWidth * 0.85)
            implicitHeight: Theme.scaled(48)
            radius: height / 2
            clip: true
            color: Qt.alpha(Colors.surface_container_high, 0.95)
            border.width: 2
            border.color: {
                if (LockService.state === LockService.State.Failed || LockService.state === LockService.State.MaxTries) return Colors.error;
                if (LockService.authenticating) return Colors.primary;
                return "transparent";
            }
            Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

            // A failed attempt shakes the field.
            transform: Translate { id: shake }
            SequentialAnimation {
                id: shakeAnim
                NumberAnimation { target: shake; property: "x"; to: -10; duration: 50 }
                NumberAnimation { target: shake; property: "x"; to: 10; duration: 50 }
                NumberAnimation { target: shake; property: "x"; to: -6; duration: 50 }
                NumberAnimation { target: shake; property: "x"; to: 6; duration: 50 }
                NumberAnimation { target: shake; property: "x"; to: 0; duration: 50 }
            }
            Connections {
                target: LockService
                function onFlash() { shakeAnim.restart(); field.revealPassword = false; }
                function onUnlockRequested() { field.revealPassword = false; }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.scaled(16)
                anchors.rightMargin: Theme.scaled(8)
                spacing: Theme.scaled(8)

                Text {
                    text: LockService.authenticating ? "󰔟" : "󰌾"
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.scaled(18)
                    color: Colors.on_surface_variant
                    RotationAnimation on rotation { running: LockService.authenticating; from: 0; to: 360; duration: 1000; loops: Animation.Infinite }
                }

                // Password input: dots or cleartext
                Item {
                    id: inputContainer
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        visible: LockService.buffer.length === 0
                        text: "Enter password"
                        color: Colors.on_surface_variant
                        font.pixelSize: Theme.scaled(14)
                    }

                    // Dots (when not revealed)
                    Row {
                        id: dotsRow
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.min(0, inputContainer.width - width)
                        spacing: Theme.scaled(5)
                        visible: !field.revealPassword && LockService.buffer.length > 0
                        Repeater {
                            model: LockService.buffer.length
                            Rectangle {
                                width: Theme.scaled(9); height: width; radius: width / 2
                                color: Theme.text
                                scale: 0
                                Component.onCompleted: scale = 1
                                Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutBack } }
                            }
                        }
                    }

                    // Cleartext (when revealed via eye button)
                    Text {
                        id: clearText
                        anchors.verticalCenter: parent.verticalCenter
                        x: Math.min(0, inputContainer.width - width)
                        width: implicitWidth
                        visible: field.revealPassword && LockService.buffer.length > 0
                        text: LockService.buffer
                        color: Theme.text
                        font.pixelSize: Theme.scaled(15)
                        font.family: "JetBrains Mono"
                        font.weight: Font.DemiBold
                        elide: Text.ElideNone
                    }
                }

                // Eye toggle button (show/hide password)
                Rectangle {
                    visible: LockService.buffer.length > 0
                    Layout.preferredWidth: Theme.scaled(32)
                    Layout.preferredHeight: Theme.scaled(32)
                    implicitWidth: Theme.scaled(32)
                    implicitHeight: Theme.scaled(32)
                    radius: width / 2
                    color: eyeMouse.containsMouse ? Qt.alpha(Colors.primary, 0.15) : "transparent"
                    scale: eyeMouse.pressed ? 0.92 : 1.0
                    Behavior on scale { NumberAnimation { duration: Theme.animInstant } }
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }

                    Text {
                        anchors.centerIn: parent
                        text: field.revealPassword ? "󰈉" : "󰈈"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(16)
                        color: field.revealPassword ? Colors.primary : (eyeMouse.containsMouse ? Theme.text : Colors.on_surface_variant)
                    }

                    MouseArea {
                        id: eyeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: field.revealPassword = !field.revealPassword
                    }
                }

                // Submit button
                Rectangle {
                    Layout.preferredWidth: Theme.scaled(34)
                    Layout.preferredHeight: Theme.scaled(34)
                    implicitWidth: Theme.scaled(34)
                    implicitHeight: Theme.scaled(34)
                    radius: width / 2
                    color: LockService.buffer.length > 0 ? Colors.primary : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                    Text {
                        anchors.centerIn: parent
                        text: "󰌑"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(16)
                        color: LockService.buffer.length > 0 ? Colors.on_primary : Colors.on_surface_variant
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: LockService.buffer.length > 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: LockService.submit()
                    }
                }
            }
        }

        // State message
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: {
                if (LockService.message !== "") return LockService.message;
                switch (LockService.state) {
                case LockService.State.Failed: return "Incorrect password";
                case LockService.State.Error: return "Authentication error";
                case LockService.State.MaxTries: return "Too many attempts";
                }
                return LockService.authenticating ? "Checking…" : (CaffeineService.active ? "Caffeine is on" : "");
            }
            color: (LockService.state === LockService.State.None) ? Colors.on_surface_variant : Colors.error
            font.pixelSize: Theme.scaled(12)
            opacity: text === "" ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
        }

        Item { Layout.fillHeight: true }

        Connections {
            target: LockService
            function onEscapePressed() {
                sessionContainer.sessionExpanded = false;
            }
        }

        // Quick Status Strip (Wi-Fi, Volume, Battery, DND, Caffeine)
        Flow {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: root.centerWidth
            spacing: Theme.scaled(6)

            // Wi-Fi Pill
            Rectangle {
                visible: HardwareService.hasWifi
                width: wifiPillRow.implicitWidth + Theme.scaled(14)
                height: Theme.scaled(24)
                radius: 999
                color: Qt.alpha(Colors.surface_container_high, 0.75)
                border.color: Theme.glassBorder
                border.width: 1
                Row {
                    id: wifiPillRow
                    anchors.centerIn: parent
                    spacing: Theme.scaled(5)
                    Text {
                        text: WifiService.currentSsid !== "" ? "󰤨" : "󰤭"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(11)
                        color: WifiService.currentSsid !== "" ? Colors.primary : Theme.subtext2
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: WifiService.currentSsid !== "" ? WifiService.currentSsid : "Offline"
                        color: Theme.text
                        font.pixelSize: Theme.scaled(10)
                        font.weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            // Volume Pill (clickable mute toggle)
            Rectangle {
                width: volPillRow.implicitWidth + Theme.scaled(14)
                height: Theme.scaled(24)
                radius: 999
                color: volPillM.containsMouse ? Qt.alpha(Colors.primary, 0.16) : Qt.alpha(Colors.surface_container_high, 0.75)
                border.color: Theme.glassBorder
                border.width: 1
                Row {
                    id: volPillRow
                    anchors.centerIn: parent
                    spacing: Theme.scaled(5)
                    Text {
                        text: VolumeService.muted ? Theme.volMute : (VolumeService.outputVolume > 50 ? Theme.volHigh : Theme.volMid)
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(11)
                        color: VolumeService.muted ? Colors.error : Colors.primary
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: VolumeService.muted ? "Muted" : (VolumeService.outputVolume + "%")
                        color: Theme.text
                        font.pixelSize: Theme.scaled(10)
                        font.weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                MouseArea {
                    id: volPillM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: VolumeService.toggleMute()
                }
            }

            Rectangle {
                visible: HardwareService.hasBattery && BatteryService.percentage >= 0
                width: batPillRow.implicitWidth + Theme.scaled(14)
                height: Theme.scaled(24)
                radius: 999
                color: Qt.alpha(Colors.surface_container_high, 0.75)
                border.color: Theme.glassBorder
                border.width: 1
                Row {
                    id: batPillRow
                    anchors.centerIn: parent
                    spacing: Theme.scaled(5)
                    Text {
                        text: Theme.batteryIcon(BatteryService.percentage, BatteryService.status === "charging")
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(12)
                        color: Theme.batteryColorFor(BatteryService.percentage, BatteryService.status === "charging")
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: BatteryService.percentage + "%"
                        color: Theme.text
                        font.pixelSize: Theme.scaled(10)
                        font.weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            Rectangle {
                width: dndLockRow.implicitWidth + Theme.scaled(14)
                height: Theme.scaled(24)
                radius: 999
                color: PowerToolsService.dnd ? Qt.alpha(Colors.primary, 0.2) : Qt.alpha(Colors.surface_container_high, 0.75)
                border.color: PowerToolsService.dnd ? Qt.alpha(Colors.primary, 0.4) : Theme.glassBorder
                border.width: 1
                Row {
                    id: dndLockRow
                    anchors.centerIn: parent
                    spacing: Theme.scaled(4)
                    Text { text: PowerToolsService.dnd ? "󰂛" : "󰂚"; font.family: Theme.iconFont; font.pixelSize: Theme.scaled(11); color: PowerToolsService.dnd ? Colors.primary : Theme.subtext0; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: "DND"; color: PowerToolsService.dnd ? Colors.primary : Theme.subtext0; font.pixelSize: Theme.scaled(10); font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: PowerToolsService.toggleDnd()
                }
            }

            Rectangle {
                visible: CaffeineService.active
                width: cafLockRow.implicitWidth + Theme.scaled(14)
                height: Theme.scaled(24)
                radius: 999
                color: Qt.alpha(Colors.secondary, 0.16)
                border.color: Qt.alpha(Colors.secondary, 0.35)
                border.width: 1
                Row {
                    id: cafLockRow
                    anchors.centerIn: parent
                    spacing: Theme.scaled(4)
                    Text { text: "󰅶"; font.family: Theme.iconFont; font.pixelSize: Theme.scaled(11); color: Colors.secondary; anchors.verticalCenter: parent.verticalCenter }
                    Text { text: "Caffeine"; color: Colors.secondary; font.pixelSize: Theme.scaled(10); font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
                }
            }
        }

        // Session Actions container (Pill button with upwards popup: Sleep, Restart, Power Off)
        Item {
            id: sessionContainer
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: Theme.scaled(4) * root.centerScale
            implicitHeight: sessionBtn.implicitHeight
            implicitWidth: sessionBtn.implicitWidth
            z: 30

            property bool sessionExpanded: false
            property string sessionStatus: ""

            // Pop-up menu anchored ABOVE the session button ("popup not right not down")
            Rectangle {
                id: sessionPopup
                anchors.bottom: sessionBtn.top
                anchors.bottomMargin: Theme.scaled(10)
                anchors.horizontalCenter: sessionBtn.horizontalCenter
                implicitHeight: popupRow.implicitHeight + Theme.scaled(16)
                implicitWidth: popupRow.implicitWidth + Theme.scaled(20)
                radius: Theme.scaled(18)
                color: Qt.alpha(Colors.surface_container_highest, 0.98)
                border.color: Theme.glassBorder
                border.width: 1
                clip: true
                visible: opacity > 0
                opacity: sessionContainer.sessionExpanded ? 1 : 0
                scale: sessionContainer.sessionExpanded ? 1.0 : 0.88
                transformOrigin: Item.Bottom

                Behavior on opacity { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutBack; easing.overshoot: 1.15 } }

                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    blurMax: 20
                    shadowColor: Qt.rgba(0, 0, 0, 0.45)
                    shadowVerticalOffset: 4
                }

                RowLayout {
                    id: popupRow
                    anchors.centerIn: parent
                    spacing: Theme.scaled(8)

                    Repeater {
                        model: [
                            { id: "sleep",   icon: "󰤄", label: "Sleep",     cmd: "systemctl suspend",  accent: Theme.lavender, status: "Suspending…" },
                            { id: "restart", icon: "󰑐", label: "Restart",   cmd: "systemctl reboot",   accent: Theme.blue,     status: "Restarting…" },
                            { id: "power",   icon: "󰐥", label: "Power Off", cmd: "systemctl poweroff", accent: Theme.powerRed, status: "Shutting down…" }
                        ]

                        delegate: Rectangle {
                            id: actBtn
                            implicitHeight: Theme.scaled(32)
                            implicitWidth: actContent.implicitWidth + Theme.scaled(20)
                            radius: height / 2
                            color: actMouse.containsMouse ? Qt.alpha(modelData.accent, 0.25) : Qt.alpha(Colors.surface_container, 0.75)
                            border.color: actMouse.containsMouse ? modelData.accent : Theme.glassBorder
                            border.width: 1
                            scale: actMouse.pressed ? 0.93 : 1.0
                            Behavior on scale { NumberAnimation { duration: Theme.animInstant } }
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }
                            Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

                            RowLayout {
                                id: actContent
                                anchors.centerIn: parent
                                spacing: Theme.scaled(6)

                                Text {
                                    text: modelData.icon
                                    font.family: Theme.iconFont
                                    font.pixelSize: Theme.scaled(14)
                                    color: actMouse.containsMouse ? modelData.accent : Theme.text
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Text {
                                    text: modelData.label
                                    font.pixelSize: Theme.scaled(12)
                                    font.weight: Font.DemiBold
                                    color: actMouse.containsMouse ? Theme.text : Theme.subtext0
                                    Layout.alignment: Qt.AlignVCenter
                                }
                            }

                            MouseArea {
                                id: actMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    sessionContainer.sessionStatus = modelData.status;
                                    sessionContainer.sessionExpanded = false;
                                    PowerToolsService.runSessionCommand(modelData.cmd);
                                }
                            }
                        }
                    }

                    // Close popup button
                    Rectangle {
                        implicitWidth: Theme.scaled(28)
                        implicitHeight: Theme.scaled(28)
                        radius: width / 2
                        color: closeMouse.containsMouse ? Qt.alpha(Colors.error, 0.22) : "transparent"
                        border.color: Theme.glassBorder
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "󰅖"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(11)
                            color: closeMouse.containsMouse ? Colors.error : Theme.subtext0
                        }

                        MouseArea {
                            id: closeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: sessionContainer.sessionExpanded = false
                        }
                    }
                }
            }

            // Fixed Session button trigger: [ 󰐥  Session  󰅀 ]
            Rectangle {
                id: sessionBtn
                implicitHeight: Theme.scaled(36)
                implicitWidth: collapsedBtnLayout.implicitWidth + Theme.scaled(24)
                radius: height / 2
                color: sessionBtnMouse.containsMouse
                       ? Qt.alpha(Colors.surface_container_highest, 0.95)
                       : Qt.alpha(Colors.surface_container_high, 0.85)
                border.color: sessionContainer.sessionExpanded ? Qt.alpha(Colors.primary, 0.6) : Theme.glassBorder
                border.width: 1

                Behavior on color { ColorAnimation { duration: Theme.animFast } }
                Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

                RowLayout {
                    id: collapsedBtnLayout
                    anchors.centerIn: parent
                    spacing: Theme.scaled(8)

                    Text {
                        text: "󰐥"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(15)
                        color: Colors.primary
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: sessionContainer.sessionStatus !== "" ? sessionContainer.sessionStatus : "Session"
                        color: Theme.text
                        font.pixelSize: Theme.scaled(12)
                        font.weight: Font.DemiBold
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: "󰅀"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(12)
                        color: Theme.subtext0
                        visible: sessionContainer.sessionStatus === ""
                        rotation: sessionContainer.sessionExpanded ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutBack } }
                        Layout.alignment: Qt.AlignVCenter
                    }
                }

                MouseArea {
                    id: sessionBtnMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sessionContainer.sessionExpanded = !sessionContainer.sessionExpanded
                }
            }
        }

        Process { id: sessionActionProc }

        SystemClock { id: clock; precision: SystemClock.Minutes }
    }

    // ---- Right: resources (top-right), notifications (bottom-right) ----
    ColumnLayout {
        id: rightCol
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: root.sideWidth
        spacing: Theme.scaled(14)
        transform: Translate {
            x: root.opacity < 0.1 ? Theme.scaled(36) : 0
            Behavior on x { NumberAnimation { duration: Theme.animSlow; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
        }

        Rectangle {
            id: resCard
            visible: IdleSettings.lockShowSystem
            Layout.fillWidth: true
            implicitHeight: resCol.implicitHeight + Theme.scaled(28)
            radius: root.panelRadius
            color: root.panelColor
            border.color: Theme.glassBorder
            border.width: 1

            ColumnLayout {
                id: resCol
                anchors.fill: parent
                anchors.margins: Theme.scaled(14)
                spacing: Theme.scaled(10)

                // Header with RAM & Load summary
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.scaled(6)

                    Text {
                        text: "󰍛"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(14)
                        color: Colors.primary
                    }

                    Text {
                        text: "SYSTEM"
                        color: Theme.subtext0
                        font.pixelSize: Theme.scaled(10)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        visible: ResourceService.memTotalGb > 0
                        text: ResourceService.memUsedGb.toFixed(1) + " / " + ResourceService.memTotalGb.toFixed(0) + " GB"
                        color: Theme.subtext1
                        font.pixelSize: Theme.scaled(9.5)
                        font.weight: Font.DemiBold
                    }
                }

                // Clean Sleek Progress Rows
                Repeater {
                    model: [
                        { key: "cpu", icon: "󰍛", label: "CPU", unit: "%", col: Theme.cpuColor, max: 100 },
                        { key: "mem", icon: "󰘚", label: "Memory", unit: "%", col: Theme.memColor, max: 100 },
                        { key: "temp", icon: "󰔏", label: "Temp", unit: "°C", col: Theme.tempColor, max: 100 },
                        { key: "fs", icon: "󰋊", label: "Disk", unit: "%", col: Colors.secondary, max: 100 }
                    ]

                    ColumnLayout {
                        required property var modelData
                        Layout.fillWidth: true
                        spacing: Theme.scaled(4)

                        readonly property real liveValue: {
                            if (modelData.key === "cpu") return ResourceService.cpu;
                            if (modelData.key === "mem") return ResourceService.mem;
                            if (modelData.key === "temp") return ResourceService.temp;
                            if (modelData.key === "fs") return ResourceService.fs;
                            return 0;
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.scaled(6)

                            Text {
                                text: modelData.icon
                                font.family: Theme.iconFont
                                font.pixelSize: Theme.scaled(13)
                                color: modelData.col
                            }

                            Text {
                                text: modelData.label
                                color: Theme.text
                                font.pixelSize: Theme.scaled(11)
                                font.weight: Font.DemiBold
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                text: Math.round(liveValue) + modelData.unit
                                color: Theme.text
                                font.pixelSize: Theme.scaled(11)
                                font.weight: Font.DemiBold
                            }
                        }

                        SquigglyLine {
                            Layout.fillWidth: true
                            implicitHeight: Theme.scaled(10)
                            progress: Math.max(0, Math.min(1, liveValue / modelData.max))
                            active: LockService.locked && liveValue > 0
                            activeColor: modelData.col
                            trackColor: Qt.rgba(255, 255, 255, 0.10)
                            strokeWidth: Theme.scaled(2.4)
                            trackWidth: Theme.scaled(2.0)
                            waveAmplitude: Theme.scaled(1.3)
                            waveFrequency: 0.22
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        // Screen Time & Usage Card (opposite Pixel Snake, below SYSTEM)
        Rectangle {
            id: screenTimeCard
            visible: WidgetSettings.enableScreenTime && IdleSettings.lockShowScreenTime
            Layout.fillWidth: true
            implicitHeight: stCol.implicitHeight + Theme.scaled(26)
            radius: root.panelRadius
            color: root.panelColor
            border.color: Theme.glassBorder
            border.width: 1
            clip: true

            ColumnLayout {
                id: stCol
                anchors.fill: parent
                anchors.margins: Theme.scaled(14)
                spacing: Theme.scaled(10)

                // Header Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.scaled(6)

                    Text {
                        text: "󰥔"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(14)
                        color: Colors.primary
                    }

                    Text {
                        text: "SCREEN TIME"
                        color: Theme.subtext0
                        font.pixelSize: Theme.scaled(10)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        implicitWidth: todayPillLbl.implicitWidth + Theme.scaled(12)
                        implicitHeight: Theme.scaled(18)
                        radius: height / 2
                        color: Qt.rgba(Colors.primary.r, Colors.primary.g, Colors.primary.b, 0.16)
                        border.color: Qt.rgba(Colors.primary.r, Colors.primary.g, Colors.primary.b, 0.32)
                        border.width: 1

                        Text {
                            id: todayPillLbl
                            anchors.centerIn: parent
                            text: "TODAY"
                            font.pixelSize: Theme.scaled(8.5)
                            font.weight: Font.Bold
                            font.letterSpacing: 0.6
                            color: Colors.primary
                        }
                    }
                }

                // Hero Usage + Daily Progress Bar
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.scaled(6)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.scaled(6)

                        Text {
                            text: ScreenTimeService.todayFormatted
                            color: Theme.text
                            font.pixelSize: Theme.scaled(21)
                            font.weight: Font.Bold
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: "/ 24h  (" + Math.round(ScreenTimeService.dailyProgress * 100) + "%)"
                            color: Theme.subtext0
                            font.pixelSize: Theme.scaled(10)
                            font.weight: Font.Medium
                            Layout.alignment: Qt.AlignBottom
                            Layout.bottomMargin: Theme.scaled(3)
                        }
                    }

                    SquigglyLine {
                        Layout.fillWidth: true
                        implicitHeight: Theme.scaled(10)
                        progress: Math.max(0, Math.min(1, ScreenTimeService.dailyProgress))
                        active: LockService.locked && ScreenTimeService.dailyProgress > 0
                        activeColor: Colors.primary
                        trackColor: Qt.rgba(255, 255, 255, 0.10)
                        strokeWidth: Theme.scaled(2.4)
                        trackWidth: Theme.scaled(2.0)
                        waveAmplitude: Theme.scaled(1.3)
                        waveFrequency: 0.22
                    }
                }

                // 2-Column Mini Stat Tiles: Uptime & Session
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.scaled(8)

                    Repeater {
                        model: [
                            { icon: "󰔟", label: "Uptime",  val: ScreenTimeService.uptimeFormatted,  col: Theme.blue },
                            { icon: "󰍹", label: "Session", val: ScreenTimeService.sessionFormatted, col: Theme.lavender }
                        ]

                        Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: tileCol.implicitHeight + Theme.scaled(12)
                            radius: Theme.scaled(10)
                            color: Qt.rgba(255, 255, 255, 0.05)
                            border.color: Qt.rgba(255, 255, 255, 0.08)
                            border.width: 1

                            ColumnLayout {
                                id: tileCol
                                anchors.fill: parent
                                anchors.margins: Theme.scaled(8)
                                spacing: Theme.scaled(2)

                                RowLayout {
                                    spacing: Theme.scaled(4)
                                    Text {
                                        text: modelData.icon
                                        font.family: Theme.iconFont
                                        font.pixelSize: Theme.scaled(11)
                                        color: modelData.col
                                    }
                                    Text {
                                        text: modelData.label
                                        color: Theme.subtext0
                                        font.pixelSize: Theme.scaled(9.5)
                                        font.weight: Font.Medium
                                    }
                                }

                                Text {
                                    text: modelData.val
                                    color: Theme.text
                                    font.pixelSize: Theme.scaled(12.5)
                                    font.weight: Font.DemiBold
                                }
                            }
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        Rectangle {
            id: notifCard
            visible: IdleSettings.lockShowNotifications
            Layout.fillWidth: true
            Layout.preferredHeight: notifCount > 0 ? Math.min(Theme.scaled(310), Math.max(Theme.scaled(190), root.height * 0.36)) : Theme.scaled(175)
            radius: root.panelRadius
            color: root.panelColor
            border.color: Theme.glassBorder
            border.width: 1
            clip: true

            readonly property int notifCount: NotificationService.notifications.count

            ColumnLayout {
                anchors.fill: parent
                anchors.topMargin: Theme.scaled(12)
                anchors.bottomMargin: Theme.scaled(14)
                anchors.leftMargin: Theme.scaled(16)
                anchors.rightMargin: Theme.scaled(16)
                spacing: Theme.scaled(10)

                // Header Row
                RowLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    spacing: Theme.scaled(8)

                    Text {
                        text: "󰂚"
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.scaled(16)
                        color: Colors.primary
                    }

                    Text {
                        text: "NOTIFICATIONS"
                        color: Theme.subtext0
                        font.pixelSize: Theme.scaled(10)
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1
                    }

                    Item { Layout.fillWidth: true }

                    // Count Badge or All Caught Up Tag
                    Rectangle {
                        implicitWidth: countBadgeText.implicitWidth + Theme.scaled(14)
                        implicitHeight: Theme.scaled(20)
                        radius: height / 2
                        color: notifCard.notifCount > 0 ? Qt.alpha(Colors.primary, 0.18) : Qt.alpha(Colors.surface_container_highest, 0.5)
                        border.color: notifCard.notifCount > 0 ? Qt.alpha(Colors.primary, 0.4) : Theme.glassBorder
                        border.width: 1

                        Text {
                            id: countBadgeText
                            anchors.centerIn: parent
                            text: notifCard.notifCount > 0 ? (notifCard.notifCount + " new") : "0"
                            color: notifCard.notifCount > 0 ? Colors.primary : Theme.subtext0
                            font.pixelSize: Theme.scaled(10)
                            font.weight: Font.DemiBold
                        }
                    }

                    // Clear all button (only when notifications exist)
                    Rectangle {
                        visible: notifCard.notifCount > 0
                        implicitWidth: Theme.scaled(22)
                        implicitHeight: Theme.scaled(22)
                        radius: width / 2
                        color: clearAllM.containsMouse ? Qt.alpha(Colors.error, 0.2) : Qt.alpha(Colors.surface_container_highest, 0.5)
                        border.color: Theme.glassBorder
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "󰆴"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(11)
                            color: clearAllM.containsMouse ? Colors.error : Theme.subtext0
                        }

                        MouseArea {
                            id: clearAllM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: NotificationService.clearAll()
                        }
                    }
                }

                // Notification Items List
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Theme.scaled(8)
                    visible: notifCard.notifCount > 0

                    Repeater {
                        model: Math.min(notifCard.notifCount, 3)

                        Rectangle {
                            id: itemRect
                            required property int index
                            readonly property var n: NotificationService.notifications.get(index)

                            Layout.fillWidth: true
                            implicitHeight: itemRow.implicitHeight + Theme.scaled(14)
                            radius: Theme.scaled(12)
                            color: itemM.containsMouse ? Qt.alpha(Colors.surface_container_highest, 0.75) : Qt.alpha(Colors.surface_container_high, 0.55)
                            border.color: itemM.containsMouse ? Qt.alpha(Colors.primary, 0.35) : Theme.glassBorder
                            border.width: 1
                            Behavior on color { ColorAnimation { duration: Theme.animFast } }

                            RowLayout {
                                id: itemRow
                                anchors.fill: parent
                                anchors.margins: Theme.scaled(8)
                                spacing: Theme.scaled(10)

                                // App Icon / Initials Badge
                                Rectangle {
                                    implicitWidth: Theme.scaled(28)
                                    implicitHeight: Theme.scaled(28)
                                    radius: Theme.scaled(8)
                                    color: Qt.alpha(Colors.primary, 0.18)
                                    border.color: Qt.alpha(Colors.primary, 0.3)
                                    border.width: 1

                                    Text {
                                        anchors.centerIn: parent
                                        text: (n && n.appName && n.appName.length > 0) ? n.appName.charAt(0).toUpperCase() : "󰂚"
                                        font.pixelSize: Theme.scaled(12)
                                        font.weight: Font.DemiBold
                                        color: Colors.primary
                                        font.family: (n && n.appName && n.appName.length > 0) ? "" : Theme.iconFont
                                    }
                                }

                                // Details: App name, summary, body preview
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: n ? (n.appName || "Notification") : ""
                                            color: Colors.primary
                                            font.pixelSize: Theme.scaled(11)
                                            font.weight: Font.DemiBold
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Text {
                                        text: n ? (n.summary || "") : ""
                                        color: Theme.text
                                        font.pixelSize: Theme.scaled(12)
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }

                                    Text {
                                        text: n ? (n.body || "") : ""
                                        color: Theme.subtext0
                                        font.pixelSize: Theme.scaled(10)
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                        visible: n && n.body && n.body !== ""
                                    }
                                }

                                // Dismiss button
                                Rectangle {
                                    implicitWidth: Theme.scaled(20)
                                    implicitHeight: Theme.scaled(20)
                                    radius: width / 2
                                    color: disM.containsMouse ? Qt.alpha(Colors.error, 0.25) : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰅖"
                                        font.family: Theme.iconFont
                                        font.pixelSize: Theme.scaled(11)
                                        color: disM.containsMouse ? Colors.error : Theme.subtext0
                                    }

                                    MouseArea {
                                        id: disM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (itemRect.n && itemRect.n.id !== undefined) {
                                                NotificationService.dismissNotification(itemRect.n.id);
                                            }
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                id: itemM
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.NoButton
                            }
                        }
                    }

                    Text {
                        text: "+ " + (notifCard.notifCount - 3) + " more"
                        color: Theme.subtext0
                        font.pixelSize: Theme.scaled(10)
                        font.weight: Font.Medium
                        Layout.alignment: Qt.AlignHCenter
                        visible: notifCard.notifCount > 3
                    }
                }

                // Empty State (All caught up)
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: notifCard.notifCount === 0
                    Layout.alignment: Qt.AlignCenter
                    spacing: Theme.scaled(8)

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: Theme.scaled(44)
                        implicitHeight: Theme.scaled(44)
                        radius: width / 2
                        color: Qt.alpha(Colors.surface_container_highest, 0.45)
                        border.color: Theme.glassBorder
                        border.width: 1

                        Text {
                            anchors.centerIn: parent
                            text: "󰂚"
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.scaled(20)
                            color: Theme.subtext0
                            opacity: 0.7
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "All Caught Up"
                        color: Theme.text
                        font.pixelSize: Theme.scaled(13)
                        font.weight: Font.DemiBold
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "No new notifications"
                        color: Theme.subtext0
                        font.pixelSize: Theme.scaled(11)
                        opacity: 0.75
                    }
                }

                Item { Layout.fillHeight: true; visible: notifCard.notifCount > 0 }
            }
        }
    }
}
