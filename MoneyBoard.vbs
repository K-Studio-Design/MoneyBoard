' ============================================================
'  MoneyBoard - apre l'app in una finestra sua, con la sua icona
'  (senza barra degli indirizzi). Se l'app non e' gia' accesa,
'  la avvia in background con avvia_app.bat e aspetta che sia pronta.
'  Se e' accesa ma e' partita prima dell'ultimo aggiornamento dei file
'  dell'app, la riavvia: cosi' si apre sempre la versione nuova.
'  Il collegamento sul Desktop si crea con crea_collegamento.vbs.
' ============================================================
Option Explicit

Dim sh, fso, cartella, indirizzo, venv, mostra, attesa, secondi
Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
cartella = fso.GetParentFolderName(WScript.ScriptFullName)
indirizzo = "http://localhost:8501"
venv = sh.ExpandEnvironmentStrings("%LOCALAPPDATA%") & "\AppSpese\venv"

If AppAccesa() Then
    If ChiudiSeVecchia() Then
        secondi = 0
        Do While AppAccesa() And secondi < 30
            WScript.Sleep 500
            secondi = secondi + 1
        Loop
    End If
End If

If Not AppAccesa() Then
    ' Prima installazione o pacchetti da aggiornare: finestra visibile (si vede l'avanzamento).
    ' Altrimenti l'app parte nascosta.
    mostra = 0
    attesa = 90
    If Not fso.FileExists(venv & "\Scripts\python.exe") Or Not PacchettiAggiornati() Then
        mostra = 1
        attesa = 1200
    End If
    sh.CurrentDirectory = cartella
    sh.Run "cmd /c """"" & cartella & "\avvia_app.bat"" finestra""", mostra, False
    secondi = 0
    Do While Not AppAccesa()
        WScript.Sleep 1000
        secondi = secondi + 1
        If secondi > attesa Then
            MsgBox "MoneyBoard non si e' avviata." & vbCrLf & vbCrLf & _
                   "Apri avvia_app.bat con un doppio clic per vedere il messaggio di errore.", _
                   vbExclamation, "MoneyBoard"
            WScript.Quit 1
        End If
    Loop
End If

ApriFinestra
WScript.Quit 0


' L'app risponde? (controllo diretto su questo PC, senza passare dal proxy)
Function AppAccesa()
    Dim h
    AppAccesa = False
    On Error Resume Next
    Set h = CreateObject("MSXML2.ServerXMLHTTP.6.0")
    h.setProxy 1
    h.setTimeouts 1000, 1000, 1500, 1500
    h.Open "GET", indirizzo & "/_stcore/health", False
    h.Send
    If Err.Number = 0 Then
        If h.Status = 200 Then AppAccesa = True
    End If
    Err.Clear
    On Error GoTo 0
End Function

' L'app accesa e' partita prima dell'ultima modifica ai file dell'app (aggiornamento)?
' Allora la chiude e ritorna True. Cerca i processi "python ... streamlit run app.py".
Function ChiudiSeVecchia()
    Dim wmi, procs, p, riga, dt, ultima, avvio
    ChiudiSeVecchia = False
    ultima = UltimaModifica()
    On Error Resume Next
    Set wmi = GetObject("winmgmts:{impersonationLevel=impersonate}!\\.\root\cimv2")
    Set procs = wmi.ExecQuery("SELECT * FROM Win32_Process WHERE Name LIKE 'python%'")
    Set dt = CreateObject("WbemScripting.SWbemDateTime")
    If Err.Number <> 0 Then
        Err.Clear
        On Error GoTo 0
        Exit Function
    End If
    For Each p In procs
        riga = LCase(p.CommandLine & "")
        If InStr(riga, "streamlit") > 0 And InStr(riga, "app.py") > 0 Then
            dt.Value = p.CreationDate
            avvio = dt.GetVarDate(True)
            If Err.Number = 0 Then
                If avvio < ultima Then
                    p.Terminate
                    ChiudiSeVecchia = True
                End If
            End If
            Err.Clear
        End If
    Next
    Err.Clear
    On Error GoTo 0
End Function

' Data dell'ultima modifica ai file dell'app (app.py, core\*.py, views\*.py)
Function UltimaModifica()
    Dim ultima, sotto, f
    ultima = fso.GetFile(cartella & "\app.py").DateLastModified
    For Each sotto In Array("core", "views")
        If fso.FolderExists(cartella & "\" & sotto) Then
            For Each f In fso.GetFolder(cartella & "\" & sotto).Files
                If LCase(fso.GetExtensionName(f.Name)) = "py" Then
                    If f.DateLastModified > ultima Then ultima = f.DateLastModified
                End If
            Next
        End If
    Next
    UltimaModifica = ultima
End Function

' Stesso controllo di avvia_app.bat: i pacchetti installati corrispondono a requirements.txt?
Function PacchettiAggiornati()
    Dim a, b
    PacchettiAggiornati = False
    a = cartella & "\requirements.txt"
    b = venv & "\requirements.installati.txt"
    If Not fso.FileExists(a) Or Not fso.FileExists(b) Then Exit Function
    PacchettiAggiornati = (Leggi(a) = Leggi(b))
End Function

Function Leggi(percorso)
    Dim f
    Leggi = ""
    If fso.GetFile(percorso).Size = 0 Then Exit Function
    Set f = fso.OpenTextFile(percorso, 1)
    Leggi = f.ReadAll
    f.Close
End Function

' Finestra "app" di Edge (o Chrome): niente schede ne' barra degli indirizzi.
Sub ApriFinestra()
    Dim pf86, pf, loc, candidati, p
    pf86 = sh.ExpandEnvironmentStrings("%ProgramFiles(x86)%")
    pf = sh.ExpandEnvironmentStrings("%ProgramFiles%")
    loc = sh.ExpandEnvironmentStrings("%LOCALAPPDATA%")
    candidati = Array( _
        pf86 & "\Microsoft\Edge\Application\msedge.exe", _
        pf & "\Microsoft\Edge\Application\msedge.exe", _
        loc & "\Microsoft\Edge\Application\msedge.exe", _
        pf & "\Google\Chrome\Application\chrome.exe", _
        pf86 & "\Google\Chrome\Application\chrome.exe", _
        loc & "\Google\Chrome\Application\chrome.exe")
    For Each p In candidati
        If fso.FileExists(p) Then
            sh.Run """" & p & """ --app=" & indirizzo & " --window-size=1440,900", 1, False
            Exit Sub
        End If
    Next
    ' Nessun Edge/Chrome trovato: apre il browser predefinito
    sh.Run indirizzo, 1, False
End Sub
