.pragma library

function formatSpeedShort(kb) {
    if (kb <= 0) return "0K";
    if (kb < 1000) return kb + "K";
    if (kb < 1000000) return (kb / 1024).toFixed(kb < 10240 ? 1 : 0) + "M";
    return (kb / 1048576).toFixed(1) + "G";
}

function batteryIcon(p, state, ac) {
    if (state === "charging" || ac) return "󰚥";
    if (p >= 90) return "";
    if (p >= 65) return "";
    if (p >= 40) return "";
    if (p >= 15) return "";
    return "";
}

function getAppGlyph(appId, title) {
    var app = (appId || "").toLowerCase().trim();
    var t = (title || "").toLowerCase().trim();
    if (app.indexOf("kitty") !== -1) return "󰄛";
    if (app.indexOf("alacritty") !== -1) return "󰞷";
    if (app.indexOf("ghostty") !== -1) return "󰊠";
    if (app.indexOf("wezterm") !== -1 || app.indexOf("foot") !== -1 || app.indexOf("terminal") !== -1 || app.indexOf("konsole") !== -1) return "󰆍";
    if (app.indexOf("code") !== -1 || app.indexOf("vscodium") !== -1) return "󰨞";
    if (app.indexOf("neovim") !== -1 || app.indexOf("nvim") !== -1 || t.indexOf("nvim") === 0) return "";
    if (app.indexOf("zed") !== -1) return "󰘦";
    if (app.indexOf("antigravity") !== -1) return "󰀘";
    if (app === "zen" || app.indexOf("zen-browser") !== -1 || app.indexOf("zen_browser") !== -1 || (t.indexOf("zen browser") !== -1 && app.indexOf("terminal") === -1)) return "󰖟";
    if (app.indexOf("firefox") !== -1 || app.indexOf("librewolf") !== -1) return "󰈹";
    if (app.indexOf("chrome") !== -1 || app.indexOf("chromium") !== -1) return "󰊯";
    if (app.indexOf("brave") !== -1) return "󰹢";
    if (app.indexOf("discord") !== -1 || app.indexOf("vesktop") !== -1) return "󰙯";
    if (app.indexOf("telegram") !== -1 || app.indexOf("signal") !== -1 || app.indexOf("element") !== -1) return "󰭹";
    if (app.indexOf("spotify") !== -1 || app.indexOf("music") !== -1) return "󰓇";
    if (app.indexOf("vlc") !== -1 || app.indexOf("mpv") !== -1) return "󰕼";
    if (app.indexOf("thunar") !== -1 || app.indexOf("nautilus") !== -1 || app.indexOf("dolphin") !== -1 || app.indexOf("yazi") !== -1) return "󰉋";
    if (app.indexOf("obsidian") !== -1) return "󱞁";
    if (app.indexOf("steam") !== -1 || app.indexOf("lutris") !== -1 || app.indexOf("heroic") !== -1) return "󰓓";
    if (app.indexOf("btop") !== -1 || app.indexOf("htop") !== -1) return "󰍛";
    return "󰖲";
}
