@echo off
rem KIT research tools: double-click installer for Windows.
rem It runs the same one-line installer as the workshop instructions:
rem   irm https://raw.githubusercontent.com/jiewenTsai/kitverse/main/windows/install.ps1 ^| iex
rem If Windows shows "Windows protected your PC", click "More info", then "Run anyway".
rem If raw.githubusercontent.com is limited or blocked, the same file comes from jsDelivr.
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}; try { $s = irm -UseBasicParsing https://raw.githubusercontent.com/jiewenTsai/kitverse/main/windows/install.ps1 } catch { $s = irm -UseBasicParsing https://cdn.jsdelivr.net/gh/jiewenTsai/kitverse@main/windows/install.ps1 }; iex ($s -replace '^\uFEFF', '')"
echo.
pause
