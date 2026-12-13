%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "symbol_table.h"

extern int yylex(void);
extern FILE *yyin;
extern int yylineno;
extern int had_error;          /* defined in scanner.l */

void yyerror(const char *s);

#define T_UNKNOWN (-1)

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

static void sem_error(const char *msg)
{
    fprintf(stderr, "Semantic error at line %d: %s\n", yylineno, msg);
    semantic_error = 1;
}

static void error_undeclared(const char *name)
{
    char buf[256];
    snprintf(buf, sizeof(buf), "Variable '%s' is not declared", name);
    sem_error(buf);
}

static int is_known(int t)   { return t != T_UNKNOWN; }
static int is_numeric(int t) { return t == TYPE_INT || t == TYPE_FLOAT; }

static int numeric_result(int a, int b)
{
    return (a == TYPE_FLOAT || b == TYPE_FLOAT) ? TYPE_FLOAT : TYPE_INT;
}

/* expr may be stored in a variable of type target (int -> float is the
   only allowed implicit conversion) */
static void check_compat(int target, int expr)
{
    char buf[256];
    if (!is_known(target) || !is_known(expr)) return;
    if (target == expr) return;
    if (target == TYPE_FLOAT && expr == TYPE_INT) return;
    snprintf(buf, sizeof(buf),
             "Type mismatch: cannot assign %s value to %s variable",
             type_name(expr), type_name(target));
    sem_error(buf);
}

static void check_condition(int expr_type, const char *keyword)
{
    char buf[256];
    if (!is_known(expr_type)) return;
    if (expr_type == TYPE_BOOL) return;
    snprintf(buf, sizeof(buf), "'%s' condition must be bool, got %s",
             keyword, type_name(expr_type));
    sem_error(buf);
}

static void require_bool_operands(int a, int b, const char *op)
{
    char buf[256];
    if (!is_known(a) || !is_known(b)) return;
    if (a == TYPE_BOOL && b == TYPE_BOOL) return;
    snprintf(buf, sizeof(buf), "Operator '%s' requires bool operands", op);
    sem_error(buf);
}
%}

%define parse.error verbose

%union {
    int   int_value;
    float float_value;
    char *string_value;
    int   typ;              /* DataType of an expression / captured variable */
}

%token INT FLOAT BOOL STRING
%token IF ELSE WHILE FOR IN RANGE PRINT ENDL TRUE FALSE
%token EQ NE GT LT GE LE AND OR
%token PLUS MINUS MULT DIV MOD NOT ASSIGN
%token SEMICOLON COMMA LPAREN RPAREN LBRACE RBRACE
%token <string_value> ID STRING_LITERAL
%token <int_value>    INT_LITERAL
%token <float_value>  FLOAT_LITERAL
%token INVALID_TOKEN

%type <typ> Expression LogicalOr LogicalAnd Equality Relational
%type <typ> Additive Multiplicative Unary Primary dec_id assign_target

%%

/* ---------------- Program / statements ---------------- */

Program: StatementList ;

StatementList:
      /* epsilon */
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

Declaration:
    Type dec_id ASSIGN Expression SEMICOLON
    { check_compat($2, $4); }
    ;

/* mid-rule: runs right after the ID token, while the symbol the
   scanner just added (or the earlier declaration, on duplicates)
   is still in the symbol table */
dec_id:
    ID
    {
        Symbol *s = lookupSymbol($1);
        if (s == NULL) { error_undeclared($1); $$ = T_UNKNOWN; }
        else $$ = (int)s->type;
    }
    ;

Type:
      INT
    | FLOAT
    | BOOL
    | STRING
    ;

Assignment:
    assign_target ASSIGN Expression SEMICOLON
    { check_compat($1, $3); }
    ;

assign_target:
    ID
    {
        Symbol *s = lookupSymbol($1);
        if (s == NULL) { error_undeclared($1); $$ = T_UNKNOWN; }
        else {
            if (s->is_for_variable) {
                char buf[256];
                snprintf(buf, sizeof(buf),
                         "Cannot assign a value to loop variable '%s'", $1);
                sem_error(buf);
            }
            $$ = (int)s->type;
        }
    }
    ;

PrintStatement:
      PRINT LPAREN Expression RPAREN SEMICOLON
    | PRINT LPAREN ENDL RPAREN SEMICOLON
    ;

IfStatement:
      IF LPAREN Expression RPAREN Block
    { check_condition($3, "if"); }
    | IF LPAREN Expression RPAREN Block ELSE Block
    { check_condition($3, "if"); }
    ;

WhileStatement:
    WHILE LPAREN Expression RPAREN Block
    { check_condition($3, "while"); }
    ;

ForStatement:
    FOR LPAREN ID IN RANGE LPAREN Expression COMMA Expression RPAREN RPAREN Block
    {
        if (is_known($7) && $7 != TYPE_INT)
            sem_error("Range start bound must be int");
        if (is_known($9) && $9 != TYPE_INT)
            sem_error("Range end bound must be int");
    }
    ;

Block:
    LBRACE StatementList RBRACE   /* scanner manages enterScope/exitScope */
    ;

/* ---------------- Expressions (lowest precedence first) ---------------- */

Expression: LogicalOr { $$ = $1; } ;

LogicalOr:
      LogicalOr OR LogicalAnd
    {
        require_bool_operands($1, $3, "||");
        $$ = is_known($1) && is_known($3) && $1 == TYPE_BOOL && $3 == TYPE_BOOL
             ? TYPE_BOOL : T_UNKNOWN;
    }
    | LogicalAnd { $$ = $1; }
    ;

LogicalAnd:
      LogicalAnd AND Equality
    {
        require_bool_operands($1, $3, "&&");
        $$ = is_known($1) && is_known($3) && $1 == TYPE_BOOL && $3 == TYPE_BOOL
             ? TYPE_BOOL : T_UNKNOWN;
    }
    | Equality { $$ = $1; }
    ;

Equality:
      Equality EQ Relational
    {
        if (is_known($1) && is_known($3) &&
            !($1 == $3 || (is_numeric($1) && is_numeric($3))))
            sem_error("Equality operands must have the same type");
        $$ = is_known($1) && is_known($3) ? TYPE_BOOL : T_UNKNOWN;
    }
    | Equality NE Relational
    {
        if (is_known($1) && is_known($3) &&
            !($1 == $3 || (is_numeric($1) && is_numeric($3))))
            sem_error("Equality operands must have the same type");
        $$ = is_known($1) && is_known($3) ? TYPE_BOOL : T_UNKNOWN;
    }
    | Relational { $$ = $1; }
    ;

Relational:
      Relational LT Additive
    {
        if (is_known($1) && is_known($3) &&
            !(is_numeric($1) && is_numeric($3)))
            sem_error("Relational operands must be numeric");
        $$ = is_known($1) && is_known($3) &&
             is_numeric($1) && is_numeric($3) ? TYPE_BOOL : T_UNKNOWN;
    }
    | Relational LE Additive
    {
        if (is_known($1) && is_known($3) &&
            !(is_numeric($1) && is_numeric($3)))
            sem_error("Relational operands must be numeric");
        $$ = is_known($1) && is_known($3) &&
             is_numeric($1) && is_numeric($3) ? TYPE_BOOL : T_UNKNOWN;
    }
    | Relational GT Additive
    {
        if (is_known($1) && is_known($3) &&
            !(is_numeric($1) && is_numeric($3)))
            sem_error("Relational operands must be numeric");
        $$ = is_known($1) && is_known($3) &&
             is_numeric($1) && is_numeric($3) ? TYPE_BOOL : T_UNKNOWN;
    }
    | Relational GE Additive
    {
        if (is_known($1) && is_known($3) &&
            !(is_numeric($1) && is_numeric($3)))
            sem_error("Relational operands must be numeric");
        $$ = is_known($1) && is_known($3) &&
             is_numeric($1) && is_numeric($3) ? TYPE_BOOL : T_UNKNOWN;
    }
    | Additive { $$ = $1; }
    ;

Additive:
      Additive PLUS Multiplicative
    {
        if (is_known($1) && is_known($3) &&
            !(is_numeric($1) && is_numeric($3)))
            sem_error("Operator '+' requires numeric operands");
        $$ = is_known($1) && is_known($3) &&
             is_numeric($1) && is_numeric($3) ? numeric_result($1, $3)
                                              : T_UNKNOWN;
    }
    | Additive MINUS Multiplicative
    {
        if (is_known($1) && is_known($3) &&
            !(is_numeric($1) && is_numeric($3)))
            sem_error("Operator '-' requires numeric operands");
        $$ = is_known($1) && is_known($3) &&
             is_numeric($1) && is_numeric($3) ? numeric_result($1, $3)
                                              : T_UNKNOWN;
    }
    | Multiplicative { $$ = $1; }
    ;

Multiplicative:
      Multiplicative MULT Unary
    {
        if (is_known($1) && is_known($3) &&
            !(is_numeric($1) && is_numeric($3)))
            sem_error("Operator '*' requires numeric operands");
        $$ = is_known($1) && is_known($3) &&
             is_numeric($1) && is_numeric($3) ? numeric_result($1, $3)
                                              : T_UNKNOWN;
    }
    | Multiplicative DIV Unary
    {
        if (is_known($1) && is_known($3) &&
            !(is_numeric($1) && is_numeric($3)))
            sem_error("Operator '/' requires numeric operands");
        $$ = is_known($1) && is_known($3) &&
             is_numeric($1) && is_numeric($3) ? numeric_result($1, $3)
                                              : T_UNKNOWN;
    }
    | Multiplicative MOD Unary
    {
        if (is_known($1) && is_known($3) && !($1 == TYPE_INT && $3 == TYPE_INT))
            sem_error("Operator '%' requires int operands");
        $$ = is_known($1) && is_known($3) &&
             $1 == TYPE_INT && $3 == TYPE_INT ? TYPE_INT : T_UNKNOWN;
    }
    | Unary { $$ = $1; }
    ;

Unary:
      MINUS Unary
    {
        if (is_known($2) && !is_numeric($2))
            sem_error("Unary '-' requires a numeric operand");
        $$ = is_known($2) && is_numeric($2) ? $2 : T_UNKNOWN;
    }
    | NOT Unary
    {
        if (is_known($2) && $2 != TYPE_BOOL)
            sem_error("Operator '!' requires a bool operand");
        $$ = is_known($2) && $2 == TYPE_BOOL ? TYPE_BOOL : T_UNKNOWN;
    }
    | Primary { $$ = $1; }
    ;

Primary:
      ID
    {
        Symbol *s = lookupSymbol($1);
        if (s == NULL) { error_undeclared($1); $$ = T_UNKNOWN; }
        else $$ = (int)s->type;
    }
    | INT_LITERAL   { $$ = TYPE_INT; }
    | FLOAT_LITERAL { $$ = TYPE_FLOAT; }
    | STRING_LITERAL { $$ = TYPE_STRING; }
    | TRUE          { $$ = TYPE_BOOL; }
    | FALSE         { $$ = TYPE_BOOL; }
    | LPAREN Expression RPAREN { $$ = $2; }
    ;

%%

void yyerror(const char *s)
{
    fprintf(stderr, "Syntax error at line %d: %s\n", yylineno, s);
}

/* Exit codes: 0 accepted, 1 syntax error, 2 lexical error,
   3 semantic error, 64 usage/IO.  Stage priority: lexical, then
   syntax, then semantic. */
int main(int argc, char **argv)
{
    int rc;
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <source-file>\n", argv[0]);
        return 64;
    }
    yyin = fopen(argv[1], "r");
    if (yyin == NULL) {
        perror(argv[1]);
        return 64;
    }
    initSymbolTable();
    rc = yyparse();
    closeSymbolTable();
    if (had_error) {
        fprintf(stderr, "Compilation failed: lexical error(s)\n");
        return 2;
    }
    if (rc != 0) {
        fprintf(stderr, "Compilation failed: syntax error(s)\n");
        return 1;
    }
    if (semantic_error) {
        fprintf(stderr, "Compilation failed: semantic error(s)\n");
        return 3;
    }
    return 0;
}
