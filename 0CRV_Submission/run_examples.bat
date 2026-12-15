
@echo off
setlocal

REM Get the main submission folder
set "ROOT=%~dp0"

REM Check compiler
if not exist "%ROOT%0CRV.exe" (
    echo ERROR: 0CRV.exe was not found.
    pause
    exit /b 1
)

REM Create folders if missing
if not exist "%ROOT%Examples" mkdir "%ROOT%Examples"
if not exist "%ROOT%Outputs" mkdir "%ROOT%Outputs"

REM Run all tests inside Outputs folder
pushd "%ROOT%Outputs"

echo ========================================
echo Running valid input...
echo ========================================
"%ROOT%0CRV.exe" "%ROOT%Examples\valid_input.txt"
copy /Y output.txt valid_output.txt >nul
if exist symbol_table.txt copy /Y symbol_table.txt valid_symbol_table.txt >nul
del /Q output.txt
if exist symbol_table.txt del /Q symbol_table.txt

echo.
echo ========================================
echo Running lexical error input...
echo ========================================
"%ROOT%0CRV.exe" "%ROOT%Examples\lexical_error.txt"
copy /Y output.txt lexical_error_output.txt >nul
if exist symbol_table.txt copy /Y symbol_table.txt lexical_error_symbol_table.txt >nul
del /Q output.txt
if exist symbol_table.txt del /Q symbol_table.txt

echo.
echo ========================================
echo Running syntax error input...
echo ========================================
"%ROOT%0CRV.exe" "%ROOT%Examples\syntax_error.txt"
copy /Y output.txt syntax_error_output.txt >nul
if exist symbol_table.txt copy /Y symbol_table.txt syntax_error_symbol_table.txt >nul
del /Q output.txt
if exist symbol_table.txt del /Q symbol_table.txt

echo.
echo ========================================
echo Running semantic error input...
echo ========================================
"%ROOT%0CRV.exe" "%ROOT%Examples\semantic_error.txt"
copy /Y output.txt semantic_error_output.txt >nul
if exist symbol_table.txt copy /Y symbol_table.txt semantic_error_symbol_table.txt >nul
del /Q output.txt
if exist symbol_table.txt del /Q symbol_table.txt

popd

echo.
echo All tests completed successfully.
echo Check the Outputs folder.
pause

endlocal
