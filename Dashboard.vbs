' Aggiorna i dati e apre la dashboard in una finestra sua.
Set sh = CreateObject("WScript.Shell")
Set fs = CreateObject("Scripting.FileSystemObject")
qui = fs.GetParentFolderName(WScript.ScriptFullName)
genera = "node """ & qui & "\genera.mjs"""
sh.Run genera, 0, True
url = "file:///" & Replace(Replace(qui & "\dashboard.html", "\", "/"), " ", "%20")
chrome = ""
For Each p In Array("%ProgramFiles%", "%ProgramFiles(x86)%", "%LocalAppData%")
  c = sh.ExpandEnvironmentStrings(p) & "\Google\Chrome\Application\chrome.exe"
  If chrome = "" And fs.FileExists(c) Then chrome = c
Next
If chrome <> "" Then
  sh.Run """" & chrome & """ --app=""" & url & """ --window-size=1100,900", 1, False
Else
  sh.Run """" & qui & "\dashboard.html""", 1, False
End If
