pragma Singleton
import QtQuick
import Quickshell
import "Settings"

QtObject {
    // =====================================================
    // ================= DYNAMIC SCALING ===================
    // =====================================================
    
    // We use 1080 as our reference height and 1920 as reference width (1080p)
    readonly property real referenceHeight: 1080
    readonly property real referenceWidth: 1920
    readonly property real screenHeight: Quickshell.screens.length > 0 ? Quickshell.screens[0].height : 1080
    readonly property real screenWidth: Quickshell.screens.length > 0 ? Quickshell.screens[0].width : 1920
    
    // Scale factor: geometric mean of height and width scaling, clamped for portability (1366x768..4K)
    readonly property real scale: Math.max(0.88, Math.min(1.35, Math.sqrt((screenWidth / referenceWidth) * (screenHeight / referenceHeight))))
    
    // Responsive break points
    readonly property bool isSmallScreen: screenWidth < 1000 || screenHeight < 700
    readonly property bool isMobile: screenWidth < 500 || screenHeight < 500
    readonly property bool isPortrait: screenHeight > screenWidth

    // Helper to scale values manually if needed
    function scaled(val) { 
        let s = Math.round(val * scale);
        // Ensure minimum sizes for readability on very small scales
        if (val >= 8 && s < 8) return 8;
        return s;
    }
    
    readonly property int appMenuCol: isSmallScreen ? (isPortrait ? 3 : 4) : 6

    // ===== Glassmorphism & Effects =====
    readonly property bool isLight: Colors.isLight
    readonly property real menuOpacity: AppearanceSettings.menuOpacity
    readonly property real tooltipOpacity: AppearanceSettings.tooltipOpacity
    readonly property real settingsOpacity: AppearanceSettings.settingsOpacity
    readonly property color glassBackground: Qt.alpha(
        Colors.surface_container_lowest,
        Math.max(isLight ? 0.58 : 0.1, Math.min(1.0, AppearanceSettings.menuOpacity))
    )
    readonly property color settingsBackground: Qt.alpha(
        Colors.surface_container_lowest,
        Math.max(isLight ? 0.65 : 0.2, Math.min(1.0, AppearanceSettings.settingsOpacity))
    )
    readonly property color tooltipBackground: Qt.alpha(
        Colors.surface_container_lowest,
        Math.max(isLight ? 0.68 : 0.1, Math.min(1.0, AppearanceSettings.tooltipOpacity))
    )
    readonly property color glassBorder: Qt.rgba(Colors.outline_variant.r, Colors.outline_variant.g, Colors.outline_variant.b, isLight ? 0.48 : 0.36)
    readonly property real glassBlur: AppearanceSettings.glassBlur

    // ===== Production-Grade Consistent Theme Tokens (Tonal Material 3 Dark + Light) =====
    readonly property color cardBackground: Qt.rgba(Colors.surface_container_high.r, Colors.surface_container_high.g, Colors.surface_container_high.b, isLight ? 0.64 : 0.54)
    readonly property color cardBackgroundHover: Qt.rgba(Colors.surface_container_highest.r, Colors.surface_container_highest.g, Colors.surface_container_highest.b, isLight ? 0.84 : 0.72)
    readonly property color cardBorder: Qt.rgba(Colors.outline_variant.r, Colors.outline_variant.g, Colors.outline_variant.b, isLight ? 0.38 : 0.28)
    readonly property color itemHover: Qt.rgba(Colors.on_surface.r, Colors.on_surface.g, Colors.on_surface.b, isLight ? 0.08 : 0.07)
    readonly property color itemResting: "transparent"

    // Aliases ensuring unified consistency across all shell menus & subcomponents
    readonly property color menuDark1: cardBackground
    readonly property color menuDark2: cardBackground
    readonly property color menuDarkHover: cardBackgroundHover
    readonly property color menuBackground1: cardBackground
    readonly property color menuBackground2: cardBackground
    readonly property color menuBackground2Hover: cardBackgroundHover
    
    // ===== Animation Defaults (Fast, fluid & ultra-smooth 120Hz/60Hz curves) =====
    readonly property int animInstant: 90
    readonly property int animFast: 150
    readonly property int animQuick: animFast
    readonly property int animNormal: 210
    readonly property int animSlow: 280
    readonly property int animSpatialFast: 180
    readonly property int animSpatial: 260
    readonly property int animSpatialSlow: 380
    readonly property int animEffectsFast: 120
    readonly property int animEffects: 200
    readonly property int animEasing: Easing.OutCubic
    readonly property int animEmphasizedEasing: Easing.OutQuart
    readonly property int elasticEasing: Easing.OutBack

    // ===== Material 3 Expressive & Bubble Tokens =====
    readonly property int bubbleRadiusSmall: scaled(12)
    readonly property int bubbleRadiusMedium: scaled(20)
    readonly property int bubbleRadiusLarge: scaled(28)
    readonly property int bubbleRadiusPill: scaled(9999)

    readonly property color primary: Colors.primary
    readonly property color onPrimary: Colors.on_primary
    readonly property color primaryContainer: Colors.primary_container
    readonly property color onPrimaryContainer: Colors.on_primary_container
    readonly property color secondary: Colors.secondary
    readonly property color onSecondary: Colors.on_secondary
    readonly property color secondaryContainer: Colors.secondary_container
    readonly property color onSecondaryContainer: Colors.on_secondary_container
    readonly property color tertiary: Colors.tertiary
    readonly property color onTertiary: Colors.on_tertiary
    readonly property color tertiaryContainer: Colors.tertiary_container
    readonly property color onTertiaryContainer: Colors.on_tertiary_container
    readonly property color surface: Colors.surface
    readonly property color onSurface: Colors.on_surface
    readonly property color surfaceVariant: Colors.surface_variant
    readonly property color onSurfaceVariant: Colors.on_surface_variant
    readonly property color outline: Colors.outline
    readonly property color outlineVariant: Colors.outline_variant
    readonly property color surfaceContainerLowest: Colors.surface_container_lowest
    readonly property color surfaceContainerLow: Colors.surface_container_low
    readonly property color surfaceContainer: Colors.surface_container
    readonly property color surfaceContainerHigh: Colors.surface_container_high
    readonly property color surfaceContainerHighest: Colors.surface_container_highest


    // ===== Colors (Dynamic from Matugen) =====
    readonly property color base: Colors.background
    readonly property color mantle: Colors.surface
    readonly property color crust: Colors.surface_variant
    readonly property color surface0: Colors.surface_variant
    readonly property color surface1: Colors.surface_variant
    readonly property color surface2: Colors.outline
    readonly property color overlay0: Colors.outline
    readonly property color overlay1: Colors.outline
    readonly property color overlay2: Colors.outline
    readonly property color subtext0: Colors.on_surface_variant
    readonly property color subtext1: Colors.on_surface_variant
    readonly property color subtext2: Qt.rgba(Colors.on_surface_variant.r, Colors.on_surface_variant.g, Colors.on_surface_variant.b, 0.78)
    readonly property color text: Colors.on_surface
    readonly property color lavender: Colors.secondary
    readonly property color blue: Colors.primary
    readonly property color green: Colors.tertiary
    readonly property color yellow: Colors.secondary_container
    readonly property color red: Colors.error
    readonly property color mauve: Colors.primary
    readonly property color peach: Colors.primary
    readonly property color accentColor: Colors.primary
    readonly property color barIconColor: AppearanceSettings.themedBarIcons ? accentColor : (isLight ? "#000000" : AppearanceSettings.barIconsColor)
    readonly property color catColor: AppearanceSettings.themeCatColor ? accentColor : AppearanceSettings.catPermanentColor
    readonly property color accentGlow: {
        try {
            return Qt.rgba(Colors.primary.r, Colors.primary.g, Colors.primary.b, 0.3);
        } catch(e) {
            return "#4dffb3b3";
        }
    }
    readonly property color shadowColor: isLight ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(0, 0, 0, 0.5)

    // ===== Bar =====
    readonly property string barBackgroundStyle: BarSettings.backgroundStyle || "default"
    readonly property bool barIsFilled: barBackgroundStyle === "filled"
    readonly property bool barIsSticky: barBackgroundStyle === "sticky"
    readonly property bool barIsCombined: barBackgroundStyle === "combined"
    readonly property bool barIsVertical: barBackgroundStyle === "vertical"
    readonly property bool barIsUnified: barIsFilled || barIsCombined || barIsVertical
    readonly property bool barIsLeft: (BarSettings.verticalSide || "left") === "left"
    readonly property bool barIsRight: (BarSettings.verticalSide || "left") === "right"
    readonly property bool barIsEdgeDocked: BarSettings.edgeDocked
    readonly property bool barInnerModules: BarSettings.innerModules
    readonly property bool barShowDividers: BarSettings.showDividers
    readonly property bool barShowBorder: BarSettings.showBorder
    readonly property int combinedBarHeight: scaled(BarSettings.combinedHeight || 54)
    readonly property int verticalBarWidth: scaled(BarSettings.verticalWidth || 60)
    readonly property int barHeight: barIsCombined ? combinedBarHeight : scaled(BarSettings.height)
    readonly property int barRadius: (barIsSticky || ((barIsCombined || barIsVertical) && barIsEdgeDocked))
        ? 0
        : (barIsCombined
            ? scaled(Math.min(BarSettings.radius, Math.round((BarSettings.combinedHeight || 54) / 2)))
            : scaled(BarSettings.radius))
    readonly property int barMarginLeft: (barIsSticky || (barIsCombined && barIsEdgeDocked) || (barIsVertical && barIsLeft && barIsEdgeDocked)) ? 0 : scaled(BarSettings.marginLeft)
    readonly property int barMarginRight: (barIsSticky || (barIsCombined && barIsEdgeDocked) || (barIsVertical && barIsRight && barIsEdgeDocked)) ? 0 : scaled(BarSettings.marginRight)
    readonly property int barMarginTop: (barIsSticky || ((barIsCombined || barIsVertical) && barIsEdgeDocked)) ? 0 : scaled(BarSettings.marginTop)
    readonly property int barMarginBottom: (barIsVertical && barIsEdgeDocked) ? 0 : scaled(BarSettings.marginBottom)
    readonly property color barColor: barIsFilled
        ? Qt.rgba(Colors.surface_container_low.r, Colors.surface_container_low.g, Colors.surface_container_low.b, Math.max(isLight ? 0.56 : 0.18, Math.min(1.0, BarSettings.opacity)))
        : ((barIsCombined || barIsVertical)
            ? Qt.rgba(Colors.surface_container_lowest.r, Colors.surface_container_lowest.g, Colors.surface_container_lowest.b, Math.max(isLight ? 0.60 : 0.18, Math.min(1.0, BarSettings.opacity)))
            : "#00000000")
    readonly property color barModuleBg: Qt.rgba(Colors.on_surface.r, Colors.on_surface.g, Colors.on_surface.b, isLight ? 0.055 : 0.048)
    readonly property color barModuleBgHover: Qt.rgba(Colors.on_surface.r, Colors.on_surface.g, Colors.on_surface.b, isLight ? 0.10 : 0.09)
    readonly property color barModuleBorder: Qt.rgba(Colors.outline_variant.r, Colors.outline_variant.g, Colors.outline_variant.b, isLight ? 0.28 : 0.24)
    readonly property color barDividerColor: Qt.rgba(Colors.outline_variant.r, Colors.outline_variant.g, Colors.outline_variant.b, isLight ? 0.42 : 0.36)
    readonly property color barRimBorderColor: Qt.rgba(Colors.outline_variant.r, Colors.outline_variant.g, Colors.outline_variant.b, isLight ? 0.44 : 0.34)
    readonly property color backgroundColor: Colors.surface_container
    readonly property color borderColor: Colors.surface_variant
    readonly property real barOpacity: BarSettings.opacity
    readonly property color barPillBorderColor: barIsUnified ? "transparent" : glassBorder
    readonly property int barPillBorderWidth: barIsUnified ? 0 : 1

    // ===== Workspaces =====
    readonly property string workspaceBackgroundStyle: WorkspaceSettings.backgroundStyle
    readonly property int wsHeight: scaled(WorkspaceSettings.height)
    readonly property int wsActiveWidth: scaled(WorkspaceSettings.activeWidth)
    readonly property int wsInactiveWidth: scaled(WorkspaceSettings.inactiveWidth)
    readonly property int wsSpacing: scaled(WorkspaceSettings.spacing)
    readonly property color wsActiveColor: Colors.primary
    readonly property color wsActiveTextColor: Colors.on_primary
    readonly property color wsOccupiedColor: Colors.secondary
    readonly property color wsEmptyColor: pillColor

    // ===== Pills =====
    readonly property int pillHeight: barIsCombined
        ? Math.max(scaled(28), barHeight - scaled(12))
        : scaled(BarSettings.height ? BarSettings.height : PillSettings.height)
    readonly property int pillRadius: barIsCombined
        ? Math.round(pillHeight / 2)
        : scaled(BarSettings.radius ? BarSettings.radius : PillSettings.radius)
    readonly property int pillPadding: scaled(PillSettings.padding)
    readonly property int extraPillPadding: scaled(PillSettings.extraPadding)
    readonly property color pillColor: barIsFilled
        ? "transparent"
        : ((barIsCombined || barIsVertical)
            ? "transparent"
            : Qt.rgba(Colors.surface_container_low.r, Colors.surface_container_low.g, Colors.surface_container_low.b, Math.max(isLight ? 0.56 : 0.18, Math.min(1.0, BarSettings.opacity))))
    readonly property int pillSpacing: scaled(PillSettings.spacing)
    readonly property int pillGap: scaled(PillSettings.gap)
    readonly property color pillBorderColor: Colors.outline
    readonly property int pillBorderWidth: PillSettings.borderWidth
    readonly property int pillHoverBorderWidth: PillSettings.hoverBorderWidth
    readonly property color pillHoverColor: Colors.surface_variant
    
    // ===== Typography =====
    readonly property int fontSize: Math.max(10, scaled(AppearanceSettings.fontSize))
    readonly property int iconSize: scaled(AppearanceSettings.iconSize)
    readonly property int barStatusIconSize: Math.max(12, scaled(15))
    readonly property int barStatusTextSize: Math.max(10, scaled(12))
    readonly property string fontFamily: AppearanceSettings.fontFamily ? AppearanceSettings.fontFamily : "Nunito"
    readonly property string iconFont: AppearanceSettings.iconFont ? AppearanceSettings.iconFont : "JetBrainsMono Nerd Font"
    readonly property string monoFont: "JetBrainsMono Nerd Font"
    readonly property color fontColor: text
    
    // ===== Menu / Popup Styling =====
    readonly property color menuBackground: Colors.background
    readonly property color menuBorder: Colors.surface_variant
    readonly property color menuHoverBorder: Colors.primary
    readonly property int menuRadius: scaled(AppearanceSettings.menuRadius)
    readonly property int cardRadius: scaled(24)
    readonly property int menuPadding: scaled(AppearanceSettings.menuPadding)
    readonly property int menuSpacing: scaled(AppearanceSettings.menuSpacing)
    readonly property color menuActiveTab: Colors.primary
    readonly property color menuInactiveTab: "transparent"
    
    // ===== Widget Specific Colors =====
    readonly property color cpuColor: Colors.error
    readonly property color memColor: Colors.primary
    readonly property color tempColor: Colors.tertiary
    readonly property color bluetoothColor: Colors.primary
    readonly property color volumeColor: Colors.primary
    readonly property color powerRed: Colors.error
    readonly property color powerYellow: Colors.secondary_container
    readonly property color amber: "#FFB300"
    readonly property color powerGreen: Colors.tertiary
    readonly property color mediaPeach: Colors.secondary
    readonly property color mediaGray: Colors.outline

    // ===== Active States =====
    readonly property color activePillColor: Colors.surface_variant
    readonly property color activeBorderColor: Colors.primary
    readonly property color activeTextColor: Colors.on_surface
    readonly property color inactiveTextColor: Colors.outline

    // ===== Battery thresholds =====
    readonly property int high: BatterySettings.high
    readonly property int midHigh: BatterySettings.midHigh
    readonly property int mid: BatterySettings.mid
    readonly property int low: BatterySettings.low
    readonly property int critical: BatterySettings.critical

    // ===== Battery colors =====
    readonly property color chargingColor: Colors.tertiary
    readonly property color conserveColor: Colors.tertiary
    readonly property color highColor: Colors.tertiary
    readonly property color midColor: Colors.secondary_container
    readonly property color lowColor: Colors.secondary
    readonly property color criticalColor: Colors.error

    // ===== Icons (Nerd Font, reactive to AppearanceSettings.iconStyle) =====
    readonly property string iconStyle: AppearanceSettings.iconStyle || "filled"
    readonly property string chargingIcon: iconStyle === "outlined" ? "󰂆" : "󰂄"
    readonly property string pluggedIcon: "󰚥"
    readonly property string iconHigh: iconStyle === "outlined" ? "󰂎" : "󰁹"
    readonly property string iconMidHigh: iconStyle === "outlined" ? "󰂀" : "󰂀"
    readonly property string iconMid: iconStyle === "outlined" ? "󰁿" : "󰁿"
    readonly property string iconLow: iconStyle === "outlined" ? "󰁽" : "󰁾"
    readonly property string iconCritical: iconStyle === "outlined" ? "󰁺" : "󰁼"
    readonly property string volMute: iconStyle === "outlined" ? "󰸈" : "󰝟"
    readonly property string volLow: "󰕿"
    readonly property string volMid: "󰖀"
    readonly property string volHigh: iconStyle === "rounded" ? "󰓃" : "󰕾"
    readonly property string btIcon: iconStyle === "outlined" ? "󰂲" : "󰂯"
    readonly property string netIcon: iconStyle === "outlined" ? "󰖩" : (iconStyle === "rounded" ? "󰀂" : "")
    readonly property string netUpIcon: ""
    readonly property string netDownIcon: ""
    readonly property string cpuIcon: ""
    readonly property string memIcon: ""
    readonly property string tempIcon: ""
    readonly property string clockIcon: iconStyle === "outlined" ? "󰥔" : (iconStyle === "rounded" ? "󱑎" : (iconStyle === "curved" ? "󱎫" : "󰅐"))

    function formatWindowTitle(rawTitle, rawClass, style) {
        let t = String(rawTitle || "").trim();
        let c = String(rawClass || "").trim();
        if (style === "app") {
            let base = c;
            if (base.indexOf(".") !== -1) {
                let parts = base.split(".");
                base = parts[parts.length - 1];
            }
            if (base === "" && t !== "") return t;
            if (base === "") return "";
            return base.charAt(0).toUpperCase() + base.slice(1);
        }
        if (style === "topic") {
            if (t === "") return formatWindowTitle("", c, "app");
            let seps = [" — ", " - ", " | ", " · "];
            for (let i = 0; i < seps.length; i++) {
                let idx = t.lastIndexOf(seps[i]);
                if (idx > 0) {
                    return t.slice(0, idx).trim();
                }
            }
            return t;
        }
        return t !== "" ? t : c;
    }

    function wifiIconForTier(tier) {
        if (iconStyle === "curved") {
            if (tier >= 4) return "󰤨";
            if (tier === 3) return "󰤥";
            if (tier === 2) return "󰤢";
            return "󰤟";
        }
        return netIcon;
    }

    function volumeIconFor(muted, pct) {
        if (muted || pct <= 0) return volMute;
        if (iconStyle === "outlined") {
            if (pct <= 33) return "󰕿";
            if (pct <= 66) return "󰖀";
            return "󰕾";
        }
        if (iconStyle === "rounded") return pct > 100 ? "󰓃" : "󰕾";
        if (iconStyle === "curved") {
            if (pct <= 33) return "󰕿";
            if (pct <= 66) return "󰖀";
            return "󰕾";
        }
        if (pct <= 33) return volLow;
        if (pct <= 66) return volMid;
        return volHigh;
    }

    function brightnessIconFor(pct) {
        if (iconStyle === "outlined") {
            if (pct <= 33) return "󰃞";
            if (pct <= 66) return "󰃟";
            return "󰃠";
        }
        if (iconStyle === "rounded") return "󰖨";
        if (pct <= 33) return "󰃞";
        if (pct <= 66) return "󰃟";
        return "󰃠";
    }

    function micIconFor(muted) {
        if (iconStyle === "outlined") return muted ? "󰍭" : "󰍬";
        return muted ? "󰍭" : "󰍬";
    }

    function batteryLevel(percent) {
        if (percent <= critical) return "critical";
        if (percent <= low) return "low";
        if (percent <= mid) return "mid";
        if (percent <= midHigh) return "midHigh";
        return "high";
    }

    function batteryIcon(percent, charging) {
        if (percent === undefined) return iconHigh;
        let idx = Math.max(0, Math.min(10, Math.round(percent / 10)));
        if (charging) {
            const chargingSteps = ["󰢟", "󰢜", "󰂆", "󰂇", "󰂈", "󰢝", "󰂉", "󰢞", "󰂊", "󰂋", "󰂅"];
            return chargingSteps[idx];
        }
        const dischargingSteps = ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"];
        return dischargingSteps[idx];
    }

    function batteryColorFor(percent, charging) {
        if (percent === undefined) return highColor;
        if (charging) return chargingColor;
        if (percent <= critical) return criticalColor;
        if (percent <= low) return lowColor;
        if (percent <= mid) return midColor;
        return highColor;
    }

    function _customSymbolicSvg(lower) {
        if (!lower) return "";
        if (lower.indexOf("brave") !== -1) return Qt.resolvedUrl("assets/symbolic/brave.svg");
        if (lower.indexOf("kitty") !== -1) return Qt.resolvedUrl("assets/symbolic/kitty.svg");
        if (lower.indexOf("antigravity") !== -1) return Qt.resolvedUrl("assets/symbolic/antigravity.svg");
        if (lower.indexOf("discord") !== -1 || lower.indexOf("vesktop") !== -1 || lower.indexOf("equibop") !== -1 || lower.indexOf("webcord") !== -1) return Qt.resolvedUrl("assets/symbolic/discord.svg");
        if (lower === "root" || lower.indexOf("rootapp") !== -1) return Qt.resolvedUrl("assets/symbolic/root.svg");
        if (lower.indexOf("limusic") !== -1) return Qt.resolvedUrl("assets/symbolic/limusic.svg");
        if (lower.indexOf("steam") !== -1) return Qt.resolvedUrl("assets/symbolic/steam.svg");
        if (lower.indexOf("nautilus") !== -1 || lower.indexOf("thunar") !== -1 || lower.indexOf("dolphin") !== -1 || lower.indexOf("nemo") !== -1 || lower.indexOf("pcmanfm") !== -1 || lower === "files") return Qt.resolvedUrl("assets/symbolic/files.svg");
        if (lower === "code" || lower.indexOf("code-url") !== -1 || lower.indexOf("codium") !== -1 || lower === "code-oss") return Qt.resolvedUrl("assets/symbolic/code.svg");
        return "";
    }

    function resolveWorkspaceAppIcon(rawClass, style) {
        let c = (rawClass || "").trim();
        if (!c) return "";
        let lower = c.toLowerCase();
        let parts = lower.split(".");
        if (style === "actual" || style === "colored") {
            let direct = Quickshell.iconPath(lower, true);
            if (direct) return direct;
            let exact = Quickshell.iconPath(c, true);
            if (exact) return exact;
            if (parts.length > 1) {
                let last = Quickshell.iconPath(parts[parts.length - 1], true);
                if (last) return last;
            }
            return "";
        }

        let customSvg = _customSymbolicSvg(lower);
        if (customSvg) return customSvg;

        let symLower = Quickshell.iconPath(lower + "-symbolic", true);
        if (symLower) return symLower;
        let symExact = Quickshell.iconPath(c + "-symbolic", true);
        if (symExact) return symExact;
        if (parts.length > 1) {
            let symLast = Quickshell.iconPath(parts[parts.length - 1] + "-symbolic", true);
            if (symLast) return symLast;
        }
        return "";
    }


}
