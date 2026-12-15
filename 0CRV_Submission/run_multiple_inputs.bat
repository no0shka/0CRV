
@echo off
setlocal

set "ROOT=%~dp0"

if not exist "%ROOT%0CRV.exe" (
    echo ERROR: 0CRV.exe not found.
    pause
    exit /b 1
)

if not exist "%ROOT%Examples\bonus_input1.txt" (
    echo ERROR: bonus_input1.txt not found.
    pause
    exit /b 1
)

if not exist "%ROOT%Examples\bonus_input2.txt" (
    echo ERROR: bonus_input2.txt not found.
    pause
    exit /b 1
)

if not exist "%ROOT%Examples\bonus_input3.txt" (
    echo ERROR: bonus_input3.txt not found.
    pause
    exit /b 1
)

pushd "%ROOT%Outputs"

if exist output.txt del output.txt
if exist symbol_table.txt del symbol_table.txt

echo Running multiple input files...

"%ROOT%0CRV.exe" "%ROOT%Examples\bonus_input1.txt" "%ROOT%Examples\bonus_input2.txt" "%ROOT%Examples\bonus_input3.txt"

set "RESULT=%ERRORLEVEL%"

if exist output.txt (
    copy /Y output.txt bonus_multiple_output.txt >nul
    del output.txt
)

if exist symbol_table.txt (
    copy /Y symbol_table.txt bonus_symbol_table_last_input.txt >nul
    del symbol_table.txt
)

popd

echo.
echo All input files processed.
echo Check Outputs\bonus_multiple_output.txt
echo Compiler exit code: %RESULT%

pause
endlocal
