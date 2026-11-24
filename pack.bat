@echo off
rem Packs the verification package: the release variant in the nuget folder, and the debug variant in the nuget-debug folder.
rem The previous packages are deleted first.
setlocal

set "PROJECT=%~dp0Verification.Package\Verification.Package.csproj"

call :Pack Release "%~dp0nuget"
if errorlevel 1 exit /b 1

call :Pack Debug "%~dp0nuget-debug"
if errorlevel 1 exit /b 1

exit /b 0

:Pack
if exist "%~2\*.nupkg" del /q "%~2\*.nupkg"
dotnet pack "%PROJECT%" -c %1 -p:Platform=x64 -o "%~2"
if errorlevel 1 (
    echo Packing the %1 variant failed.
    exit /b 1
)
exit /b 0
