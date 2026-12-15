@echo off
REM Build the compiler (needs flex, bison, gcc - MSYS2 as in the labs)
bison -d 1.y
flex 1.l
gcc lex.yy.c 1.tab.c -o compiler.exe
echo Done. Run:  compiler.exe in.txt        (or: compiler.exe file1.txt file2.txt)
