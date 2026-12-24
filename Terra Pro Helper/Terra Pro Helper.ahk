#Requires AutoHotkey v2.0
#SingleInstance Force
#Include <StartWithWindows>

;@Ahk2Exe-SetName Terra Pro Helper
;@Ahk2Exe-SetDescription Terra Pro Helper
;@Ahk2Exe-SetMainIcon TerraPro.ico

PendingPollingChanges := []
RestoreTrayIcon()
OnMessage(0x0404, HandleTrayClick)

F14 Up::QueuePollingChange("next")

HandleTrayClick(wParam, lParam, msg, hwnd)
{
    ; AutoHotkey's tray callback normally opens the menu on WM_RBUTTONUP.
    if hwnd = A_ScriptHwnd && lParam = 0x0205 {
        SetTimer(ShowPollingMenu, -1)
        return 0
    }
}

ShowPollingMenu()
{
    static showing := false
    if showing
        return

    showing := true
    try {
        CoordMode("Mouse", "Screen")
        CoordMode("Menu", "Screen")
        MouseGetPos(&x, &y)
        status := StrSplit(RunPollingAction("status"), "|")

        A_TrayMenu.Delete()
        if status.Length = 2 {
            rates := Menu()
            for rate in StrSplit(status[2], ",") {
                label := FormatPollingRate(rate)
                rates.Add(label, QueuePollingChange.Bind("set", rate))
                if rate = status[1]
                    rates.Check(label)
            }
            A_TrayMenu.Add("Set polling rate", rates)
        } else {
            A_TrayMenu.Add("Set polling rate", IgnoreMenuItem)
            A_TrayMenu.Disable("Set polling rate")
        }

        A_TrayMenu.Add()
        StartWithWindows.AddToMenu(A_TrayMenu, , {Append: true})
        A_TrayMenu.Add()
        A_TrayMenu.AddStandard()
        A_TrayMenu.Show(x, y)
    } finally {
        showing := false
    }
}

IgnoreMenuItem(*)
{
}

FormatPollingRate(rate)
{
    return RegExReplace(rate, "(\d)(\d{3})$", "$1,$2") " Hz"
}

QueuePollingChange(action, rate := 0, *)
{
    global PendingPollingChanges

    Critical()
    PendingPollingChanges.Push({Action: action, Rate: rate})
    if PendingPollingChanges.Length = 1
        SetTimer(ApplyPollingChanges, -1)
}

ApplyPollingChanges()
{
    global PendingPollingChanges

    lastConfirmed := ""
    loop {
        change := PendingPollingChanges[1]
        confirmed := RunPollingAction(change.Action, change.Rate, &wasBusy)
        if wasBusy {
            ; The tray menu is reading the mouse. Retry without dropping the press.
            SetTimer(ApplyPollingChanges, -25)
            break
        }

        if RegExMatch(confirmed, "^\d+$")
            lastConfirmed := confirmed

        Critical()
        PendingPollingChanges.RemoveAt(1)
        moreChanges := PendingPollingChanges.Length > 0
        Critical("Off")
        if !moreChanges
            break
    }

    if lastConfirmed != ""
        ShowPollingRateNotification(lastConfirmed)
}

RunPollingAction(action, rate := 0, &wasBusy := false)
{
    static busy := false
    wasBusy := busy
    if wasBusy
        return ""

    busy := true
    bridgeDir := A_ProgramFiles "\OpenMouse-Bridge\native-hid"
    node := bridgeDir "\node\node.exe"
    helper := A_ScriptDir "\SwitchPollingRate.mjs"
    resultPath := ""

    try {
        if !FileExist(node) || !FileExist(helper)
            throw Error("The OpenMouse Bridge runtime or SwitchPollingRate.mjs is missing.")

        result := Buffer(260 * 2, 0)
        if !DllCall("GetTempFileNameW", "Str", A_Temp, "Str", "TPS", "UInt", 0, "Ptr", result)
            throw OSError()
        resultPath := StrGet(result, "UTF-16")

        command := Format('"{1}" "{2}" "{3}" "{4}" {5} {6}', node, helper, bridgeDir, resultPath, action, rate)
        exitCode := RunWait(command, A_ScriptDir, "Hide")
        response := Trim(FileRead(resultPath, "UTF-8"), " `t`r`n")
        if exitCode != 0
            throw Error(response != "" ? response : "OpenMouse Bridge exited with code " exitCode ".")

        return response
    } catch as err {
        OutputDebug("Terra Pro Helper: " err.Message "`n")
        return ""
    } finally {
        busy := false
        if resultPath != ""
            FileDelete(resultPath)
    }
}

ShowPollingRateNotification(rate)
{
    static notificationWasShown := false

    SetTimer(RestoreTrayIcon, 0)

    if notificationWasShown {
        ; Windows can ignore TrayTip() alone. Re-registering the tray icon
        ; dismisses its current notification before we request the next one.
        TrayTip()
        A_IconHidden := true
        Sleep(200)
        A_IconHidden := false
    }

    icon := A_ScriptDir "\" rate "Hz.ico"
    if FileExist(icon)
        TraySetIcon(icon)
    else
        RestoreTrayIcon()

    Sleep(50)
    ; Use the current tray icon, suppress sound, and request the large icon.
    TrayTip("Polling rate changed to " FormatPollingRate(rate), "Terra Pro Helper", 4 | 16 | 32)
    notificationWasShown := true
    SetTimer(RestoreTrayIcon, -500)
}

RestoreTrayIcon()
{
    icon := A_ScriptDir "\TerraPro.ico"
    if FileExist(icon)
        TraySetIcon(icon)
}
