' Start Legal Platform without console window
' Strategy:
'   - First run (venv not created): show window, let user see dep install progress
'   - Subsequent runs (venv exists): silent start, no console window
Set fso = CreateObject("Scripting.FileSystemObject")
Set sh = CreateObject("WScript.Shell")
baseDir = fso.GetParentFolderName(WScript.ScriptFullName)
sh.CurrentDirectory = baseDir

If fso.FolderExists(baseDir & "\backend\venv") Then
    ' venv exists, silent start (run.bat silent mode: popup on error)
    sh.Run "cmd /c run.bat silent", 0, False
Else
    ' First run, show window for init process
    sh.Run "cmd /c run.bat", 1, False
End If
