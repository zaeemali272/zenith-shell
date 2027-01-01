import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "../Settings"
pragma Singleton

Singleton {
    id: service

    // --- Core Unified State ---
    property var trackedPlayer: null
    property bool isActuallyPlaying: false
    property real currentPos: 0
    property string currentTrackId: ""
    property bool mediaFocus: true
    
    // --- "Unbreakable" Variables ---
    property var _playerStack: ([])        
    property var _playerStates: ({})       
    property bool _initialized: false
    property bool _isResetting: false
    
    // --- Configuration: Fickle Sources ---
    readonly property var fickleIdentities: [
        "zen", "chrom", "fox", "brave", "vivaldi", "opera", "edge", 
        "chromium", "webkit", "anime", "youtube", "netflix", "twitch", "crunchyroll"
    ]
    
    // --- Configuration: Blacklist (Chat apps, etc) ---
    readonly property var blacklistIdentities: [
        "whatsapp", "telegram", "messenger", "discord", "slack", "chating", "chat"
    ]

    // --- Helper Logic ---
    function formatMediaTitle(title, identity) {
        if (!title) return "Unknown Media";
        let id = identity ? identity.toLowerCase() : "";
        
        if (id.includes("mpv") || id.includes("vlc") || id.includes("celluloid")) {
            title = title.replace(/\.(mp3|mp4|mkv|avi|flac|wav|ogg|webm|mov|m4a|wmv|mpg|mpeg)$/i, "");
            title = title.replace(/\s*[\(\[].*?[\)\]]/g, "");
        }
        
        title = title.replace(/ - YouTube$/i, "");
        title = title.replace(/ — Mozilla Firefox$/i, "");
        title = title.replace(/ - Google Chrome$/i, "");
        
        return title.trim() || "Media";
    }

    function formatMediaMetadata(fullText, limit, overflowThreshold) {
        if (!fullText) return "";
        let lim = limit || 34;
        let thresh = (overflowThreshold !== undefined) ? overflowThreshold : 5;
        
        if (fullText.length <= lim + thresh) {
            return fullText;
        }
        
        let target = fullText.substring(0, lim);
        let lastSpace = target.lastIndexOf(" ");
        if (lastSpace > 8) {
            return target.substring(0, lastSpace) + "...";
        }
        return target.substring(0, lim - 3) + "...";
    }

    function isFickle(player) {
        if (!player) return false;
        let id = (player.identity || "").toLowerCase();
        let title = (player.trackTitle || "").toLowerCase();
        for (let i = 0; i < fickleIdentities.length; i++) {
            let term = fickleIdentities[i];
            if (id.includes(term) || title.includes(term)) return true;
        }
        return false;
    }
    
    function isBlacklisted(player) {
        if (!player) return false;
        let id = (player.identity || "").toLowerCase();
        for (let i = 0; i < blacklistIdentities.length; i++) {
            if (id.includes(blacklistIdentities[i])) return true;
        }
        return false;
    }

    function manageFocus(newPlayer) {
        if (!newPlayer || !_initialized || !MediaSettings.autoManageMediaFocus || !service.mediaFocus) return;
        if (newPlayer.playbackState !== MprisPlaybackState.Playing) return;
        if (isBlacklisted(newPlayer)) return;

        let players = Mpris.players.values;
        for (let i = 0; i < players.length; i++) {
            let other = players[i];
            if (other && other !== newPlayer && other.playbackState === MprisPlaybackState.Playing) {
                if (service.trackedPlayer === other && !isBlacklisted(other)) {
                    let idx = _playerStack.indexOf(other);
                    if (idx !== -1) _playerStack.splice(idx, 1);
                    _playerStack.push(other);
                }
                other.pause();
            }
        }
    }

    function updateTrackedPlayer(newPlayer) {
        if (!newPlayer) return;
        
        if (newPlayer.playbackState === MprisPlaybackState.Playing) {
            manageFocus(newPlayer);
        }

        if (service.trackedPlayer !== newPlayer) {
            service.trackedPlayer = newPlayer;
            service.currentTrackId = ""; 
            service._lastPos = -1;
        }

        service.isActuallyPlaying = (newPlayer.playbackState === MprisPlaybackState.Playing);
        if (!_isResetting && newPlayer.position !== undefined) {
            service.currentPos = Number(newPlayer.position);
        }
    }

    // --- Heartbeat Engine ---
    property real _lastPos: -1
    Timer {
        id: engineTimer
        interval: (trackedPlayer && trackedPlayer.playbackState === MprisPlaybackState.Playing) ? 1000 : 4000
        running: Mpris.players.values.length > 0
        repeat: true
        onTriggered: {
            let players = Mpris.players.values;
            let now = Date.now();

            for (let i = 0; i < players.length; i++) {
                let p = players[i];
                let id = p.identity; 
                let state = _playerStates[id] || { pos: -1, advancing: false, lastMove: now };
                
                let moved = (p.position !== state.pos);
                state.advancing = moved;
                if (moved) state.lastMove = now;
                state.pos = p.position;
                state.stalled = (now - state.lastMove > 5000); 
                
                _playerStates[id] = state;
            }

            if (!trackedPlayer) {
                isActuallyPlaying = false;
                return;
            }

            let currentState = _playerStates[trackedPlayer.identity];
            
            if (trackedPlayer.playbackState === MprisPlaybackState.Playing) {
                if (isFickle(trackedPlayer)) {
                    isActuallyPlaying = !(currentState && currentState.stalled);
                } else {
                    isActuallyPlaying = true;
                }
            } else {
                isActuallyPlaying = false;
            }

            if (!_isResetting) {
                currentPos = (trackedPlayer && trackedPlayer.position !== undefined) ? Number(trackedPlayer.position) : 0.0;
            }

            if (trackedPlayer.playbackState !== MprisPlaybackState.Playing || (isFickle(trackedPlayer) && !isActuallyPlaying)) {
                let better = players.find(p => {
                    let s = _playerStates[p.identity];
                    return p.playbackState === MprisPlaybackState.Playing && s && s.advancing && !s.stalled && !isBlacklisted(p);
                });
                if (better && better !== trackedPlayer) updateTrackedPlayer(better);
            }
        }
    }

    Timer {
        id: resetTimer
        repeat: false
        onTriggered: {
            if (trackedPlayer) currentPos = trackedPlayer.position;
            _isResetting = false;
        }
    }

    function triggerReset() {
        _isResetting = true;
        currentPos = 0;
        resetTimer.interval = isFickle(trackedPlayer) ? 2000 : 800;
        resetTimer.restart();
    }

    // --- Event Handlers ---
    Instantiator {
        model: Mpris.players
        onObjectAdded: (key, obj) => {
            if (service.mediaFocus && (!service.trackedPlayer || obj.playbackState === MprisPlaybackState.Playing))
                updateTrackedPlayer(obj);
        }
        onObjectRemoved: (key, obj) => {
            let idx = _playerStack.indexOf(obj);
            if (idx !== -1) _playerStack.splice(idx, 1);
            
            if (service.trackedPlayer === obj) {
                let players = Mpris.players.values;
                let next = players.find(p => p.playbackState === MprisPlaybackState.Playing && !isBlacklisted(p));
                
                service.trackedPlayer = next ? next : (players.length > 0 ? players[0] : null);
                service.isActuallyPlaying = service.trackedPlayer
                    ? (service.trackedPlayer.playbackState === MprisPlaybackState.Playing)
                    : false;
            }
        }
        delegate: Connections {
            target: modelData
            ignoreUnknownSignals: true
            
            function onPlaybackStateChanged() {
                if (modelData.playbackState === MprisPlaybackState.Playing) {
                    _playerStates[modelData.identity] = {
                        pos: modelData.position,
                        advancing: true,
                        lastMove: Date.now(),
                        stalled: false
                    };
                    updateTrackedPlayer(modelData);
                } else if (service.trackedPlayer === modelData && service.mediaFocus) {
                    let players = Mpris.players.values;
                    let active = players.find(p => p !== modelData && p.playbackState === MprisPlaybackState.Playing && !isBlacklisted(p));
                    
                    if (active) {
                        updateTrackedPlayer(active);
                    }
                }
                if (service.trackedPlayer) {
                    service.isActuallyPlaying = (service.trackedPlayer.playbackState === MprisPlaybackState.Playing);
                    if (!_isResetting && service.trackedPlayer.position !== undefined) {
                        service.currentPos = Number(service.trackedPlayer.position);
                    }
                } else {
                    service.isActuallyPlaying = false;
                }
                engineTimer.restart();
            }
            
            function onMetadataChanged() {
                if (modelData.playbackState === MprisPlaybackState.Playing) {
                    updateTrackedPlayer(modelData);
                }
                
                if (service.trackedPlayer === modelData) {
                    let newId = String(modelData.trackTitle + modelData.trackArtist);
                    if (newId !== service.currentTrackId) {
                        service.currentTrackId = newId;
                        service.triggerReset();
                    }
                }
            }
        }
    }

    Timer {
        id: initTimer
        interval: 1000
        running: true
        repeat: false
        onTriggered: _initialized = true
    }

    readonly property var _musicAppTokens: ["spotify", "youtube-music", "pear-desktop", "limusic", "elisa", "rhythmbox", "audacious", "clementine", "cmus", "mpd"]

    function isMusicPlayer(player) {
        if (!player) return false;
        let id = (player.identity || "").toLowerCase();
        let entry = (player.desktopEntry || "").toLowerCase();
        for (let i = 0; i < _musicAppTokens.length; i++) {
            let tok = _musicAppTokens[i];
            if (id.includes(tok) || entry.includes(tok)) return true;
        }
        return false;
    }

    function earbudTargetPlayer() {
        let players = Mpris.players.values;
        if (!players || players.length === 0) return null;
        if (MediaSettings.earbudsMediaFocus === "music_first") {
            let playingMusic = players.find(p => p.playbackState === MprisPlaybackState.Playing && isMusicPlayer(p) && !isBlacklisted(p));
            if (playingMusic) return playingMusic;
            let anyMusic = players.find(p => isMusicPlayer(p) && !isBlacklisted(p));
            if (anyMusic) return anyMusic;
        }
        if (service.trackedPlayer && !isBlacklisted(service.trackedPlayer)) return service.trackedPlayer;
        let playingAny = players.find(p => p.playbackState === MprisPlaybackState.Playing && !isBlacklisted(p));
        return playingAny || players[0];
    }

    readonly property string earbudTargetName: {
        let p = earbudTargetPlayer();
        return p ? (p.identity || "Unknown Player") : "No active player";
    }

    function handleEarbudAction(action) {
        if (!MediaSettings.earbudsControlsEnabled) return;
        let target = earbudTargetPlayer();
        if (!target) return;
        updateTrackedPlayer(target);
        if (action === "play_pause") {
            if (target.playPause) target.playPause();
            else if (target.playbackState === MprisPlaybackState.Playing) target.pause();
            else target.play();
        } else if (action === "next") {
            if (target.next) target.next();
        } else if (action === "prev") {
            if (target.previous) target.previous();
        } else if (action === "stop") {
            if (target.stop) target.stop();
            else if (target.pause) target.pause();
        }
    }

    Component.onCompleted: {
        if (!service.mediaFocus) return;
        let players = Mpris.players.values;
        let active = players.find(p => p.playbackState === MprisPlaybackState.Playing && !isBlacklisted(p));
        if (active) {
            updateTrackedPlayer(active);
        } else if (players.length > 0) {
            trackedPlayer = players[0];
        }
    }
}
