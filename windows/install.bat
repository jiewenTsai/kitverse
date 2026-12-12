@echo off
rem KIT research tools: double-click installer for Windows.
rem It runs the same one-line installer as the workshop instructions:
rem   irm https://raw.githubusercontent.com/jiewenTsai/kitverse/main/windows/install.ps1 ^| iex
rem If Windows shows "Windows protected your PC", click "More info", then "Run anyway".
rem If raw.githubusercontent.com is limited or blocked, the same file comes from the latest
rem GitHub release (updated whenever main changes), then from jsDelivr (can be hours old).
rem The file is saved first and read as UTF-8 (Windows PowerShell 5.1 would misread jsDelivr's Chinese text).
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}; $f = Join-Path $env:TEMP 'kitverse-install.ps1'; try { Invoke-WebRequest -UseBasicParsing https://raw.githubusercontent.com/jiewenTsai/kitverse/main/windows/install.ps1 -OutFile $f -ErrorAction Stop } catch { try { Invoke-WebRequest -UseBasicParsing https://github.com/jiewenTsai/kitverse/releases/latest/download/install.ps1 -OutFile $f -ErrorAction Stop } catch { Invoke-WebRequest -UseBasicParsing https://cdn.jsdelivr.net/gh/jiewenTsai/kitverse@main/windows/install.ps1 -OutFile $f } }; iex ((Get-Content -LiteralPath $f -Raw -Encoding UTF8) -replace '^\uFEFF', '')"
echo.
pause
