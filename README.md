# Scramble Timer (Garmin Connect IQ)

Scramble 3×3 i timer na zegarek Garmin. Na razie tylko vívoactive 5.
Wersja na zegarek widgetu [rubiks-cube-scramble-widget](https://github.com/miara1/rubiks-cube-scramble-widget).

## Obsługa

| Działanie | Jak |
| --- | --- |
| Poprzedni / następny scramble | Strzałki ◀ ▶ na dole ekranu |
| Start pomiaru | Przytrzymaj ekran (czerwony), po ~1 s robi się zielony, puść |
| Inspekcja (gdy włączona) | Tapnij = 15 s inspekcji, potem przytrzymaj i puść jak wyżej |
| Stop | Dotknij ekranu albo naciśnij dowolny przycisk |
| Przerwij inspekcję | Dolny przycisk |
| +2 / DNF / usuń ostatnie ułożenie | Przyciski +2 · DNF · ✕ pod czasem (drugie tapnięcie cofa karę, ✕ pyta o potwierdzenie) |
| Lista ułożeń | Przesuń palcem w górę |
| Ustawienia | Przesuń palcem w dół albo przytrzymaj dolny przycisk |

Ustawienia: tryb (scramble + timer / tylko scramble), inspekcja 15 s (wibracje na 8 i 12 s,
+2 po 15 s, DNF od 17 s, jak w WCA) i czyszczenie ułożeń. Po ułożeniu od razu pojawia się nowy scramble.

## Ułożenia i średnie

Zegarek pamięta ostatnie 1000 ułożeń (czas, kara, scramble, data); starsze same wypadają.
Pod czasem widać bieżące ao5 i ao12, liczone jak w WCA: odrzucamy najlepszy i najgorszy czas,
DNF liczy się jako najgorszy, dwa DNF dają DNF, a „-” znaczy, że ułożeń jest jeszcze za mało.

Lista ułożeń pokazuje na górze bieżące i najlepsze ao5/ao12, niżej czasy od najnowszego
(po 50, „Pokaż starsze” dokłada kolejne). Tapnięcie w czas otwiera szczegóły: czas, karę, datę
i scramble, z przyciskami +2 · DNF · ✕.

## Pula scrambli

TNoodle nie działa na zegarku, więc 3000 scrambli random-state generujemy raz na komputerze
([tools/scramble-pool](tools/scramble-pool)) i wkładamy do aplikacji (`resources/pool`, paczki po 100).
Zegarek losuje je bez powtórzeń; po wykorzystaniu wszystkich zaczyna od nowa w innej kolejności.

```powershell
.\tools\scramble-pool\generate.ps1
```

## Budowanie

Wymaga Connect IQ SDK (SDK Manager) i klucza dewelopera w `%USERPROFILE%\.connectiq\developer_key.der`.

```powershell
.\build.ps1            # zwykła wersja -> bin\ScrambleTimer.prg
.\build.ps1 -Dev -Run  # wersja deweloperska w symulatorze (narzędzia dev: pula x/3000, losowe ułożenia, logi)
.\build.ps1 -Test      # testy jednostkowe w symulatorze
.\build.ps1 -Beta      # paczka beta do Connect IQ Store -> bin\ScrambleTimer-beta.iq
.\build.ps1 -Package   # paczka do publikacji w Connect IQ Store -> bin\ScrambleTimer.iq
```

Na zegarek:
- przez Connect IQ Store jako beta (widoczna tylko na Twoim koncie Garmin): wgraj `bin\ScrambleTimer-beta.iq`
  na stronie Connect IQ Developer z zaznaczonym „Beta App”, potem zainstaluj ją przez aplikację Connect IQ
  na telefonie. Beta ma własny identyfikator (w `build.ps1`), więc jej dane są osobne od wersji publicznej;
- albo kablem USB: skopiuj `bin\ScrambleTimer.prg` do `GARMIN\Apps`.

Klucz dewelopera (`developer_key.der`) podpisuje każdą wersję. Zrób jego kopię zapasową i nie wrzucaj go do repo:
bez niego nie da się wydać aktualizacji tej samej aplikacji.

To narzędzie do treningu. Na oficjalnych zawodach obowiązują programy i procedury WCA.
