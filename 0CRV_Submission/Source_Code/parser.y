
%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "symbol_table.h"

extern int yylex(void);
extern FILE *yyin;
extern int yylineno;
extern int had_error;

extern void yyrestart(FILE *input_file);
void reset_scanner_state(void);

void yyerror(const char *s);

#define T_UNKNOWN (-1)

/* Get data type name */
static const char *type_name(int t)
{
    switch (t) {
        case TYPE_INT:    return "int";
        case TYPE_FLOAT:  return "float";
        case TYPE_BOOL:   return "bool";
        case TYPE_STRING: return "string";
        default:          return "unknown";
    }
}

/* Print semantic errors */
static void sem_error(const char *msg)
{
    fprintf(stderr,
            "Semantic error at line %d: %s\n",
            yylineno, msg);

    semantic_error = 1;
}

/* Check undeclared variables */
static void error_undeclared(const char *name)
{
    char buf[256];

    snprintf(buf, sizeof(buf),
             "Variable '%s' is not declared", name);

    sem_error(buf);
}

static int is_known(int t)
{
    return t != T_UNKNOWN;
}

static int is_numeric(int t)
{
    return t == TYPE_INT || t == TYPE_FLOAT;
}

static int numeric_result(int a, int b)
{
    return (a == TYPE_FLOAT || b == TYPE_FLOAT)
           ? TYPE_FLOAT : TYPE_INT;
}

/* Check assignment compatibility */
static void check_compat(int target, int expr)
{
    char buf[256];

    if (!is_known(target) || !is_known(expr))
        return;

    if (target == expr)
        return;

    /* int can be assigned to float */
    if (target == TYPE_FLOAT && expr == TYPE_INT)
        return;

    snprintf(buf, sizeof(buf),
             "Type mismatch: cannot assign %s value to %s variable",
             type_name(expr), type_name(target));

    sem_error(buf);
}

/* Conditions must be bool */
static void check_condition(int expr_type, const char *keyword)
{
    char buf[256];

    if (!is_known(expr_type) || expr_type == TYPE_BOOL)
        return;

    snprintf(buf, sizeof(buf),
             "'%s' condition must be bool, got %s",
             keyword, type_name(expr_type));

    sem_error(buf);
}

/* Check logical operands */
static void require_bool_operands(int a, int b, const char *op)
{
    char buf[256];

    if (!is_known(a) || !is_known(b))
        return;

    if (a == TYPE_BOOL && b == TYPE_BOOL)
        return;

    snprintf(buf, sizeof(buf),
             "Operator '%s' requires bool operands", op);

    sem_error(buf);
}
%}

%error-verbose

%union {
    int int_value;
    float float_value;
    char *string_value;
    int typ;
}

%token INT FLOAT BOOL STRING
%token IF ELSE WHILE FOR IN RANGE PRINT ENDL TRUE FALSE
%token EQ NE GT LT GE LE AND OR
%token PLUS MINUS MULT DIV MOD NOT ASSIGN
%token SEMICOLON COMMA LPAREN RPAREN LBRACE RBRACE

%token <string_value> ID STRING_LITERAL
%token <int_value> INT_LITERAL
%token <float_value> FLOAT_LITERAL

%token INVALID_TOKEN

%type <typ> Type dec_id assign_target

%type <typ> Expression LogicalOr LogicalAnd Equality
%type <typ> Relational Additive Multiplicative
%type <typ> Unary Primary

%%

/* =====================================
   PROGRAM AND STATEMENTS
   ===================================== */

Program:
    StatementList
    ;

StatementList:
      /* empty */
    | StatementList Statement
    ;

Statement:
      Declaration
    | Assignment
    | PrintStatement
    | IfStatement
    | WhileStatement
    | ForStatement
    | Block
    ;


/* =====================================
   DECLARATION
   ===================================== */

Declaration:
    Type dec_id ASSIGN Expression SEMICOLON
    {
        check_compat($2, $4);
    }
    ;

Type:
      INT       { $$ = TYPE_INT; }
    | FLOAT     { $$ = TYPE_FLOAT; }
    | BOOL      { $$ = TYPE_BOOL; }
    | STRING    { $$ = TYPE_STRING; }
    ;

dec_id:
    ID
    {
        Symbol *s = lookupSymbol($1);

        if (s == NULL) {
            error_undeclared($1);
            $$ = T_UNKNOWN;
        }
        else {
            $$ = (int)s->type;
        }

        free($1);
    }
    ;


/* =====================================
   ASSIGNMENT
   ===================================== */

Assignment:
    assign_target ASSIGN Expression SEMICOLON
    {
        check_compat($1, $3);
    }
    ;

assign_target:
    ID
    {
        Symbol *s = lookupSymbol($1);

        if (s == NULL) {
            error_undeclared($1);
            $$ = T_UNKNOWN;
        }
        else {
            if (s->is_for_variable) {
                char buf[256];

                snprintf(buf, sizeof(buf),
                         "Cannot assign a value to loop variable '%s'",
                         $1);

                sem_error(buf);
            }

            $$ = (int)s->type;
        }

        free($1);
    }
    ;


/* =====================================
   PRINT
   ===================================== */

PrintStatement:
      PRINT LPAREN Expression RPAREN SEMICOLON
    | PRINT LPAREN ENDL RPAREN SEMICOLON
    ;


/* =====================================
   IF / ELSE
   ===================================== */

IfStatement:
      IF LPAREN Expression RPAREN Block
      {
          check_condition($3, "if");
      }

    | IF LPAREN Expression RPAREN Block ELSE Block
      {
          check_condition($3, "if");
      }
    ;


/* =====================================
   WHILE
   ===================================== */

WhileStatement:
    WHILE LPAREN Expression RPAREN Block
    {
        check_condition($3, "while");
    }
    ;


/* =====================================
   FOR
   ===================================== */

ForStatement:
    FOR LPAREN ID IN RANGE LPAREN
    Expression COMMA Expression
    RPAREN RPAREN Block
    {
        if (is_known($7) && $7 != TYPE_INT)
            sem_error("Range start bound must be int");

        if (is_known($9) && $9 != TYPE_INT)
            sem_error("Range end bound must be int");

        free($3);
    }
    ;


/* =====================================
   BLOCK
   ===================================== */

Block:
    LBRACE StatementList RBRACE
    ;


/* =====================================
   EXPRESSIONS
   ===================================== */

Expression:
    LogicalOr
    {
        $$ = $1;
    }
    ;


/* =====================================
   LOGICAL OR
   ===================================== */

LogicalOr:
      LogicalOr OR LogicalAnd
      {
          require_bool_operands($1, $3, "||");

          $$ = is_known($1) && is_known($3) &&
               $1 == TYPE_BOOL && $3 == TYPE_BOOL
               ? TYPE_BOOL : T_UNKNOWN;
      }

    | LogicalAnd
      {
          $$ = $1;
      }
    ;


/* =====================================
   LOGICAL AND
   ===================================== */

LogicalAnd:
      LogicalAnd AND Equality
      {
          require_bool_operands($1, $3, "&&");

          $$ = is_known($1) && is_known($3) &&
               $1 == TYPE_BOOL && $3 == TYPE_BOOL
               ? TYPE_BOOL : T_UNKNOWN;
      }

    | Equality
      {
          $$ = $1;
      }
    ;


/* =====================================
   EQUALITY
   ===================================== */

Equality:
      Equality EQ Relational
      {
          if (is_known($1) && is_known($3) &&
              !($1 == $3 ||
                (is_numeric($1) && is_numeric($3)))) {

              sem_error("Equality operands must have the same type");
          }

          $$ = is_known($1) && is_known($3)
               ? TYPE_BOOL : T_UNKNOWN;
      }

    | Equality NE Relational
      {
          if (is_known($1) && is_known($3) &&
              !($1 == $3 ||
                (is_numeric($1) && is_numeric($3)))) {

              sem_error("Equality operands must have the same type");
          }

          $$ = is_known($1) && is_known($3)
               ? TYPE_BOOL : T_UNKNOWN;
      }

    | Relational
      {
          $$ = $1;
      }
    ;


/* =====================================
   RELATIONAL
   ===================================== */

Relational:
      Relational LT Additive
      {
          if (is_known($1) && is_known($3) &&
              !(is_numeric($1) && is_numeric($3))) {

              sem_error("Relational operands must be numeric");
          }

          $$ = is_known($1) && is_known($3) &&
               is_numeric($1) && is_numeric($3)
               ? TYPE_BOOL : T_UNKNOWN;
      }

    | Relational LE Additive
      {
          if (is_known($1) && is_known($3) &&
              !(is_numeric($1) && is_numeric($3))) {

              sem_error("Relational operands must be numeric");
          }

          $$ = is_known($1) && is_known($3) &&
               is_numeric($1) && is_numeric($3)
               ? TYPE_BOOL : T_UNKNOWN;
      }

    | Relational GT Additive
      {
          if (is_known($1) && is_known($3) &&
              !(is_numeric($1) && is_numeric($3))) {

              sem_error("Relational operands must be numeric");
          }

          $$ = is_known($1) && is_known($3) &&
               is_numeric($1) && is_numeric($3)
               ? TYPE_BOOL : T_UNKNOWN;
      }

    | Relational GE Additive
      {
          if (is_known($1) && is_known($3) &&
              !(is_numeric($1) && is_numeric($3))) {

              sem_error("Relational operands must be numeric");
          }

          $$ = is_known($1) && is_known($3) &&
               is_numeric($1) && is_numeric($3)
               ? TYPE_BOOL : T_UNKNOWN;
      }

    | Additive
      {
          $$ = $1;
      }
    ;


/* =====================================
   ADDITIVE
   ===================================== */

Additive:
      Additive PLUS Multiplicative
      {
          if (is_known($1) && is_known($3) &&
              !(is_numeric($1) && is_numeric($3))) {

              sem_error("Operator '+' requires numeric operands");
          }

          $$ = is_known($1) && is_known($3) &&
               is_numeric($1) && is_numeric($3)
               ? numeric_result($1, $3) : T_UNKNOWN;
      }

    | Additive MINUS Multiplicative
      {
          if (is_known($1) && is_known($3) &&
              !(is_numeric($1) && is_numeric($3))) {

              sem_error("Operator '-' requires numeric operands");
          }

          $$ = is_known($1) && is_known($3) &&
               is_numeric($1) && is_numeric($3)
               ? numeric_result($1, $3) : T_UNKNOWN;
      }

    | Multiplicative
      {
          $$ = $1;
      }
    ;


/* =====================================
   MULTIPLICATIVE
   ===================================== */

Multiplicative:
      Multiplicative MULT Unary
      {
          if (is_known($1) && is_known($3) &&
              !(is_numeric($1) && is_numeric($3))) {

              sem_error("Operator '*' requires numeric operands");
          }

          $$ = is_known($1) && is_known($3) &&
               is_numeric($1) && is_numeric($3)
               ? numeric_result($1, $3) : T_UNKNOWN;
      }

    | Multiplicative DIV Unary
      {
          if (is_known($1) && is_known($3) &&
              !(is_numeric($1) && is_numeric($3))) {

              sem_error("Operator '/' requires numeric operands");
          }

          $$ = is_known($1) && is_known($3) &&
               is_numeric($1) && is_numeric($3)
               ? numeric_result($1, $3) : T_UNKNOWN;
      }

    | Multiplicative MOD Unary
      {
          if (is_known($1) && is_known($3) &&
              !($1 == TYPE_INT && $3 == TYPE_INT)) {

              sem_error("Operator '%' requires int operands");
          }

          $$ = is_known($1) && is_known($3) &&
               $1 == TYPE_INT && $3 == TYPE_INT
               ? TYPE_INT : T_UNKNOWN;
      }

    | Unary
      {
          $$ = $1;
      }
    ;


/* =====================================
   UNARY
   ===================================== */

Unary:
      MINUS Unary
      {
          if (is_known($2) && !is_numeric($2))
              sem_error("Unary '-' requires a numeric operand");

          $$ = is_known($2) && is_numeric($2)
               ? $2 : T_UNKNOWN;
      }

    | NOT Unary
      {
          if (is_known($2) && $2 != TYPE_BOOL)
              sem_error("Operator '!' requires a bool operand");

          $$ = is_known($2) && $2 == TYPE_BOOL
               ? TYPE_BOOL : T_UNKNOWN;
      }

    | Primary
      {
          $$ = $1;
      }
    ;


/* =====================================
   PRIMARY
   ===================================== */

Primary:
      ID
      {
          Symbol *s = lookupSymbol($1);

          if (s == NULL) {
              error_undeclared($1);
              $$ = T_UNKNOWN;
          }
          else {
              $$ = (int)s->type;
          }

          free($1);
      }

    | INT_LITERAL
      {
          $$ = TYPE_INT;
      }

    | FLOAT_LITERAL
      {
          $$ = TYPE_FLOAT;
      }

    | STRING_LITERAL
      {
          $$ = TYPE_STRING;
          free($1);
      }

    | TRUE
      {
          $$ = TYPE_BOOL;
      }

    | FALSE
      {
          $$ = TYPE_BOOL;
      }

    | LPAREN Expression RPAREN
      {
          $$ = $2;
      }
    ;

%%


/* =====================================
   ERROR HANDLING
   ===================================== */

void yyerror(const char *s)
{
    /* Avoid reporting a syntax error for a lexical error */
    if (!had_error) {
        fprintf(stderr,
                "Syntax error at line %d: %s\n",
                yylineno, s);
    }
}


/* =====================================
   MAIN PROGRAM
   ===================================== */


int main(int argc, char **argv)
{
    int i;
    int rc;
    int file_status;
    int overall_status = 0;

    FILE *input;

    /* Check input arguments */
    if (argc < 2) {
        fprintf(stderr,
                "Usage: %s <input1> <input2> ...\n",
                argv[0]);
        return 64;
    }

    /* Create one output file */
    if (freopen("output.txt", "w", stderr) == NULL) {
        perror("output.txt");
        return 64;
    }

    fprintf(stderr, "========== 0CRV COMPILER ==========\n");
    fprintf(stderr, "Number of input files: %d\n", argc - 1);

    /* Process all input files */
    for (i = 1; i < argc; i++) {

        fprintf(stderr, "\n====================================\n");
        fprintf(stderr, "Input file: %s\n", argv[i]);
        fprintf(stderr, "====================================\n");

        file_status = 0;

        /* Open current input file */
        input = fopen(argv[i], "r");

        if (input == NULL) {
            fprintf(stderr,
                    "Error: Cannot open input file '%s'\n",
                    argv[i]);

            if (overall_status == 0)
                overall_status = 64;

            continue;
        }

        /* Set new scanner input */
        yyin = input;
        yyrestart(yyin);
        reset_scanner_state();

        /* Reset symbol table for this file */
        initSymbolTable();

        /* Parse current file */
        rc = yyparse();

        /* Close symbol table */
        closeSymbolTable();

        /* Check current file result */
        if (had_error) {

            fprintf(stderr,
                    "Compilation failed: Lexical error(s)\n");

            file_status = 2;
        }
        else if (rc != 0) {

            fprintf(stderr,
                    "Compilation failed: Syntax error(s)\n");

            file_status = 1;
        }
        else if (semantic_error) {

            fprintf(stderr,
                    "Compilation failed: Semantic error(s)\n");

            file_status = 3;
        }
        else {

            fprintf(stderr,
                    "Compilation successful!\n");

            fprintf(stderr,
                    "Parsing completed successfully.\n");

            fprintf(stderr,
                    "Semantic checking completed successfully.\n");
        }

        /* Save first encountered error status */
        if (file_status != 0 && overall_status == 0)
            overall_status = file_status;

        fclose(input);
    }

    fprintf(stderr,
            "\n========== ALL FILES PROCESSED ==========\n");

    return overall_status;
}
