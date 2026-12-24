#Requires AutoHotkey v2.0
#SingleInstance Force
#UseHook True
#Include <StartWithWindows>

StartWithWindows.AddToMenu(A_TrayMenu, , {RequireUIAccess: true})

*F19::{
    Run '"C:\Program Files\Nirsoft\NirCmd\nircmd.exe" mutesysvolume 2 default_record',, "Hide"
}
