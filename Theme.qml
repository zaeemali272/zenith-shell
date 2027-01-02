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
            let low = base.toLowerCase();
            if (low === "libdiscord" || low.indexOf("discord") !== -1 || low === "vesktop" || low === "equibop" || low === "webcord") return "Discord";
            if (low.indexOf("brave") !== -1) return "Brave";
            if (low.indexOf("antigravity") !== -1) return "Antigravity";
            if (low.indexOf("limusic") !== -1) return "LiMusic";
            if (low === "rootapp" || low === "root") return "Root";
            if (low === "nautilus") return "Files";
            if (low === "code-oss" || low === "code-url-handler" || low === "vscodium") return "Code";
            if (low === "zen-alpha" || low === "zen-beta" || low === "zen-browser") return "Zen";
            base = base.replace(/-(wrapped|bin|ide|native|browser|origin)$/i, "");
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

    function _customSvgPath(lower) {
        if (!lower) return "";
        if (lower.indexOf("brave") !== -1) return "<path d='M15.68 0l2.096 2.38s1.84-.512 2.709.358c.868.87 1.584 1.638 1.584 1.638l-.562 1.381.715 2.047s-2.104 7.98-2.35 8.955c-.486 1.919-.818 2.66-2.198 3.633-1.38.972-3.884 2.66-4.293 2.916-.409.256-.92.692-1.38.692-.46 0-.97-.436-1.38-.692a185.796 185.796 0 01-4.293-2.916c-1.38-.973-1.712-1.714-2.197-3.633-.247-.975-2.351-8.955-2.351-8.955l.715-2.047-.562-1.381s.716-.768 1.585-1.638c.868-.87 2.708-.358 2.708-.358L8.321 0h7.36zm-3.679 14.936c-.14 0-1.038.317-1.758.69-.72.373-1.242.637-1.409.742-.167.104-.065.301.087.409.152.107 2.194 1.69 2.393 1.866.198.175.489.464.687.464.198 0 .49-.29.688-.464.198-.175 2.24-1.759 2.392-1.866.152-.108.254-.305.087-.41-.167-.104-.689-.368-1.41-.741-.72-.373-1.617-.69-1.757-.69zm0-11.278s-.409.001-1.022.206-1.278.46-1.584.46c-.307 0-2.581-.434-2.581-.434S4.119 7.152 4.119 7.849c0 .697.339.881.68 1.243l2.02 2.149c.192.203.59.511.356 1.066-.235.555-.58 1.26-.196 1.977.384.716 1.042 1.194 1.464 1.115.421-.08 1.412-.598 1.776-.834.364-.237 1.518-1.19 1.518-1.554 0-.365-1.193-1.02-1.413-1.168-.22-.15-1.226-.725-1.247-.95-.02-.227-.012-.293.284-.851.297-.559.831-1.304.742-1.8-.089-.495-.95-.753-1.565-.986-.615-.232-1.799-.671-1.947-.74-.148-.068-.11-.133.339-.175.448-.043 1.719-.212 2.292-.052.573.16 1.552.403 1.632.532.079.13.149.134.067.579-.081.445-.5 2.581-.541 2.96-.04.38-.12.63.288.724.409.094 1.097.256 1.333.256s.924-.162 1.333-.256c.408-.093.329-.344.288-.723-.04-.38-.46-2.516-.541-2.961-.082-.445-.012-.45.067-.579.08-.129 1.059-.372 1.632-.532.573-.16 1.845.009 2.292.052.449.042.487.107.339.175-.148.069-1.332.508-1.947.74-.615.233-1.476.49-1.565.986-.09.496.445 1.241.742 1.8.297.558.304.624.284.85-.02.226-1.026.802-1.247.95-.22.15-1.413.804-1.413 1.169 0 .364 1.154 1.317 1.518 1.554.364.236 1.355.755 1.776.834.422.079 1.08-.4 1.464-1.115.384-.716.039-1.422-.195-1.977-.235-.555.163-.863.355-1.066l2.02-2.149c.341-.362.68-.546.68-1.243 0-.697-2.695-3.96-2.695-3.96s-2.274.436-2.58.436c-.307 0-.972-.256-1.585-.461-.613-.205-1.022-.206-1.022-.206z'/>";
        if (lower.indexOf("antigravity") !== -1) return "<path d='M12 2.4c-2.2 0-3.7 2.1-5.2 6.4-.9 2.7-1.9 5.6-3.4 8.2-.7 1.2-1.5 2.5-.6 3.6.7.8 2 .5 3-.4 1.6-1.4 3.2-5 6.2-5s4.6 3.6 6.2 5c1 .9 2.3 1.2 3 .4.9-1.1.1-2.4-.6-3.6-1.5-2.6-2.5-5.5-3.4-8.2C15.7 4.5 14.2 2.4 12 2.4Z'/>";
        if (lower.indexOf("discord") !== -1 || lower.indexOf("vesktop") !== -1 || lower.indexOf("equibop") !== -1 || lower.indexOf("webcord") !== -1) return "<path d='M20.317 4.3698a19.7913 19.7913 0 00-4.8851-1.5152.0741.0741 0 00-.0785.0371c-.211.3753-.4447.8648-.6083 1.2495-1.8447-.2762-3.68-.2762-5.4868 0-.1636-.3933-.4058-.8742-.6177-1.2495a.077.077 0 00-.0785-.037 19.7363 19.7363 0 00-4.8852 1.515.0699.0699 0 00-.0321.0277C.5334 9.0458-.319 13.5799.0992 18.0578a.0824.0824 0 00.0312.0561c2.0528 1.5076 4.0413 2.4228 5.9929 3.0294a.0777.0777 0 00.0842-.0276c.4616-.6304.8731-1.2952 1.226-1.9942a.076.076 0 00-.0416-.1057c-.6528-.2476-1.2743-.5495-1.8722-.8923a.077.077 0 01-.0076-.1277c.1258-.0943.2517-.1923.3718-.2914a.0743.0743 0 01.0776-.0105c3.9278 1.7933 8.18 1.7933 12.0614 0a.0739.0739 0 01.0785.0095c.1202.099.246.1981.3728.2924a.077.077 0 01-.0066.1276 12.2986 12.2986 0 01-1.873.8914.0766.0766 0 00-.0407.1067c.3604.698.7719 1.3628 1.225 1.9932a.076.076 0 00.0842.0286c1.961-.6067 3.9495-1.5219 6.0023-3.0294a.077.077 0 00.0313-.0552c.5004-5.177-.8382-9.6739-3.5485-13.6604a.061.061 0 00-.0312-.0286zM8.02 15.3312c-1.1825 0-2.1569-1.0857-2.1569-2.419 0-1.3332.9555-2.4189 2.157-2.4189 1.2108 0 2.1757 1.0952 2.1568 2.419 0 1.3332-.9555 2.4189-2.1569 2.4189zm7.9748 0c-1.1825 0-2.1569-1.0857-2.1569-2.419 0-1.3332.9554-2.4189 2.1569-2.4189 1.2108 0 2.1757 1.0952 2.1568 2.419 0 1.3332-.946 2.4189-2.1568 2.4189Z'/>";
        if (lower === "root" || lower.indexOf("rootapp") !== -1) return "<path fill-rule='evenodd' clip-rule='evenodd' d='M12 2.5a9.5 9.5 0 1 0 0 19 9.5 9.5 0 0 0 0-19ZM8.5 7.5h4.3a3.2 3.2 0 0 1 1.4 6.1l2.1 3.4h-2.8l-1.8-3H11v3H8.5v-9.5Zm2.5 2.1v2.3h1.6a1.15 1.15 0 1 0 0-2.3H11Z'/>";
        if (lower.indexOf("limusic") !== -1) return "<path d='M13.2 2.3a1.3 1.3 0 0 0-1.6 1.3v6.8a3.8 3.8 0 1 0 2.5 3.6V8.1l3.6 1a1.2 1.2 0 0 0 1.5-1.1V5.6a1.3 1.3 0 0 0-.9-1.2l-5.1-2.1Z'/><path fill-rule='evenodd' clip-rule='evenodd' d='M2.2 5.4c-.7.7-.8 2-.4 3.3 1.1 3.5 3.6 7.1 7.1 9.6 3.5 2.5 7.4 3.5 10.6 3.1 1.3-.2 2.3-.9 2.6-1.8.3-.9-.2-2.1-1.3-3l-5.4-4.2 1.7 5.7c-1.8-.3-3.7-1.1-5.5-2.4-1.8-1.3-3.3-2.9-4.3-4.6l4.6.1L5.2 6C4.1 5 2.9 4.7 2.2 5.4Z'/>";
        if (lower.indexOf("steam") !== -1) return "<path d='M11.979 0C5.678 0 .511 4.86.022 11.037l6.432 2.658c.545-.371 1.203-.59 1.912-.59.063 0 .125.004.188.006l2.861-4.142V8.91c0-2.495 2.028-4.524 4.524-4.524 2.494 0 4.524 2.031 4.524 4.527s-2.03 4.525-4.524 4.525h-.105l-4.076 2.911c0 .052.004.105.004.159 0 1.875-1.515 3.396-3.39 3.396-1.635 0-3.016-1.173-3.331-2.727L.436 15.27C1.862 20.307 6.486 24 11.979 24c6.627 0 11.999-5.373 11.999-12S18.605 0 11.979 0zM7.54 18.21l-1.473-.61c.262.543.714.999 1.314 1.25 1.297.539 2.793-.076 3.332-1.375.263-.63.264-1.319.005-1.949s-.75-1.121-1.377-1.383c-.624-.26-1.29-.249-1.878-.03l1.523.63c.956.4 1.409 1.5 1.009 2.455-.397.957-1.497 1.41-2.454 1.012H7.54zm11.415-9.303c0-1.662-1.353-3.015-3.015-3.015-1.665 0-3.015 1.353-3.015 3.015 0 1.665 1.35 3.015 3.015 3.015 1.663 0 3.015-1.35 3.015-3.015zm-5.273-.005c0-1.252 1.013-2.266 2.265-2.266 1.249 0 2.266 1.014 2.266 2.266 0 1.251-1.017 2.265-2.266 2.265-1.253 0-2.265-1.014-2.265-2.265z'/>";
        if (lower === "code" || lower.indexOf("code-url") !== -1 || lower.indexOf("codium") !== -1 || lower === "code-oss") return "<path d='M11.583.54a1.467 1.467 0 0 0-.441 2.032c2.426 3.758 2.999 6.592 2.75 9.075-1.004 4.756-3.187 5.721-5.094 5.721-1.863 0-1.364-3.065.036-3.962.836-.522 1.906-.861 2.728-.861.814 0 1.474-.658 1.474-1.47 0-.812-.66-1.47-1.474-1.47-.96 0-1.901.202-2.78.545.18-.847.246-1.762.014-2.735-.352-1.477-1.367-2.889-3.128-4.257a1.476 1.476 0 0 0-2.069.256c-.5.64-.384 1.564.259 2.063 1.435 1.114 1.908 1.939 2.07 2.618.162.679.032 1.407-.293 2.408-.416 1.349-.9 2.553-1.11 3.708-.105.568-.114 1.187-.14 1.68-1.034-1.006-1.438-2.336-1.438-4.279 0-.811-.66-1.47-1.474-1.47-.814.001-1.473.659-1.473 1.47 0 2.654.776 5.179 2.855 6.863 1.883 1.793 6.67 1.13 6.67 4.01 0 .812 1.19 1.208 2.004 1.208.834 0 1.885-.558 1.885-1.208 0-3.267 3.443-5.253 9.11-5.244A1.472 1.472 0 0 0 24 15.773 1.472 1.472 0 0 0 22.53 14.3c-.388 0-.765.013-1.138.035.634-1.49.915-3.13.857-4.903a1.473 1.473 0 0 0-1.522-1.42 1.472 1.472 0 0 0-1.425 1.517c.076 2.32-.01 4.393-1.74 5.485-.49.31-1.062.58-1.604.58.42-1.145.738-2.353.869-3.655.083-.83.091-1.818-.003-2.585-.148-1.188-.325-2.535.126-3.55.405-.874 1.313-1.24 2.645-1.24.814 0 1.473-.659 1.473-1.47 0-.811-.659-1.47-1.473-1.47-1.98 0-3.481 1.042-4.332 2.3-.445-.95-.987-1.929-1.642-2.943a1.474 1.474 0 0 0-2.037-.44z'/>";
        return "";
    }

    function resolveTintedSvg(rawClass, tintColor) {
        let lower = (rawClass || "").trim().toLowerCase();
        let pathXml = _customSvgPath(lower);
        if (!pathXml) return "";
        let col = (tintColor || barIconColor).toString();
        let svg = "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='" + col + "'>" + pathXml + "</svg>";
        return "data:image/svg+xml;utf8," + encodeURIComponent(svg);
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

        let tinted = resolveTintedSvg(lower, barIconColor);
        if (tinted) return tinted;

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
