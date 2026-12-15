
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


int pending_type = -1;       
int after_for = 0;            
int has_for_var = 0;          
char for_var[100];            
%}

%option noyywrap yylineno

LETTER      [a-zA-Z_]
ID          {LETTER}[a-zA-Z0-9_]*
INT_NUM     (0|[1-9][0-9]*)
FLOAT_NUM   [0-9]+"."[0-9]+

%%

"int"           { pending_type = TYPE_INT; after_for = 0; return INT; }
"float"         { pending_type = TYPE_FLOAT; after_for = 0; return FLOAT; }
"bool"          { pending_type = TYPE_BOOL; after_for = 0; return BOOL; }
"string"        { pending_type = TYPE_STRING; after_for = 0; return STRING; }

"if"            { return IF; }
"else"          { return ELSE; }
"while"         { return WHILE; }
"for"           { after_for = 1; return FOR; }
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
"="             { pending_type = -1; return ASSIGN; }   

";"             { pending_type = -1; after_for = 0; has_for_var = 0; return SEMICOLON; }
","             { return COMMA; }

"("             { return LPAREN; }
")"             { return RPAREN; }

"{"             {
    enterScope();                                  
    if (has_for_var) {                           
        addSymbol(for_var, TYPE_INT, 1);
        has_for_var = 0;
    }
    after_for = 0;
    return LBRACE;
}
"}"             { exitScope(); return RBRACE; }

"//".*          { }

[ \t\r\n]+      { }

[0-9]+[a-zA-Z_][a-zA-Z0-9_]* {
    fprintf(stderr,
        "Lexical error at line %d: Invalid number '%s'\n",
        yylineno, yytext);
    had_error = 1;
    pending_type = -1; after_for = 0; return INVALID_TOKEN;
}

0[0-9]+ {
    fprintf(stderr,
        "Lexical error at line %d: Leading zeros are not allowed '%s'\n",
        yylineno, yytext);
    had_error = 1;
    pending_type = -1; after_for = 0; return INVALID_TOKEN;
}

\"[^\"\\\n]*\\[^\"\n]*\" {
    fprintf(stderr,
        "Lexical error at line %d: Escape characters are not supported\n",
        yylineno);
    had_error = 1;
    pending_type = -1; after_for = 0; return INVALID_TOKEN;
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
    pending_type = -1; after_for = 0; return INVALID_TOKEN;
}

[0-9]+\. {
    fprintf(stderr,
        "Lexical error at line %d: Invalid float '%s'\n",
        yylineno, yytext);
    had_error = 1;
    pending_type = -1; after_for = 0; return INVALID_TOKEN;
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
    /* names longer than the symbol table can hold are a lexical error */
    if (yyleng >= MAX_NAME_LENGTH) {
        fprintf(stderr,
            "Lexical error at line %d: Identifier is too long (max %d characters)\n",
            yylineno, MAX_NAME_LENGTH - 1);
        had_error = 1;
        pending_type = -1; after_for = 0; return INVALID_TOKEN;
    }

    if (pending_type != -1) {                     
        addSymbol(yytext, (DataType)pending_type, 0);   
        pending_type = -1;
        after_for = 0;                           
    }
    else if (after_for) {                         
        strcpy(for_var, yytext);                  
        has_for_var = 1;
        after_for = 0;
    }

    yylval.string_value = copyText(yytext);
    return ID;
}

. {
    fprintf(stderr,
        "Lexical error at line %d: Invalid character '%s'\n",
        yylineno, yytext);
    had_error = 1;
    pending_type = -1; after_for = 0; return INVALID_TOKEN;
}

%%

/* Reset scanner state before reading a new input file */

void reset_scanner_state(void)
{
    pending_type = -1;

    after_for = 0;

    has_for_var = 0;

    for_var[0] = '\0';

    had_error = 0;

    yylineno = 1;
}
