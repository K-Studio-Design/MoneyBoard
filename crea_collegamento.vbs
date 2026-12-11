' ============================================================
'  Crea il collegamento "MoneyBoard" (con l'icona dell'app)
'  sul Desktop e nel menu Start. Basta eseguirlo una volta;
'  se sposti la cartella dell'app, eseguilo di nuovo.
' ============================================================
Option Explicit

Dim sh, fso, cartella, icona, dove, lnk
Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
cartella = fso.GetParentFolderName(WScript.ScriptFullName)
icona = cartella & "\assets\moneyboard.ico"

If Not fso.FileExists(cartella & "\MoneyBoard.vbs") Or Not fso.FileExists(icona) Then
    MsgBox "Mancano MoneyBoard.vbs o assets\moneyboard.ico nella cartella dell'app.", vbExclamation, "MoneyBoard"
    WScript.Quit 1
End If

For Each dove In Array(sh.SpecialFolders("Desktop"), sh.SpecialFolders("Programs"))
    If dove <> "" Then
        Set lnk = sh.CreateShortcut(dove & "\MoneyBoard.lnk")
        lnk.TargetPath = sh.ExpandEnvironmentStrings("%SystemRoot%") & "\System32\wscript.exe"
        lnk.Arguments = """" & cartella & "\MoneyBoard.vbs"""
        lnk.WorkingDirectory = cartella
        lnk.IconLocation = icona & ",0"
        lnk.Description = "Apri MoneyBoard"
        lnk.Save
    End If
Next

MsgBox "Fatto! Trovi MoneyBoard sul Desktop e nel menu Start." & vbCrLf & vbCrLf & _
       "Per averla anche sulla barra delle applicazioni: clic destro sull'icona MoneyBoard del Desktop" & vbCrLf & _
       "-> Mostra altre opzioni -> Aggiungi alla barra delle applicazioni.", vbInformation, "MoneyBoard"
