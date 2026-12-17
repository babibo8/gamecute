@echo off
setlocal
chcp 65001 >nul
pushd "%~dp0" || exit /b 1
"runtime\node.exe" "server\local.mjs"
set "result=%errorlevel%"
if not "%result%"=="0" pause
popd
exit /b %result%
