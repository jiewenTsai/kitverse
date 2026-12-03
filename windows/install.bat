@echo off
rem KIT research tools: double-click installer for Windows.
rem It runs the same one-line installer as the workshop instructions:
rem   irm https://raw.githubusercontent.com/jiewenTsai/kitverse/main/windows/install.ps1 ^| iex
rem If Windows shows "Windows protected your PC", click "More info", then "Run anyway".
powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; irm https://raw.githubusercontent.com/jiewenTsai/kitverse/main/windows/install.ps1 | iex"
echo.
pause
