# Generuje na nowo pulę 3000 scrambli (TNoodle) dla aplikacji na zegarek.
# Nadpisuje resources/pool/* i source/PoolData.mc. Wymaga JDK 21; pierwsze uruchomienie
# pobiera Mavena i TNoodle z internetu.
#
# Uwaga: nowa pula to inne scramble pod tymi samymi numerami. Licznik x/3000 na zegarku
# zostaje, ale już widziane numery pokażą inne ułożenia.
$ErrorActionPreference = "Stop"
$projectRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
Push-Location $PSScriptRoot
try {
    & .\mvnw.cmd -B -q compile exec:java "-Dexec.args=$projectRoot"
    if ($LASTEXITCODE -ne 0) { throw "Generowanie puli nie powiodło się." }
} finally {
    Pop-Location
}
