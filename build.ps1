# Buduje aplikację i (opcjonalnie) uruchamia ją w symulatorze.
#   .\build.ps1              -> zwykła wersja: bin\ScrambleTimer.prg
#   .\build.ps1 -Dev         -> wersja deweloperska: + narzędzia dev (x/3000) i logi w konsoli
#   .\build.ps1 -Run         -> build + uruchomienie w symulatorze (łączy się z -Dev)
#   .\build.ps1 -Test        -> testy jednostkowe w symulatorze
#   .\build.ps1 -Beta        -> paczka do Connect IQ Store jako beta: bin\ScrambleTimer-beta.iq
#   .\build.ps1 -Package     -> paczka do Connect IQ Store (wersja publiczna): bin\ScrambleTimer.iq
#   .\build.ps1 -Device xyz  -> inny zegarek (na przyszłość)
param(
    [switch]$Dev,
    [switch]$Run,
    [switch]$Test,
    [switch]$Beta,
    [switch]$Package,
    [string]$Device = "vivoactive5",
    [string]$Key = "$env:USERPROFILE\.connectiq\developer_key.der"
)
$ErrorActionPreference = "Stop"

$sdk = (Get-Content "$env:APPDATA\Garmin\ConnectIQ\current-sdk.cfg").Trim()
$jungle = Join-Path $PSScriptRoot "monkey.jungle"

# Beta w Connect IQ Store musi mieć inny identyfikator niż wersja publiczna (manifest.xml).
# Ten identyfikator ma zostać na stałe: kolejne bety wgrywane z nim aktualizują tę samą betę.
$betaAppId = "538290235364460391b9636e804da0ab"

if ($Beta -or $Package) {
    # -e: paczka .iq z wersjami dla wszystkich zegarków z manifestu, -r: bez narzędzi dev i logów.
    if ($Beta) {
        $manifest = Get-Content (Join-Path $PSScriptRoot "manifest.xml") -Raw -Encoding UTF8
        $manifest = $manifest -replace 'id="[0-9a-f]{32}"', "id=`"$betaAppId`""
        [IO.File]::WriteAllText((Join-Path $PSScriptRoot "manifest-beta.xml"), $manifest)
        $jungle = Join-Path $PSScriptRoot "beta.jungle"
        $iq = Join-Path $PSScriptRoot "bin\ScrambleTimer-beta.iq"
    } else {
        $iq = Join-Path $PSScriptRoot "bin\ScrambleTimer.iq"
    }
    New-Item -ItemType Directory -Force (Join-Path $PSScriptRoot "bin") | Out-Null
    & "$sdk\bin\monkeyc.bat" -e -f $jungle -o $iq -y $Key -r -w
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    Write-Host "Gotowe: $iq"
    exit 0
}
$compileArgs = @("-d", $Device, "-f", $jungle, "-y", $Key, "-w")

if ($Test) {
    $prg = Join-Path $PSScriptRoot "bin\ScrambleTimer-test.prg"
    $compileArgs += @("-o", $prg, "-t")
} elseif ($Dev) {
    $prg = Join-Path $PSScriptRoot "bin\ScrambleTimer-dev.prg"
    $compileArgs += @("-o", $prg)
} else {
    # -r: wersja "release", kompilator wycina kod oznaczony (:debug), czyli narzędzia dev i logi.
    $prg = Join-Path $PSScriptRoot "bin\ScrambleTimer.prg"
    $compileArgs += @("-o", $prg, "-r")
}

& "$sdk\bin\monkeyc.bat" @compileArgs
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

if ($Run -or $Test) {
    if (-not (Get-Process simulator -ErrorAction SilentlyContinue)) {
        Start-Process "$sdk\bin\simulator.exe"
        Start-Sleep -Seconds 6
    }
    if ($Test) {
        & "$sdk\bin\monkeydo.bat" $prg $Device /t
    } else {
        & "$sdk\bin\monkeydo.bat" $prg $Device
    }
}
