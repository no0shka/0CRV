
%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "y.tab.h"
#include "symbol_table.h"
int had_error = 0;

char *copyText(const char *text)
{
    char *copy = malloc(strlen(text) + 1);

    if (copy != NULL)
        strcpy(copy, text);

    return copy;
}

#define LEX_FAIL() do { had_error = 1; return INVALID_TOKEN; } while (0)
%}

%option noyywrap yylineno

LETTER      [a-zA-Z_]
ID          {LETTER}[a-zA-Z0-9_]*
INT_NUM     (0|[1-9][0-9]*)
FLOAT_NUM   [0-9]+"."[0-9]+

%%

"int" { return INT; }
"float" { return FLOAT; }
"bool" { return BOOL; }
"string" { return STRING; }

"if"            { return IF; }
"else"          { return ELSE; }
"while"         { return WHILE; }

"print"         { return PRINT; }
"endl"          { return ENDL; }

"true"          { return TRUE; }
"false"         { return FALSE; }

"=="            { return EQ; }
"!="            { return NE; }
">="            { return GE; }
"<="            { return LE; }
"&&"            { return AND; }
"||"            { return OR; }

">"             { return GT; }
"<"             { return LT; }

"+"             { return PLUS; }
"-"             { return MINUS; }
"*"             { return MULT; }
"/"             { return DIV; }

"!"             { return NOT; }
"="             { return ASSIGN; }

";"             { return SEMICOLON; }
","             { return COMMA; }

"("             { return LPAREN; }
")"             { return RPAREN; }

"{" { return LBRACE; }

"}"             { return RBRACE; }

"//".*          { }

[ \t\r\n]+      { }

[0-9]+[a-zA-Z_][a-zA-Z0-9_]* {
    fprintf(stderr,
        "Lexical error at line %d: Invalid number '%s'\n",
        yylineno, yytext);
    LEX_FAIL();
}

0[0-9]+ {
    fprintf(stderr,
        "Lexical error at line %d: Leading zeros are not allowed '%s'\n",
        yylineno, yytext);
    LEX_FAIL();
}

\"[^\"\\\n]*\\[^\"\n]*\" {
    fprintf(stderr,
        "Lexical error at line %d: Escape characters are not supported\n",
        yylineno);
    LEX_FAIL();
}

\"[^\"\\\n]*\" {
    yylval.string_value = copyText(yytext);
    return STRING_LITERAL;
}

\"[^\"\n]* {
    fprintf(stderr,
        "Lexical error at line %d: Unterminated string\n",
        yylineno);
    LEX_FAIL();
}

[0-9]+\. {
    fprintf(stderr,
        "Lexical error at line %d: Invalid float '%s'\n",
        yylineno, yytext);
    LEX_FAIL();
}

{FLOAT_NUM} {
    yylval.float_value = atof(yytext);
    return FLOAT_LITERAL;
}

{INT_NUM} {
    yylval.int_value = atoi(yytext);
    return INT_LITERAL;
}

{ID} {

    if (yyleng >= MAX_NAME_LENGTH) {
        fprintf(stderr,
            "Lexical error at line %d: Identifier is too long (max %d characters)\n",
            yylineno, MAX_NAME_LENGTH - 1);
        LEX_FAIL();
    }

    yylval.string_value = copyText(yytext);
    return ID;
}

. {
    fprintf(stderr,
        "Lexical error at line %d: Invalid character '%s'\n",
        yylineno, yytext);
    LEX_FAIL();
}

%%
