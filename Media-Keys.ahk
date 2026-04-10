#Requires AutoHotkey v2.0
#SingleInstance Force
; ============================
; Media-Keys.ahk (main script)
; ============================ 

; This script defines global hotkeys for volume and media controls, as well as a hotkey to toggle microphone mute. It also includes debug hotkeys to list audio devices and their properties. The script uses the AppLauncher module to bind hotkeys for launching applications.

;#Include "%A_ScriptDir%\AppLauncher.ahk" ; Include the AppLauncher module for activating or running applications

; ------------------------------------------------------------
;  Volume & Media HOTKEYS
; ------------------------------------------------------------
; Mouse only

; Win+mouse - volume and media controls using the wheel and buttons
#WheelUp:: Send "{Volume_Up 1}"
#WheelDown:: Send "{Volume_Down 1}"
#MButton:: Send "{Volume_Mute}"
#LButton:: Send "{Volume_Down 5}"
#RButton:: Send "{Volume_Up 5}"

; lctrl+win keys - media controls using mouse buttons with left ctrl
<^#MButton:: Send "{Media_Play_Pause}"
<^#LButton:: Send "{Media_Prev}"
<^#RButton:: Send "{Media_Next}"

; lalt+win - media controls using mouse buttons with left alt
<!#LButton:: Send "{Media_Play_Pause}"
<!#RButton:: Send "{Media_Stop}"

; win+Keyboard - media controls using keyboard keys with win
#m:: Send "{Volume_Mute}"
#PgDn:: Send "{Media_Next}"
#PgUp:: Send "{Media_Prev}"

; lctrl+win p - play/pause
<^#p:: Send "{Media_Play_Pause}"

<^#v:: {
    ; Launch screensaver: WM_SYSCOMMAND (0x112) with SC_SCREENSAVE (0xF140)
    SendMessage(0x112, 0xF140, 0,,"Program Manager")
}


; ------------------------------------------------------------
;  MUTE MICROPHONE — Ctrl + Shift + M
; ------------------------------------------------------------

^+m:: {
    micMuted := SoundGetMute(,"Microphone")
    SoundSetMute(!micMuted, , "Microphone")
}

; ; Create instance and bind hotkeys
; ; Bind Ctrl+Shift+C to Calculator
; AppLauncher.BindHotkey("^+c", "Calculator", "calc.exe")

; ; Bind Ctrl+Shift+N to Notepad
; AppLauncher.BindHotkey("^+n", "ahk_class Notepad", "notepad.exe")

; ; Spotify (example)
; AppLauncher.BindHotkey("^+p", "Spotify", A_AppData "\Spotify\Spotify.exe")

; start calculator with Ctrl + Shift + C
^+c::ActivateOrRun("Calculator", "calc.exe")

; start notepad with Ctrl + Shift + N
^+n::ActivateOrRun("ahk_exe notepad.exe", "notepad.exe")


; ^+m:: { ; Ctrl + Shift + M to toggle microphone mute
;     local dev := "" ; Default to default recording device
;     Loop {
;         try {
;             ; Get the IMMEndpoint interface for the device index
;             ; IID_IMMEndpoint = {1BE09788-30D4-413D-AD2E-21012F6EE251}
;             endpoint := SoundGetInterface("{1BE09788-30D4-413D-AD2E-21012F6EE251}", , A_Index)
;             ; Call GetDataFlow (Index 3 in vtable): 0=Playback, 1=Capture
;             try {
;                 ComCall(3, endpoint, "uint*", &flow := 0)
;             }
;             catch Error as err {
;                 flow := "ERR"
;                 OutputDebug "Error calling GetDataFlow for device index " A_Index ": " err.Message
;                 continue ; Skip to next device
;             }
            
;             ; Get the device name for debugging
;             devName := SoundGetName(, A_Index)
;             OutputDebug "Device: " devName "`nData Flow: " (flow == 0 ? "Playback" : (flow == 1 ? "Capture" : "Unknown"))            
;             if (flow == 1) { ; 1 = eCapture (Recording device)
;                 try {
;                     micMuted := SoundGetMute(, A_Index)
;                     SoundSetMute(!micMuted, , A_Index)
;                     OutputDebug "Muted device: " devName
;                 }
;                 catch Error as err {
;                     ; Handle error if device not found or other issues
;                     MsgBox "Error toggling mute for device: " devName "`n`nDetails: " err.Message
;                 }
;             }
;         }
;         catch {
;             break ; Exit loop when no more devices are found
;         }
;     }
; }

; ------------------------------------------------------------
;  DEBUG HOTKEYS
; ------------------------------------------------------------

+#d:: {
    msg := ""
    loop {
        try {
            name := SoundGetName(, dev := A_Index)
        }
        catch {
            break
        }

        try {
            vol := Round(SoundGetVolume(, dev))
        }
        catch {
            vol := "<Error retrieving volume>"
        }

        try {
            iface := SoundGetInterface(dev, name, dev)
            try {
                iface.GetDataFlow(&flow)
            }
            catch {
                flow := "ERR"
            }
        }
        catch {
            flow := "Err" dev
            ;msg .= A_Index ": " name " | iface FAIL`n"
            ;continue
        }


        msg .= A_Index " -> " Format("{:-40} < vol= {:2} >`n",  name, vol) ;flow= {:5} || , flow) ;" || vol=" vol "`n" ;" || flow=" flow "`n" 
    }
    A_Clipboard := msg
    ;MsgBox msg "`n`n(Copied to clipboard)"
    ShowTooltipUntilMouseMoves( msg )
}

ShowTooltipUntilMouseMoves(text) {
    MouseGetPos &x0, &y0

    ToolTip(text, x0 + 10, y0 + 10)

    ; Create a bound callback and store it
    global _tooltipWatcher := WatchMouseMove.Bind(x0, y0)

    ; Start timer
    SetTimer(_tooltipWatcher, 10)
}

WatchMouseMove(x0, y0) {
    MouseGetPos &x, &y

    if (x != x0 || y != y0) {
        ToolTip() ; hide tooltip

        ; Stop the timer using the SAME bound function
        global _tooltipWatcher
        SetTimer(_tooltipWatcher, 0)
    }
}

ActivateOrRun(winTitle, exePath) {
    if WinExist(winTitle) {
        WinActivate()
    } else {
        Run(exePath)
    }
}

; ------------------------------------------------------------
;  AIRPORT CLOCK — Win + Alt + C
; ------------------------------------------------------------

global ClockGui := ""
global TimeText := ""
global DateText := ""

<!#z:: ToggleAirportClock()

ToggleAirportClock() {
    global ClockGui, TimeText, DateText
    
    ; Close existing clock if already open
    if (IsObject(ClockGui)) {
        SetTimer(UpdateClockDisplay, 0)
        ClockGui.Destroy()
        ClockGui := ""
        ShowTooltipUntilMouseMoves("Airport Clock Closed") ;, "")
        return
    }
    
    ; --- Configuration ---
    DIGIT_COLOR := "0xf95519"      ; IBM terminal green phosphor
    BG_COLOR := "0x000000"         ; Very dark background
    FONT_SIZE := 64                ; Digit size
    FONT_NAME := "3270 Nerd Font Mono"  ; IBM terminal-like font (monospace)
    OPACITY := 240                 ; Window transparency (0-255)
    ALWAYS_ON_TOP := true

    ; --- Create GUI ---
    ClockGui := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20") ; Click-through (WS_EX_TRANSPARENT)
    ClockGui.BackColor := BG_COLOR
    ClockGui.SetFont("s" FONT_SIZE " c" DIGIT_COLOR, FONT_NAME)

    ; Create time display (wider to fit seconds)
    TimeText := ClockGui.Add("Text", "x20 y20 w520 Center", "00:00:00")

    ; Create date display
    ClockGui.SetFont("s16 c0xc0cfc0")
    DateText := ClockGui.Add("Text", "x20 y100 w500 Center", "")

    ; Show window (default position: top-right)
    ClockGui.Show("x" (A_ScreenWidth - 580) " y50 w560 h140 NoActivate")
    WinSetTransparent(76, ClockGui)

    ; Make window click-through after showing (so we can drag first)
    ; We'll use Ctrl+Win+C to toggle click-through mode

    ; --- Update Timer ---
    SetTimer(UpdateClockDisplay, 1000)
    UpdateClockDisplay()
    
    ShowTooltipUntilMouseMoves("Airport Clock Started`nClick-through mode ON`nCtrl-win-c to toggle`nEsc to close")

    ; --- Dragging with Right-Click ---
    ; Use WM_NCHITTEST to make the window draggable anywhere
    OnMessage(0x84, WM_NCHITTEST)

    WM_NCHITTEST(wParam, lParam, msg, hwnd) {
        global ClockGui
        if (hwnd = ClockGui.Hwnd)
            return 2  ; HTCAPTION - allows dragging the window
    }
}

UpdateClockDisplay() {
    global TimeText, DateText
    if (!IsObject(TimeText))
        return
    currentTime := FormatTime(, "HH:mm:ss")
    TimeText.Value := currentTime
    currentDate := FormatTime(, "dddd - MMMM dd - yyyy")
    DateText.Value := currentDate
}

; Ctrl+Win+C to toggle click-through mode (global hotkey - works even when click-through is on)
^#c:: {
    global ClockGui
    static clickThrough := true
    if (IsObject(ClockGui)) {
        clickThrough := !clickThrough
        
        if clickThrough {
            ClockGui.Opt("+E0x20")  ; Click-through on
            ShowTooltipUntilMouseMoves("Airport Clock Click-through ON")
        } else {
            ClockGui.Opt("-E0x20")  ; Click-through off (allows interaction)
            ShowTooltipUntilMouseMoves("Airport Clock Click-through OFF - Drag anywhere")
        }
    }
}