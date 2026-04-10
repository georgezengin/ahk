#Requires AutoHotkey v2.0
#SingleInstance Force
; ============================================
; Airport Style Digital Clock (AHK GUI)
; IBM Terminal Green Phosphor Style
; ============================================

; --- Configuration ---
DIGIT_COLOR := "0xf95519"      ; IBM terminal green phosphor
BG_COLOR := "0x0a0a0a"         ; Very dark background
FONT_SIZE := 64                ; Digit size
FONT_NAME := "3270 Nerd Font Mono"  ; IBM terminal-like font (monospace)
OPACITY := 240                 ; Window transparency (0-255)
ALWAYS_ON_TOP := true

; --- Create GUI ---
ClockGui := Gui("+AlwaysOnTop -Caption +ToolWindow")
ClockGui.BackColor := BG_COLOR
ClockGui.SetFont("s" FONT_SIZE " c" DIGIT_COLOR, FONT_NAME)

; Create time display (wider to fit seconds)
TimeText := ClockGui.Add("Text", "x20 y20 w520 Center", "00:00:00")

; Create date display
ClockGui.SetFont("s16 c0xc0cfc0")
DateText := ClockGui.Add("Text", "x20 y100 w500 Center", "")

; Show window (default position: top-right)
ClockGui.Show("x" (A_ScreenWidth - 580) " y50 w560 h140 NoActivate")
WinSetTransparent(51, ClockGui)

; Make window click-through after showing (so we can drag first)
; We'll use Ctrl+Win+C to toggle click-through mode

; --- Update Timer ---
SetTimer(UpdateClock, 1000)
UpdateClock()

UpdateClock() {
    global TimeText, DateText
    currentTime := FormatTime(, "HH:mm:ss")
    TimeText.Value := currentTime
    currentDate := FormatTime(, "dddd - MMMM dd - yyyy")
    DateText.Value := currentDate
}

; --- Dragging with Right-Click ---
; Use WM_NCHITTEST to make the window draggable anywhere
OnMessage(0x84, WM_NCHITTEST)

WM_NCHITTEST(wParam, lParam, msg, hwnd) {
    global ClockGui
    if (hwnd = ClockGui.Hwnd)
        return 2  ; HTCAPTION - allows dragging the window
}

; --- Hotkeys ---
; Ctrl+Win+C to toggle click-through mode
^#c:: {
    global ClockGui
    static clickThrough := false
    clickThrough := !clickThrough
    
    if clickThrough {
        ClockGui.Opt("+E0x20")  ; Click-through on
        TrayTip("Click-through ON", "Airport Clock")
    } else {
        ClockGui.Opt("-E0x20")  ; Click-through off (allows interaction)
        TrayTip("Click-through OFF - Drag anywhere", "Airport Clock")
    }
}

; Close with Escape when focused
#HotIf WinActive("ahk_class AutoHotkeyGUI")
Escape::ExitApp()
#HotIf
