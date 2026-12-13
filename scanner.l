
%{
#include <stdio.h>
#include <stdlib.h>

int had_error = 0;
FILE *outputFile;

#define TOKEN(name) fprintf(outputFile, "%-18s %s\n", name, yytext)
%}

%option noyywrap yylineno

LETTER      [a-zA-Z_]
ID          {LETTER}[a-zA-Z0-9_]*
INT_NUM     (0|[1-9][0-9]*)
FLOAT_NUM   [0-9]+"."[0-9]+

%%

"int"           { TOKEN("INT"); }
"float"         { TOKEN("FLOAT"); }
"bool"          { TOKEN("BOOL"); }
"string"        { TOKEN("STRING"); }

"if"            { TOKEN("IF"); }
"else"          { TOKEN("ELSE"); }
"while"         { TOKEN("WHILE"); }
"for"           { TOKEN("FOR"); }
"in"            { TOKEN("IN"); }
"range"         { TOKEN("RANGE"); }

"print"         { TOKEN("PRINT"); }
"endl"          { TOKEN("ENDL"); }

"true"          { TOKEN("TRUE"); }
"false"         { TOKEN("FALSE"); }

"=="            { TOKEN("EQ"); }
"!="            { TOKEN("NE"); }
">="            { TOKEN("GE"); }
"<="            { TOKEN("LE"); }
"&&"            { TOKEN("AND"); }
"||"            { TOKEN("OR"); }

">"             { TOKEN("GT"); }
"<"             { TOKEN("LT"); }

"+"             { TOKEN("PLUS"); }
"-"             { TOKEN("MINUS"); }
"*"             { TOKEN("MULT"); }
"/"             { TOKEN("DIV"); }
"%"             { TOKEN("MOD"); }

"!"             { TOKEN("NOT"); }
"="             { TOKEN("ASSIGN"); }

";"             { TOKEN("SEMICOLON"); }
","             { TOKEN("COMMA"); }

"("             { TOKEN("LPAREN"); }
")"             { TOKEN("RPAREN"); }

"{"             { TOKEN("LBRACE"); }
"}"             { TOKEN("RBRACE"); }

"//".*          { }

[ \t\r\n]+      { }

[0-9]+[a-zA-Z_][a-zA-Z0-9_]* {
    fprintf(outputFile,
        "Lexical error at line %d: Invalid number '%s'\n",
        yylineno, yytext);
    had_error = 1;
}

0[0-9]+ {
    fprintf(outputFile,
        "Lexical error at line %d: Leading zeros are not allowed '%s'\n",
        yylineno, yytext);
    had_error = 1;
}

\"[^\"\\\n]*\\[^\"\n]*\" {
    fprintf(outputFile,
        "Lexical error at line %d: Escape characters are not supported\n",
        yylineno);
    had_error = 1;
}

\"[^\"\\\n]*\" {
    TOKEN("STRING_LITERAL");
}

\"[^\"\n]* {
    fprintf(outputFile,
        "Lexical error at line %d: Unterminated string\n",
        yylineno);
    had_error = 1;
}

[0-9]+\. {
    fprintf(outputFile,
        "Lexical error at line %d: Invalid float '%s'\n",
        yylineno, yytext);
    had_error = 1;
}

{FLOAT_NUM} {
    TOKEN("FLOAT_LITERAL");
}

{INT_NUM} {
    TOKEN("INT_LITERAL");
}

{ID} {
    TOKEN("ID");
}

. {
    fprintf(outputFile,
        "Lexical error at line %d: Invalid character '%s'\n",
        yylineno, yytext);
    had_error = 1;
}

%%

int main(void)
{
    FILE *inputFile = fopen("input.txt", "r");

    if (inputFile == NULL) {
        printf("Error: Cannot open input.txt\n");
        return 1;
    }

    outputFile = fopen("output.txt", "w");

    if (outputFile == NULL) {
        printf("Error: Cannot create output.txt\n");
        fclose(inputFile);
        return 1;
    }

    yyin = inputFile;

    yylex();

    fclose(inputFile);
    fclose(outputFile);

    if (had_error) {
        printf("Scanner finished with lexical errors. Check output.txt\n");
        return 1;
    }

    printf("Scanner finished successfully. Check output.txt\n");
    return 0;
}
