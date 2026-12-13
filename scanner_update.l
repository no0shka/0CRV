
%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>


int had_error = 0;

/* Duplicate text so Bison can use it after scanning */
char *copyText(const char *text)
{
    char *copy = malloc(strlen(text) + 1);

    if (copy != NULL)
        strcpy(copy, text);

    return copy;
}
%}

%option noyywrap yylineno

LETTER      [a-zA-Z_]
ID          {LETTER}[a-zA-Z0-9_]*
INT_NUM     (0|[1-9][0-9]*)
FLOAT_NUM   [0-9]+"."[0-9]+

%%

"int"           { return INT; }
"float"         { return FLOAT; }
"bool"          { return BOOL; }
"string"        { return STRING; }

"if"            { return IF; }
"else"          { return ELSE; }
"while"         { return WHILE; }
"for"           { return FOR; }
"in"            { return IN; }
"range"         { return RANGE; }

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
"%"             { return MOD; }

"!"             { return NOT; }
"="             { return ASSIGN; }

";"             { return SEMICOLON; }
","             { return COMMA; }

"("             { return LPAREN; }
")"             { return RPAREN; }

"{"             { return LBRACE; }
"}"             { return RBRACE; }

"//".*          { }

[ \t\r\n]+      { }

[0-9]+[a-zA-Z_][a-zA-Z0-9_]* {
    fprintf(stderr,
        "Lexical error at line %d: Invalid number '%s'\n",
        yylineno, yytext);
    had_error = 1;
    return INVALID_TOKEN;
}

0[0-9]+ {
    fprintf(stderr,
        "Lexical error at line %d: Leading zeros are not allowed '%s'\n",
        yylineno, yytext);
    had_error = 1;
    return INVALID_TOKEN;
}

\"[^\"\\\n]*\\[^\"\n]*\" {
    fprintf(stderr,
        "Lexical error at line %d: Escape characters are not supported\n",
        yylineno);
    had_error = 1;
    return INVALID_TOKEN;
}

\"[^\"\\\n]*\" {
    yylval.string_value = copyText(yytext);
    return STRING_LITERAL;
}

\"[^\"\n]* {
    fprintf(stderr,
        "Lexical error at line %d: Unterminated string\n",
        yylineno);
    had_error = 1;
    return INVALID_TOKEN;
}

[0-9]+\. {
    fprintf(stderr,
        "Lexical error at line %d: Invalid float '%s'\n",
        yylineno, yytext);
    had_error = 1;
    return INVALID_TOKEN;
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
    yylval.string_value = copyText(yytext);
    return ID;
}

. {
    fprintf(stderr,
        "Lexical error at line %d: Invalid character '%s'\n",
        yylineno, yytext);
    had_error = 1;
    return INVALID_TOKEN;
}

%%
