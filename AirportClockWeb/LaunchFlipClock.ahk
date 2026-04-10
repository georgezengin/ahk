#Requires AutoHotkey v2.0
#SingleInstance Force
; ============================================
; Airport Split-Flap Clock Launcher (Borderless)
; ============================================

; --- Configuration ---
WINDOW_WIDTH := 880
WINDOW_HEIGHT := 280
INITIAL_X := A_ScreenWidth - 920
INITIAL_Y := 50

HTML_PATH := A_ScriptDir "\flipclock.html"
HTML_PATH_URI := "file://" StrReplace(HTML_PATH, "\", "/")

; --- Launch Browser in App Mode ---
browserPath := ""
winTitleMatch := ""  ; For WinWait

; Try Edge first (most likely on Win11)
edgePaths := [
    "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    "C:\Program Files\Microsoft\Edge\Application\msedge.exe"
]

for path in edgePaths {
    if FileExist(path) {
        browserPath := path
        winTitleMatch := "ahk_exe msedge.exe"
        break
    }
}

; Try Chrome if Edge not found
if (browserPath = "") {
    chromePaths := [
        "C:\Program Files\Google\Chrome\Application\chrome.exe",
        "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"
    ]
    
    for path in chromePaths {
        if FileExist(path) {
            browserPath := path
            winTitleMatch := "ahk_exe chrome.exe"
            break
        }
    }
}

if (browserPath = "") {
    MsgBox("Neither Chrome nor Edge found!`nPlease install Chrome or Edge for the best experience.")
    ExitApp()
}

; Launch browser in app mode with specific window size/position
cmd := '"' browserPath '" --app="' HTML_PATH_URI '" --window-size=' WINDOW_WIDTH ',' WINDOW_HEIGHT ' --window-position=' INITIAL_X ',' INITIAL_Y ' --disable-features=TranslateUI --no-first-run --no-default-browser-check'
Run(cmd,,, &pid)

; Wait for window to appear and get its handle
SetTimer(CheckForWindow, 500)

global ClockHwnd := 0
global ClickThrough := false

checkCount := 0
CheckForWindow() {
    global ClockHwnd, winTitleMatch, pid, checkCount
    checkCount++
    
    ; Look for the browser window with our HTML file in the title
    if (ClockHwnd = 0) {
        ; Try finding by process and checking window title
        DetectHiddenWindows(0)
        hwnd := WinExist(winTitleMatch)
        
        if (hwnd && WinGetPID(hwnd) = pid) {
            ; Found it, make it borderless
            ClockHwnd := hwnd
            MakeBorderless()
            SetTimer(CheckForWindow, 0)  ; Stop checking
            TrayTip("Airport Flip Clock", "Ready! Drag to move, Ctrl+Win+C toggle click-through, Esc to close")
        }
    }
    
    ; Give up after 30 seconds
    if (checkCount > 60) {
        SetTimer(CheckForWindow, 0)
        TrayTip("Error", "Could not find browser window")
    }
}

MakeBorderless() {
    global ClockHwnd
    
    ; Remove window borders (WS_CAPTION, WS_THICKFRAME, etc.)
    ; Keep WS_VISIBLE and WS_POPUP
    WinSetStyle("-0xCF0000", ClockHwnd)  ; Remove title bar, border, sizing frame
    
    ; Set exact size and position (don't move, just resize)
    WinGetPos(&currX, &currY,,, ClockHwnd)
    WinMove(currX, currY, WINDOW_WIDTH, WINDOW_HEIGHT, ClockHwnd)
    
    ; Make always on top
    WinSetAlwaysOnTop(1, ClockHwnd)
    
    ; Redraw
    WinRedraw(ClockHwnd)
    
    ; Enable dragging by tracking mouse movement
    SetTimer(CheckDrag, 10)
}

; --- Dragging Support ---
global DragStartX := 0
global DragStartY := 0
global WinStartX := 0
global WinStartY := 0
global IsDragging := false

checkDrag() {
    global ClockHwnd, DragStartX, DragStartY, WinStartX, WinStartY, IsDragging, ClickThrough
    
    if (ClockHwnd = 0 || !WinExist(ClockHwnd))
        return
    
    ; Check if right mouse button is held (for dragging)
    if (GetKeyState("RButton", "P")) {
        if (!IsDragging) {
            ; Start dragging - only if mouse is over our window
            MouseGetPos(,, &hwndUnderMouse)
            if (hwndUnderMouse != ClockHwnd && hwndUnderMouse) {
                ; Check if it's a child window
                parentHwnd := DllCall("GetAncestor", "Ptr", hwndUnderMouse, "UInt", 2, "Ptr")  ; GA_ROOT
                if (parentHwnd != ClockHwnd)
                    return
            }
            
            IsDragging := true
            MouseGetPos(&DragStartX, &DragStartY)
            WinGetPos(&WinStartX, &WinStartY,,, ClockHwnd)
        } else {
            ; Continue dragging
            MouseGetPos(&currX, &currY)
            newX := WinStartX + (currX - DragStartX)
            newY := WinStartY + (currY - DragStartY)
            WinMove(newX, newY,,, ClockHwnd)
        }
    } else {
        IsDragging := false
    }
}

; --- Global Hotkeys ---

; Ctrl+Win+C to toggle click-through mode
^#c:: {
    global ClockHwnd, ClickThrough
    
    if (ClockHwnd = 0 || !WinExist(ClockHwnd)) {
        TrayTip("Error", "Clock window not found")
        return
    }
    
    ClickThrough := !ClickThrough
    
    if ClickThrough {
        WinSetExStyle("+0x20", ClockHwnd)  ; WS_EX_CLICKTHROUGH
        TrayTip("Click-through ON", "Airport Flip Clock")
    } else {
        WinSetExStyle("-0x20", ClockHwnd)
        TrayTip("Click-through OFF", "Drag anywhere to move")
    }
}

; Esc to close the clock window
#HotIf WinExist("Airport Flip Clock")
Escape:: {
    global ClockHwnd
    if (ClockHwnd && WinExist(ClockHwnd)) {
        WinClose(ClockHwnd)
    }
    ExitApp()
}
#HotIf

; Close script when window closes
SetTimer(MonitorWindow, 1000)
MonitorWindow() {
    global ClockHwnd
    if (ClockHwnd && !WinExist(ClockHwnd)) {
        ExitApp()
    }
}
