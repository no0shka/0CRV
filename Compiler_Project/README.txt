Compiler Project - Fayoum University - Compiler Design (2026/2027 First Term)
Full compiler using FLEX and BISON  -  custom language "MiniLang"
==========================================================================

FILES
  1.l          FLEX  : Scanner + Symbol Table + Scanner errors
  1.y          BISON : Parser + Parser/Semantic errors + Syntax tree + execution (output)
  symtab.h     Symbol table definition shared by 1.l and 1.y
  compiler.exe Windows executable      (build.bat / build.sh rebuild it)
  in.txt       default input file (like the labs)
  Examples\    example inputs and their outputs (valid / with_errors)

HOW TO BUILD (same as the labs)
  bison -d 1.y
  flex 1.l
  gcc lex.yy.c 1.tab.c -o compiler.exe

HOW TO RUN
  compiler.exe                 -> reads in.txt
  compiler.exe a.txt b.txt     -> BONUS: many input files, ONE output file

OUTPUT FILES
  out.txt        result of the program (the "target" output), one section per input file
  outError.txt   all errors with file name + line number  ("No errors." if the input is valid)
  tree.txt       BONUS: the syntax tree of every valid input file
  symtable.txt   the symbol table (name, type, first line, final value)

THE LANGUAGE (MiniLang)
  int x = 20;            declaration (with or without value:  int y;)
  x = x + 2 * 3;         assignment
  print(x);              print a value
  if (cond): ... end     if
  if (cond): ... else: ... end
  while (cond): ... end  loop
  // comment
  Expressions: + - * /  < > <= >= == !=  ( )  unary -
  Conditions: true = 1, false = 0

PROJECT TASKS CHECKLIST
  [x] Custom language                       -> MiniLang
  [x] Scanner using FLEX                    -> 1.l
  [x] Symbol table inside the Scanner       -> install() in 1.l
  [x] Scanner errors                        -> "Lexical error in line N"
  [x] Parser using BISON                    -> 1.y
  [x] Parser errors                         -> "Syntax error in line N" (+ Semantic errors)
  [x] Reach the target output               -> out.txt
  [x] BONUS 1: syntax tree to a txt file    -> tree.txt
  [x] BONUS 2: many input files -> one output file
