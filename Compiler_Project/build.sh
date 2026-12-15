#!/bin/sh
bison -d 1.y
flex 1.l
gcc lex.yy.c 1.tab.c -o compiler
echo "Done. Run:  ./compiler in.txt     (or: ./compiler file1.txt file2.txt)"
