' Avvia il widget sul desktop senza mostrare finestre nere.
Set sh = CreateObject("WScript.Shell")
qui = CreateObject("Scripting.FileSystemObject").GetParentFolderName(WScript.ScriptFullName)
sh.Run "powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & qui & "\widget.ps1""", 0, False
