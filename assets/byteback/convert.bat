@echo off
chcp 65001 >nul
rem BYTE BACK pictures: assets\byteback\*.png -> data\byteback\*.bin
set PYTHONIOENCODING=utf-8
python "%~dp0convert.py"
pause
