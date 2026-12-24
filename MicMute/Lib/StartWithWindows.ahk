#Requires AutoHotkey v2.0

class StartWithWindows
{
    ; shortcutName can match an existing .lnk. Options: WorkingDirectory,
    ; InterpreterPath, RequireUIAccess (for uncompiled scripts), and Append.
    static AddToMenu(menu, shortcutName := "", options?)
    {
        if shortcutName = ""
            SplitPath(A_ScriptName, , , , &shortcutName)
        shortcutPath := A_Startup "\" RegExReplace(shortcutName, "i)\.lnk$") ".lnk"
        settings := IsSet(options) ? options : {}
        label := "Start with Windows"

        callback := this.Toggle.Bind(this, menu, label, shortcutPath, settings)
        if settings.HasOwnProp("Append") && settings.Append {
            menu.Add(label, callback)
        } else {
            menu.Insert("1&", label, callback)
            if DllCall("GetMenuItemCount", "Ptr", menu.Handle, "Int") > 1
                menu.Insert("2&")
        }
        this.UpdateCheckmark(menu, label, shortcutPath)
    }

    static Toggle(menu, label, shortcutPath, options, *)
    {
        try {
            if FileExist(shortcutPath)
                FileDelete(shortcutPath)
            else
                this.CreateShortcut(shortcutPath, options)
        } catch as err {
            MsgBox("Could not change startup for " A_ScriptName ".`n`n" err.Message, label, "Icon!")
        }
        this.UpdateCheckmark(menu, label, shortcutPath)
    }

    static UpdateCheckmark(menu, label, shortcutPath)
    {
        if FileExist(shortcutPath)
            menu.Check(label)
        else
            menu.Uncheck(label)
    }

    static CreateShortcut(shortcutPath, options)
    {
        target := A_ScriptFullPath
        arguments := ""
        workingDirectory := options.HasOwnProp("WorkingDirectory") ? options.WorkingDirectory : A_ScriptDir

        if !A_IsCompiled {
            target := options.HasOwnProp("InterpreterPath") ? options.InterpreterPath : A_AhkPath
            if options.HasOwnProp("RequireUIAccess") && options.RequireUIAccess && !RegExMatch(target, "i)_UIA\.exe$") {
                ; AutoHotkey names its UI Access editions after the normal interpreter.
                target := RegExReplace(target, "i)\.exe$", "_UIA.exe")
                if !RegExMatch(target, "i)_UIA\.exe$") || !FileExist(target)
                    throw Error("An AutoHotkey UI Access interpreter was not found.")
            }
            arguments := '"' A_ScriptFullPath '"'
        }

        if !FileExist(target)
            throw Error("The startup executable was not found: " target)

        FileCreateShortcut(target, shortcutPath, workingDirectory, arguments)
    }
}
