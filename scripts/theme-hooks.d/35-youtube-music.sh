#!/usr/bin/env bash
# Hook: YouTube Music client dynamic theme generator
# Applies a single, ultra-dark solid color across all components (navbar, sidebar, main body, miniplayer)
# Fixes player slider: full visible track, buffered line, sleek accent fill, and interactive knob.
set -euo pipefail

PALETTE="${1:-${XDG_CACHE_HOME:-$HOME/.cache}/zenith/colors.json}"
[[ -f "$PALETTE" ]] || exit 0

YTM_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/YouTube Music"
CSS_OUT="$YTM_DIR/custom-style.css"
mkdir -p "$YTM_DIR"

python3 - "$PALETTE" "$CSS_OUT" <<'EOF'
import json, sys, os

pal_path, css_path = sys.argv[1], sys.argv[2]
try:
    with open(pal_path) as f:
        p = json.load(f)
except Exception:
    sys.exit(0)

# Derive ultra-dark solid background ("darker even darker close to black but not too close")
base_bg = p.get('surface_container_lowest', p.get('background', '#120d0f')).lstrip('#')
base_rgb = [int(base_bg[i:i+2], 16) for i in (0, 2, 4)]
# Target ~3.5% - 4.5% luminance: rich velvet dark tone preserving theme undertone
solid_rgb = [max(8, min(15, int(c * 0.55))) for c in base_rgb]
solid_bg = f"#{solid_rgb[0]:02x}{solid_rgb[1]:02x}{solid_rgb[2]:02x}"

pri = p.get('primary', '#feafd7')
on_pri = p.get('on_primary', '#531c3d')
pri_container = p.get('primary_container', '#c27ba0')
sec = p.get('secondary', '#e3bccd')
fg = p.get('on_surface', '#ecdfe3')
fg_muted = p.get('on_surface_variant', '#d5c2c8')
outl = p.get('outline', '#9d8c93')

def hex_to_rgb(hex_str):
    h = hex_str.lstrip('#')
    return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))

pri_r, pri_g, pri_b = hex_to_rgb(pri)
outl_r, outl_g, outl_b = hex_to_rgb(outl)

css_content = f"""/* ==========================================================================
   Zenith Material Design 3 Theme for YouTube Music
   Uniform Ultra-Dark Canvas: Navbar, Sidebar, Body, and Miniplayer in {solid_bg}
   ========================================================================== */

:root {{
    --ytmusic-color-primary: {pri} !important;
    --ytmusic-color-primary-variant: {pri_container} !important;
    --ytmusic-color-secondary: {sec} !important;
    --ytmusic-color-white1-rgb: 241, 223, 219 !important;
    --ytmusic-color-black1-rgb: 10, 10, 12 !important;

    /* Single uniform ultra-dark background everywhere */
    --ytmusic-brand-background-solid: {solid_bg} !important;
    --ytmusic-brand-background-primary: {solid_bg} !important;
    --ytmusic-brand-background-secondary: {solid_bg} !important;
    --ytmusic-general-background-a: {solid_bg} !important;
    --ytmusic-general-background-b: {solid_bg} !important;
    --ytmusic-general-background-c: {solid_bg} !important;
    --ytmusic-overlay-background-brand: {solid_bg} !important;
    --ytmusic-player-bar-background: {solid_bg} !important;
    --ytmusic-player-page-background: {solid_bg} !important;

    /* Typography */
    --ytmusic-text-primary: {fg} !important;
    --ytmusic-text-secondary: {fg_muted} !important;

    /* Borders & dividers: completely transparent */
    --ytmusic-divider: transparent !important;
    --ytmusic-guide-border-color: transparent !important;
}}

/* ==========================================================================
   1. UNIFIED ULTRA-DARK SOLID COLOR ACROSS ALL SURFACES (NO GRADIENT)
   ========================================================================== */
html,
body,
ytmusic-app,
ytmusic-app-layout,
#browse-page,
ytmusic-browse-response,
ytmusic-player-page,
#player-page.ytmusic-player-page,
#main-panel.ytmusic-player-page,
#side-panel.ytmusic-player-page,
#queue.ytmusic-player-page,
ytmusic-player-queue,
#contents.ytmusic-player-queue,
#content.ytmusic-app-layout,
#player-bar-background,
ytmusic-player-bar,
ytmusic-miniplayer,
ytmusic-miniplayer.ytmusic-app,
#miniplayer,
.background-gradient.ytmusic-browse-response,
#background.ytmusic-browse-response,
ytmusic-fullbleed-thumbnail-renderer,
ytmusic-browse-response .immersive-background {{
    background-color: {solid_bg} !important;
    background: {solid_bg} !important;
    background-image: none !important;
}}

ytmusic-fullbleed-thumbnail-renderer img,
ytmusic-fullbleed-thumbnail-renderer yt-img-shadow {{
    opacity: 0 !important;
}}

/* Transparent Navbar & Sidebar so page/ambient background flows behind them */
ytmusic-nav-bar,
#nav-bar-background,
#nav-bar-background.ytmusic-app-layout,
#guide-wrapper.ytmusic-app,
#guide-wrapper,
ytmusic-guide-renderer,
#guide-inner-content.ytmusic-guide-renderer,
#mini-guide-background,
ytmusic-app-layout[is-bauhaus-sidenav-enabled] #mini-guide-background.ytmusic-app-layout,
tp-yt-app-drawer,
tp-yt-app-drawer #contentContainer,
#scrim.tp-yt-app-drawer {{
    background-color: transparent !important;
    background: transparent !important;
    background-image: none !important;
}}

/* Eliminate YouTube's muddy player-page canvas blur */
#background.ytmusic-player-page,
ytmusic-player-page #background,
ytmusic-player-page canvas {{
    display: none !important;
    opacity: 0 !important;
    visibility: hidden !important;
}}

/* ==========================================================================
   2. TOTAL ELIMINATION OF BORDERS & DIVIDERS ACROSS ALL PANELS
   ========================================================================== */
#nav-bar-divider,
#guide-spacer,
#nav-bar-background,
.ytmusic-guide-section-renderer #divider,
#contents.ytmusic-item-section-renderer > *.ytmusic-item-section-renderer,
ytmusic-responsive-list-item-renderer,
tp-yt-paper-dialog,
#chips-wrapper.ytmusic-chip-cloud-renderer,
#guide-builder-banner,
ytmusic-guide-signin-promo-renderer,
ytmusic-player-bar {{
    border: none !important;
    border-top: none !important;
    border-bottom: none !important;
    border-left: none !important;
    border-right: none !important;
    box-shadow: none !important;
}}

/* ==========================================================================
   3. SIDEBAR / GUIDE NAVIGATION
   ========================================================================== */
ytmusic-guide-entry-renderer tp-yt-paper-item {{
    border-radius: 12px !important;
    margin: 2px 8px !important;
    transition: background-color 0.2s ease !important;
}}

ytmusic-guide-entry-renderer:hover tp-yt-paper-item {{
    background-color: rgba(255, 255, 255, 0.05) !important;
}}

ytmusic-guide-entry-renderer[active] tp-yt-paper-item,
ytmusic-guide-entry-renderer[is-active] tp-yt-paper-item {{
    background-color: rgba({pri_r}, {pri_g}, {pri_b}, 0.16) !important;
    color: {pri} !important;
}}

ytmusic-guide-entry-renderer[active] yt-icon,
ytmusic-guide-entry-renderer[is-active] yt-icon,
ytmusic-guide-entry-renderer[active] .title,
ytmusic-guide-entry-renderer[is-active] .title {{
    color: {pri} !important;
}}

/* ==========================================================================
   4. TOP NAVBAR & SEARCH BAR
   ========================================================================== */
ytmusic-nav-bar {{
    display: flex !important;
    justify-content: flex-end !important;
    align-items: center !important;
    padding-right: 12px !important;
    box-shadow: none !important;
    border: none !important;
}}

ytmusic-nav-bar > * {{
    opacity: 1 !important;
    pointer-events: auto !important;
}}

ytmusic-nav-bar .left-content {{
    order: 1 !important;
    display: flex !important;
    align-items: center !important;
    padding-left: 12px !important;
    margin-right: auto !important;
}}

ytmusic-nav-bar .left-content > * {{
    margin-right: 0.5rem !important;
}}

ytmusic-nav-bar .center-content,
ytmusic-nav-bar .center-content.ytmusic-nav-bar {{
    order: 2 !important;
    margin: 0 10px 0 0 !important;
    padding: 0 !important;
    flex: 0 0 auto !important;
    width: auto !important;
    position: static !important;
    display: flex !important;
    align-items: center !important;
    overflow: visible !important;
}}

ytmusic-nav-bar .right-content,
ytmusic-nav-bar .right-content.ytmusic-nav-bar {{
    order: 3 !important;
    margin: 0 !important;
    padding: 0 !important;
    flex: 0 0 auto !important;
    display: flex !important;
    align-items: center !important;
    gap: 8px !important;
}}

/* Larger profile picture on the far right */
ytmusic-settings-button,
ytmusic-settings-button tp-yt-paper-icon-button,
ytmusic-settings-button yt-icon-button,
ytmusic-settings-button button,
#avatar-btn {{
    margin: 0 !important;
    padding: 0 !important;
    width: 38px !important;
    min-width: 38px !important;
    max-width: 38px !important;
    height: 38px !important;
    min-height: 38px !important;
    max-height: 38px !important;
    aspect-ratio: 1 / 1 !important;
    border-radius: 50% !important;
    display: flex !important;
    align-items: center !important;
    justify-content: center !important;
    overflow: hidden !important;
}}

ytmusic-nav-bar .right-content yt-img-shadow,
ytmusic-nav-bar .right-content img,
ytmusic-settings-button yt-img-shadow,
ytmusic-settings-button img,
#avatar-btn yt-img-shadow,
#avatar-btn img {{
    width: 38px !important;
    min-width: 38px !important;
    max-width: 38px !important;
    height: 38px !important;
    min-height: 38px !important;
    max-height: 38px !important;
    aspect-ratio: 1 / 1 !important;
    border-radius: 50% !important;
    object-fit: cover !important;
    display: block !important;
    overflow: hidden !important;
}}

/* Search bar: body background, clean centered icon until clicked */
ytmusic-search-box {{
    width: 38px !important;
    min-width: 38px !important;
    max-width: 38px !important;
    height: 38px !important;
    margin: 0 !important;
    padding: 0 !important;
    position: relative !important;
    box-sizing: border-box !important;
    background: transparent !important;
    border: none !important;
    outline: none !important;
    transition: width 0.22s ease, min-width 0.22s ease, max-width 0.22s ease !important;
}}

ytmusic-search-box .search-container.ytmusic-search-box {{
    width: 100% !important;
    height: 38px !important;
    margin: 0 !important;
    padding: 0 !important;
    box-sizing: border-box !important;
    background: transparent !important;
    border: none !important;
    outline: none !important;
    box-shadow: none !important;
}}

ytmusic-search-box .search-box.ytmusic-search-box {{
    width: 100% !important;
    height: 38px !important;
    margin: 0 !important;
    box-sizing: border-box !important;
    background-color: {solid_bg} !important;
    background: {solid_bg} !important;
    border: none !important;
    outline: none !important;
    box-shadow: none !important;
}}

ytmusic-search-box:not(:focus-within):not([opened]) .search-box.ytmusic-search-box {{
    padding: 0 !important;
    display: flex !important;
    align-items: center !important;
    justify-content: center !important;
    border: 1px solid rgba(255, 255, 255, 0.1) !important;
    border-radius: 999px !important;
    cursor: pointer !important;
}}

ytmusic-search-box:not(:focus-within):not([opened]) .search-icon.ytmusic-search-box {{
    margin: 0 !important;
    padding: 0 !important;
    width: 20px !important;
    height: 20px !important;
    display: flex !important;
    align-items: center !important;
    justify-content: center !important;
    position: static !important;
}}

/* Keep input clickable over the icon so clicking immediately focuses it */
ytmusic-search-box:not(:focus-within):not([opened]) input.ytmusic-search-box {{
    opacity: 0 !important;
    position: absolute !important;
    inset: 0 !important;
    width: 100% !important;
    height: 100% !important;
    padding: 0 !important;
    margin: 0 !important;
    cursor: pointer !important;
    pointer-events: auto !important;
    z-index: 2 !important;
}}

ytmusic-search-box:not(:focus-within):not([opened]) #clear-button {{
    display: none !important;
}}

ytmusic-search-box[opened],
ytmusic-search-box:focus-within {{
    width: 320px !important;
    min-width: 320px !important;
    max-width: 320px !important;
}}

ytmusic-search-box[opened] .search-box.ytmusic-search-box,
ytmusic-search-box:focus-within .search-box.ytmusic-search-box {{
    padding: 0 12px !important;
    display: flex !important;
    align-items: center !important;
    border: 1px solid {pri} !important;
    border-radius: 12px !important;
}}

ytmusic-search-box input.ytmusic-search-box {{
    color: {fg} !important;
    caret-color: {pri} !important;
}}

ytmusic-search-box input.ytmusic-search-box::placeholder {{
    color: {fg_muted} !important;
}}

ytmusic-search-box .search-icon.ytmusic-search-box,
ytmusic-search-box:focus-within .search-icon.ytmusic-search-box,
ytmusic-search-box[opened] .search-icon.ytmusic-search-box {{
    color: {pri} !important;
}}

#suggestion-list.ytmusic-search-box:not(:has(ytmusic-search-suggestion)) {{
    display: none !important;
}}

#suggestion-list.ytmusic-search-box:has(ytmusic-search-suggestion) {{
    background-color: {solid_bg} !important;
    background: {solid_bg} !important;
    border: 1px solid rgba({pri_r}, {pri_g}, {pri_b}, 0.25) !important;
    border-radius: 12px !important;
    box-shadow: 0 12px 32px rgba(0, 0, 0, 0.7) !important;
    overflow: hidden !important;
}}

ytmusic-search-suggestions-section {{
    background: transparent !important;
    border: none !important;
    box-shadow: none !important;
}}

ytmusic-search-suggestion {{
    color: {fg} !important;
}}

ytmusic-search-suggestion:hover,
ytmusic-search-suggestion[aria-selected="true"] {{
    background-color: rgba({pri_r}, {pri_g}, {pri_b}, 0.14) !important;
    color: {pri} !important;
}}

/* ==========================================================================
   5. PLAYER BAR, MINIPLAYER HOST, CONTROLS & TIME SLIDER (THEMED)
   ========================================================================== */
ytmusic-app ytmusic-player-bar,
ytmusic-app .ytMusicMiniPlayerHost {{
    background-color: {solid_bg} !important;
    background: {solid_bg} !important;
    border: 1px solid rgba(255, 255, 255, 0.08) !important;
    border-radius: 16px !important;
    box-shadow: 0 8px 28px rgba(0, 0, 0, 0.65) !important;
    overflow: visible !important;
}}

#player-bar-background,
ytmusic-app-layout #player-bar-background {{
    background: transparent !important;
    border: none !important;
    box-shadow: none !important;
    overflow: visible !important;
}}

ytmusic-player-bar .left-controls,
ytmusic-player-bar .middle-controls,
ytmusic-player-bar .right-controls {{
    background: transparent !important;
}}

ytmusic-player-bar .title.ytmusic-player-bar,
.ytMusicMiniPlayerHost .title {{
    color: {fg} !important;
}}

ytmusic-player-bar .byline.ytmusic-player-bar,
ytmusic-player-bar .time-info.ytmusic-player-bar,
.ytMusicMiniPlayerHost .byline,
.ytMusicMiniPlayerHost .time-info {{
    color: {fg_muted} !important;
}}

/* Play / Pause button */
ytmusic-app ytmusic-player-bar #play-pause-button,
ytmusic-app ytmusic-player-bar #play-pause-button tp-yt-paper-icon-button,
ytmusic-app ytmusic-player-bar #play-pause-button button,
ytmusic-app .ytMusicMiniPlayerHost #play-pause-button,
ytmusic-app .ytMusicMiniPlayerHost [aria-label="Play"],
ytmusic-app .ytMusicMiniPlayerHost [aria-label="Pause"] {{
    background-color: rgba({pri_r}, {pri_g}, {pri_b}, 0.18) !important;
    color: {pri} !important;
    border: 1px solid rgba({pri_r}, {pri_g}, {pri_b}, 0.45) !important;
    border-radius: 50% !important;
    transition: background-color 0.15s ease, color 0.15s ease !important;
}}

ytmusic-app ytmusic-player-bar #play-pause-button:hover,
ytmusic-app ytmusic-player-bar #play-pause-button:hover tp-yt-paper-icon-button,
ytmusic-app ytmusic-player-bar #play-pause-button:hover button,
ytmusic-app .ytMusicMiniPlayerHost #play-pause-button:hover,
ytmusic-app .ytMusicMiniPlayerHost [aria-label="Play"]:hover,
ytmusic-app .ytMusicMiniPlayerHost [aria-label="Pause"]:hover {{
    background-color: {pri} !important;
    color: {on_pri} !important;
}}

ytmusic-player-bar yt-icon-button:hover,
ytmusic-player-bar tp-yt-paper-icon-button:hover,
.ytMusicMiniPlayerHost yt-icon-button:hover,
.ytMusicMiniPlayerHost tp-yt-paper-icon-button:hover,
.ytMusicMiniPlayerHost button:hover {{
    color: {pri} !important;
}}

.ytMusicMiniPlayerHost [aria-pressed="true"] {{
    color: {pri} !important;
}}

/* Progress bar container variables (pierces Shadow DOM & Cairo MiniPlayer) */
ytmusic-app ytmusic-player-bar #progress-bar.ytmusic-player-bar,
ytmusic-app ytmusic-player-bar #progress-bar.ytmusic-player-bar tp-yt-paper-progress,
ytmusic-app ytmusic-player-bar #progress-bar.ytmusic-player-bar #sliderBar,
ytmusic-app ytmusic-player-bar tp-yt-paper-slider,
ytmusic-app ytmusic-player-bar tp-yt-paper-progress,
ytmusic-app .ytMusicMiniPlayerHost,
ytmusic-app .ytMusicMiniPlayerProgressBarWrapper,
ytmusic-app .ytMusicMiniPlayerProgressBarWrapper tp-yt-paper-slider,
ytmusic-app .ytMusicMiniPlayerProgressBarWrapper tp-yt-paper-progress {{
    --paper-slider-height: 4px !important;
    --paper-slider-active-color: {pri} !important;
    --paper-slider-secondary-color: rgba({pri_r}, {pri_g}, {pri_b}, 0.35) !important;
    --paper-slider-container-color: rgba(255, 255, 255, 0.22) !important;
    --paper-slider-bar-color: rgba(255, 255, 255, 0.22) !important;
    --paper-slider-knob-color: {pri} !important;
    --paper-slider-knob-start-color: {pri} !important;
    --paper-slider-knob-start-border-color: {pri} !important;
    --paper-slider-pin-color: {pri} !important;

    --paper-progress-active-color: {pri} !important;
    --paper-progress-secondary-color: rgba({pri_r}, {pri_g}, {pri_b}, 0.35) !important;
    --paper-progress-container-color: rgba(255, 255, 255, 0.22) !important;
    --ytmusic-player-bar-progress-color: {pri} !important;
    --yt-spec-static-brand-red: {pri} !important;
    --yt-spec-themed-red: {pri} !important;
    --yt-spec-brand-icon-active: {pri} !important;
    --yt-spec-call-to-action: {pri} !important;
}}

/* Sit cleanly inside the top of the rounded player bar so top/hover isn't clipped */
ytmusic-app ytmusic-player-bar #progress-bar.ytmusic-player-bar,
ytmusic-app .ytMusicMiniPlayerProgressBarWrapper {{
    top: 2px !important;
    left: 16px !important;
    right: 16px !important;
    width: auto !important;
    transform: none !important;
    overflow: visible !important;
    z-index: 5 !important;
}}

/* Rounded track + theme ONLY played fill & playhead thumb (never full-width scrubber) */
.ytMusicMiniPlayerProgressBarWrapper [class*="ProgressBarLine"],
.ytMusicMiniPlayerProgressBarWrapper [class*="Track"] {{
    border-radius: 999px !important;
}}

.ytMusicMiniPlayerProgressBarWrapper [class*="ProgressBarPlayed"],
.ytMusicMiniPlayerProgressBarWrapper [style*="linear-gradient"] {{
    background: {pri} !important;
    background-color: {pri} !important;
    background-image: none !important;
    border-radius: 999px !important;
}}

.ytMusicMiniPlayerProgressBarWrapper [class*="PlayheadDot"],
.ytMusicMiniPlayerProgressBarWrapper [class*="Playhead"] > div {{
    background: {pri} !important;
    background-color: {pri} !important;
    border-radius: 50% !important;
    box-shadow: 0 0 8px rgba({pri_r}, {pri_g}, {pri_b}, 0.6) !important;
}}

ytmusic-app .ytMusicMiniPlayerProgressBarWrapper #progress-bar,
ytmusic-app .ytMusicMiniPlayerProgressBarWrapper tp-yt-paper-slider {{
    top: 0 !important;
    left: 0 !important;
    right: 0 !important;
    width: 100% !important;
    overflow: visible !important;
}}

#progress-bar.ytmusic-player-bar #progressContainer.tp-yt-paper-progress,
#progress-bar.ytmusic-player-bar #sliderBar.tp-yt-paper-slider,
.ytMusicMiniPlayerProgressBarWrapper #progressContainer.tp-yt-paper-progress,
.ytMusicMiniPlayerProgressBarWrapper #sliderBar.tp-yt-paper-slider {{
    background-color: rgba(255, 255, 255, 0.18) !important;
    border-radius: 999px !important;
}}

#progress-bar.ytmusic-player-bar #primaryProgress.tp-yt-paper-progress,
#progress-bar.ytmusic-player-bar #primaryProgress,
.ytMusicMiniPlayerProgressBarWrapper #primaryProgress.tp-yt-paper-progress,
.ytMusicMiniPlayerProgressBarWrapper #primaryProgress {{
    background: {pri} !important;
    background-color: {pri} !important;
    background-image: none !important;
    border-radius: 999px !important;
}}

#progress-bar.ytmusic-player-bar #secondaryProgress.tp-yt-paper-progress,
#progress-bar.ytmusic-player-bar #secondaryProgress,
.ytMusicMiniPlayerProgressBarWrapper #secondaryProgress.tp-yt-paper-progress,
.ytMusicMiniPlayerProgressBarWrapper #secondaryProgress {{
    background: rgba({pri_r}, {pri_g}, {pri_b}, 0.35) !important;
    background-color: rgba({pri_r}, {pri_g}, {pri_b}, 0.35) !important;
}}

#progress-bar.ytmusic-player-bar:hover,
.ytMusicMiniPlayerProgressBarWrapper:hover {{
    --paper-slider-height: 6px !important;
}}

/* Draggable thumb / knob always crisp & visible */
#progress-bar.ytmusic-player-bar #sliderKnob.tp-yt-paper-slider .slider-knob-inner,
#progress-bar.ytmusic-player-bar #sliderKnob.tp-yt-paper-slider,
.ytMusicMiniPlayerProgressBarWrapper #sliderKnob.tp-yt-paper-slider .slider-knob-inner,
.ytMusicMiniPlayerProgressBarWrapper #sliderKnob.tp-yt-paper-slider {{
    opacity: 1 !important;
    transform: scale(1) !important;
    background-color: {pri} !important;
    border-color: {pri} !important;
    box-shadow: 0 0 8px rgba({pri_r}, {pri_g}, {pri_b}, 0.55) !important;
}}

/* Volume Slider */
tp-yt-paper-slider#volume-slider {{
    --paper-slider-active-color: {pri} !important;
    --paper-slider-knob-color: {pri} !important;
    --paper-slider-container-color: rgba(255, 255, 255, 0.22) !important;
}}

tp-yt-paper-slider#volume-slider #primaryProgress {{
    background: {pri} !important;
    background-color: {pri} !important;
}}

/* ==========================================================================
   6. FLOATING MINIPLAYER (MATCHING SOLID COLOR, BORDERLESS)
   ========================================================================== */
ytmusic-miniplayer,
ytmusic-miniplayer.ytmusic-app,
#miniplayer,
#player.ytmusic-miniplayer {{
    background-color: {solid_bg} !important;
    background: {solid_bg} !important;
    border: 1px solid rgba(255, 255, 255, 0.08) !important;
    border-radius: 14px !important;
    box-shadow: 0 12px 36px rgba(0, 0, 0, 0.7) !important;
    overflow: hidden !important;
}}

ytmusic-miniplayer #song-image,
ytmusic-miniplayer #video,
ytmusic-miniplayer .thumbnail-image {{
    border-radius: 10px !important;
    border: none !important;
}}

ytmusic-miniplayer [is-mini-player] {{
    background: transparent !important;
    border: none !important;
    box-shadow: none !important;
}}

/* ==========================================================================
   7. QUEUE ITEMS, CHIPS & SCROLLBAR ACCENTS
   ========================================================================== */
ytmusic-player-queue-item {{
    border: none !important;
    border-bottom: none !important;
    border-radius: 10px !important;
    margin: 2px 0 !important;
    transition: background-color 0.15s ease !important;
}}

ytmusic-player-queue-item:hover {{
    background-color: rgba(255, 255, 255, 0.05) !important;
}}

ytmusic-player-queue-item[selected] {{
    background-color: rgba({pri_r}, {pri_g}, {pri_b}, 0.16) !important;
}}

ytmusic-player-queue-item[selected] .song-title {{
    color: {pri} !important;
}}

/* Active player controls (shuffle, repeat, like) */
ytmusic-player-bar tp-yt-paper-icon-button[aria-pressed="true"],
ytmusic-player-bar yt-button-shape button[aria-pressed="true"] {{
    color: {pri} !important;
}}

/* Tabs (Up Next, Lyrics, Comments, Related) */
tp-yt-paper-tab.iron-selected {{
    color: {pri} !important;
}}

paper-tabs #selectionBar {{
    background-color: {pri} !important;
}}

/* Play button */
ytmusic-play-button-shape {{
    --ytmusic-play-button-icon-color: {on_pri} !important;
    --ytmusic-play-button-background-color: {pri} !important;
}}

/* Chips (single crisp pill, no double-layered .gradient-box ghosting) */
ytmusic-chip-cloud-chip-renderer {{
    background: transparent !important;
    border: none !important;
    height: auto !important;
    min-height: 0 !important;
    align-self: center !important;
}}

ytmusic-chip-cloud-chip-renderer .gradient-box.ytmusic-chip-cloud-chip-renderer {{
    background: transparent !important;
    border: none !important;
    padding: 0 !important;
    margin: 0 !important;
    box-shadow: none !important;
}}

ytmusic-chip-cloud-chip-renderer a.ytmusic-chip-cloud-chip-renderer {{
    background: rgba(255, 255, 255, 0.08) !important;
    color: {fg} !important;
    border: none !important;
    border-radius: 8px !important;
    height: 32px !important;
    min-height: 32px !important;
    padding: 0 12px !important;
    display: inline-flex !important;
    align-items: center !important;
}}

ytmusic-chip-cloud-chip-renderer a.ytmusic-chip-cloud-chip-renderer yt-formatted-string {{
    color: inherit !important;
}}

ytmusic-chip-cloud-chip-renderer[chip-style="STYLE_PRIMARY"] a.ytmusic-chip-cloud-chip-renderer,
ytmusic-chip-cloud-chip-renderer[chip-style="STYLE_LARGE_TRANSLUCENT_AND_SELECTED_WHITE"] a.ytmusic-chip-cloud-chip-renderer,
ytmusic-chip-cloud-chip-renderer[selected] a.ytmusic-chip-cloud-chip-renderer,
ytmusic-chip-cloud-chip-renderer[is-selected] a.ytmusic-chip-cloud-chip-renderer {{
    background-color: rgba({pri_r}, {pri_g}, {pri_b}, 0.16) !important;
    color: {pri} !important;
    border: 1px solid {pri} !important;
}}

/* Fix black text on dark buttons (e.g. Save button) */
button.yt-spec-button-shape-next--mono.yt-spec-button-shape-next--filled,
button.yt-spec-button-shape-next--mono.yt-spec-button-shape-next--tonal {{
    background-color: rgba(255, 255, 255, 0.08) !important;
    color: {pri} !important;
}}

/* Minimalist Scrollbar */
::-webkit-scrollbar {{
    width: 6px !important;
    height: 6px !important;
}}

::-webkit-scrollbar-track {{
    background: transparent !important;
}}

::-webkit-scrollbar-thumb {{
    background: rgba({outl_r}, {outl_g}, {outl_b}, 0.25) !important;
    border-radius: 999px !important;
}}

::-webkit-scrollbar-thumb:hover {{
    background: {pri} !important;
}}
"""

with open(css_path, 'w') as f:
    f.write(css_content)

print(f"Updated YouTube Music theme at {css_path} with solid background {solid_bg}")
EOF
