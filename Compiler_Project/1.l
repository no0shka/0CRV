%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "symtab.h"
#include "1.tab.h"      /* Contains yylval & token definitions */

void lex_error(const char *msg, const char *text);
%}

%option yylineno

%%
"//".*                          ;   /* comment until end of line */
"int"                           return INT;
"if"                            return IF;
"else"                          return ELSE;
"while"                         return WHILE;
"end"                           return END;
"print"                         return PRINT;

[0-9]+[a-zA-Z_][a-zA-Z0-9_]*    { lex_error("invalid identifier", yytext); }

[a-zA-Z_][a-zA-Z0-9_]*          {   /* identifier -> put it in the symbol table */
                                    yylval.num = install(yytext, yylineno);
                                    return ID;
                                }
[0-9]+                          {   yylval.num = atoi(yytext);
                                    return NUM;
                                }
"=="                            return EQ;
"!="                            return NE;
"<="                            return LE;
">="                            return GE;
[-+*/=<>():;]                   return *yytext;   /* ASCII of the character */
[ \t\r\n]+                      ;   /* skip whitespace (yylineno counts the lines) */
.                               { lex_error("invalid character", yytext); }
%%

int yywrap(void) {
    return 1;  /* Terminates scanning after seeing EOF */
}

/* ---------------- Scanner errors ---------------- */
extern FILE *yyError;
extern char  curFile[];
extern int   errorCount;

void lex_error(const char *msg, const char *text) {
    fprintf(yyError, "%s: Lexical error in line %d: %s '%s'\n", curFile, yylineno, msg, text);
    errorCount++;
}

/* ---------------- Symbol table (built by the Scanner) ---------------- */
Symbol symtab[MAXSYM];
int    symCount = 0;

int install(const char *name, int line) {
    int i;
    for (i = 0; i < symCount; i++)
        if (strcmp(symtab[i].name, name) == 0) return i;      /* already there */
    if (symCount >= MAXSYM) {
        fprintf(stderr, "Symbol table is full\n");
        exit(1);
    }
    strncpy(symtab[symCount].name, name, 63);
    symtab[symCount].name[63] = '\0';
    strcpy(symtab[symCount].type, "-");
    symtab[symCount].declared = 0;
    symtab[symCount].value    = 0;
    symtab[symCount].line     = line;
    return symCount++;
}

void reset_symtab(void) { symCount = 0; }
