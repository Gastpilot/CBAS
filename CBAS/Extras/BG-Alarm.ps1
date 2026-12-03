# CBAS BG-Alarm fuers Handy
# Beobachtet den WoW-Screenshots-Ordner. Macht CBAS bei einer BG-Einladung einen Screenshot
# (Einstellung "Handy-Alarm" in CBAS), schickt dieses Skript eine Push-Nachricht ueber ntfy.sh.
#
# Einmalig: App "ntfy" aufs Handy (Android/iPhone, kostenlos), dort den Kanal abonnieren,
# den dieses Skript beim ersten Start anzeigt. Danach vor dem Anmelden starten (BG-Alarm-starten.bat).
# Fenster offen lassen. Beenden: Fenster schliessen oder Strg+C.
#
# -MitBild   schickt den Screenshot mit (Achtung: Bild liegt dann kurz auf dem ntfy-Server)
# -Ordner    anderer Screenshots-Ordner
param(
    [switch]$MitBild,
    [string]$Ordner
)

$ErrorActionPreference = "Stop"
$hier = $PSScriptRoot
if (-not $Ordner) {
    # Extras -> CBAS -> AddOns -> Interface -> _forever_ (bzw. _retail_)
    $Ordner = Join-Path (Resolve-Path (Join-Path $hier "..\..\..\..")) "Screenshots"
}
if (-not (Test-Path $Ordner)) { New-Item -ItemType Directory -Path $Ordner | Out-Null }

# geheimer Kanal: einmal erzeugen, nur lokal speichern (nie ins Repo)
$kanalDatei = Join-Path $hier "BG-Alarm-Kanal.txt"
if (Test-Path $kanalDatei) {
    $kanal = (Get-Content $kanalDatei -Raw).Trim()
} else {
    $kanal = "cbas-" + ([guid]::NewGuid().ToString("N").Substring(0, 12))
    Set-Content -Path $kanalDatei -Value $kanal -Encoding ASCII
}
$url = "https://ntfy.sh/$kanal"

Write-Host ""
Write-Host "  CBAS BG-Alarm laeuft" -ForegroundColor Magenta
Write-Host "  Screenshots-Ordner: $Ordner"
Write-Host "  Handy-Kanal:        $kanal" -ForegroundColor Yellow
Write-Host "  In der ntfy-App auf '+' tippen und genau diesen Kanal abonnieren."
Write-Host "  Test: in CBAS > Einstellungen > BG-Alarm 'Alarm testen' druecken."
Write-Host "  Fenster offen lassen. Beenden mit Strg+C."
Write-Host ""

function Sende([string]$datei) {
    $zeit = Get-Date -Format "HH:mm:ss"
    $kopf = @{ "Title" = "WoW: BG-Einladung!"; "Priority" = "urgent"; "Tags" = "crossed_swords" }
    try {
        if ($MitBild) {
            $kopf["Filename"] = [System.IO.Path]::GetFileName($datei)
            $kopf["Message"] = "Schnell an den Rechner - die Einladung laeuft ab ($zeit)."
            Invoke-RestMethod -Method Put -Uri $url -InFile $datei -Headers $kopf | Out-Null
        } else {
            Invoke-RestMethod -Method Post -Uri $url -Body "Schnell an den Rechner - die Einladung laeuft ab ($zeit)." -Headers $kopf -ContentType "text/plain; charset=utf-8" | Out-Null
        }
        Write-Host "  $zeit  Push gesendet." -ForegroundColor Green
    } catch {
        Write-Host "  $zeit  Push fehlgeschlagen: $($_.Exception.Message)" -ForegroundColor Red
    }
}

# Ordner beobachten; nach jeder Meldung 30 s Ruhe (falls mehrere Bilder kommen)
$beob = New-Object System.IO.FileSystemWatcher $Ordner, "*.*"
$beob.IncludeSubdirectories = $false
$letzte = [datetime]::MinValue
while ($true) {
    $r = $beob.WaitForChanged([System.IO.WatcherChangeTypes]::Created, 1000)
    if ($r.TimedOut) { continue }
    $name = $r.Name
    if ($name -notmatch '\.(jpe?g|png|tga)$') { continue }
    if (((Get-Date) - $letzte).TotalSeconds -lt 30) { continue }
    $letzte = Get-Date
    Start-Sleep -Milliseconds 1500   # Datei fertig schreiben lassen
    Sende (Join-Path $Ordner $name)
}
