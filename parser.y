%{

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include "symbol_table.h"
#include "ast.h"

extern int yylex(void);
extern FILE *yyin;
extern int yylineno;
extern int had_error;

void yyerror(const char *s);

#define T_UNKNOWN (-1)

static Expr *new_expr(ExprKind kind, int line)
{
    Expr *e = (Expr *)calloc(1, sizeof(Expr));
    e->kind = kind; e->line = line;
    return e;
}

static Expr *new_binary(int op, Expr *l, Expr *r)
{
    Expr *e = new_expr(EX_BINARY, yylineno);
    e->op = op; e->l = l; e->r = r;
    return e;
}

static Expr *new_unary(int op, Expr *x)
{
    Expr *e = new_expr(EX_UNARY, yylineno);
    e->op = op; e->l = x;
    return e;
}

static Stmt *new_stmt(StmtKind kind)
{
    Stmt *s = (Stmt *)calloc(1, sizeof(Stmt));
    s->kind = kind; s->line = yylineno;
    return s;
}

static Stmt *append_stmt(Stmt *list, Stmt *s)
{
    Stmt *t;
    if (list == NULL) { s->next = NULL; return s; }
    for (t = list; t->next != NULL; t = t->next) { }
    t->next = s; s->next = NULL;
    return list;
}

static char *strip_quotes(const char *s)
{
    size_t n = strlen(s);
    char *r = (char *)malloc(n - 1);
    if (n >= 2) memcpy(r, s + 1, n - 2);
    r[(n >= 2) ? n - 2 : 0] = '\0';
    return r;
}

static Stmt *program_root = NULL;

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

%code requires {
#include "ast.h"

}

%union {
    int   int_value;
    float float_value;
    char *string_value;
    int   typ;
    ExprInfo einfo;
    SymInfo  sym;
    Stmt *stmtv;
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

%type <einfo> Expression LogicalOr LogicalAnd Equality Relational
%type <einfo> Additive Multiplicative Unary Primary
%type <sym> dec_id assign_target
%type <typ> Type
%type <stmtv> StatementList Statement Declaration Assignment
%type <stmtv> PrintStatement IfStatement WhileStatement ForStatement Block

%%

Program:
    StatementList
    { program_root = $1; }
    ;

StatementList:
                       { $$ = NULL; }
    | StatementList Statement       { $$ = append_stmt($1, $2); }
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
    {
        Stmt *s;
        check_compat($2.typ, $4.typ);
        s = new_stmt(ST_DECL);
        s->name = $2.name;
        s->decl_type = $1;
        s->expr = $4.node;
        $$ = s;
    }
    ;

dec_id:
    ID
    {
        Symbol *s = lookupSymbol($1);
        $$.name = $1;
        if (s == NULL) { error_undeclared($1); $$.typ = T_UNKNOWN; }
        else $$.typ = (int)s->type;
    }
    ;

Type:
      INT    { $$ = TYPE_INT; }
    | FLOAT  { $$ = TYPE_FLOAT; }
    | BOOL   { $$ = TYPE_BOOL; }
    | STRING { $$ = TYPE_STRING; }
    ;

Assignment:
    assign_target ASSIGN Expression SEMICOLON
    {
        Stmt *s;
        check_compat($1.typ, $3.typ);
        s = new_stmt(ST_ASSIGN);
        s->name = $1.name;
        s->expr = $3.node;
        $$ = s;
    }
    ;

assign_target:
    ID
    {
        Symbol *s = lookupSymbol($1);
        $$.name = $1;
        if (s == NULL) { error_undeclared($1); $$.typ = T_UNKNOWN; }
        else {
            if (s->is_for_variable) {
                char buf[256];
                snprintf(buf, sizeof(buf),
                         "Cannot assign a value to loop variable '%s'", $1);
                sem_error(buf);
            }
            $$.typ = (int)s->type;
        }
    }
    ;

PrintStatement:
      PRINT LPAREN Expression RPAREN SEMICOLON
    {
        Stmt *s = new_stmt(ST_PRINT);
        s->expr = $3.node;
        $$ = s;
    }
    | PRINT LPAREN ENDL RPAREN SEMICOLON
    {
        Stmt *s = new_stmt(ST_PRINT);
        s->is_endl = 1;
        $$ = s;
    }
    ;

IfStatement:
      IF LPAREN Expression RPAREN Block
    {
        Stmt *s;
        check_condition($3.typ, "if");
        s = new_stmt(ST_IF);
        s->expr = $3.node;
        s->body = $5;
        $$ = s;
    }
    | IF LPAREN Expression RPAREN Block ELSE Block
    {
        Stmt *s;
        check_condition($3.typ, "if");
        s = new_stmt(ST_IF);
        s->expr = $3.node;
        s->body = $5;
        s->else_body = $7;
        $$ = s;
    }
    ;

WhileStatement:
    WHILE LPAREN Expression RPAREN Block
    {
        Stmt *s;
        check_condition($3.typ, "while");
        s = new_stmt(ST_WHILE);
        s->expr = $3.node;
        s->body = $5;
        $$ = s;
    }
    ;

ForStatement:
    FOR LPAREN ID IN RANGE LPAREN Expression COMMA Expression RPAREN RPAREN Block
    {
        Stmt *s;
        if (is_known($7.typ) && $7.typ != TYPE_INT)
            sem_error("Range start bound must be int");
        if (is_known($9.typ) && $9.typ != TYPE_INT)
            sem_error("Range end bound must be int");
        s = new_stmt(ST_FOR);
        s->name = $3;
        s->expr = $7.node;
        s->expr2 = $9.node;
        s->body = $12;
        $$ = s;
    }
    ;

Block:
    LBRACE StatementList RBRACE
    {
        Stmt *s = new_stmt(ST_BLOCK);
        s->body = $2;
        $$ = s;
    }
    ;

Expression: LogicalOr { $$ = $1; } ;

LogicalOr:
      LogicalOr OR LogicalAnd
    {
        require_bool_operands($1.typ, $3.typ, "||");
        $$.typ = is_known($1.typ) && is_known($3.typ) &&
                 $1.typ == TYPE_BOOL && $3.typ == TYPE_BOOL
                 ? TYPE_BOOL : T_UNKNOWN;
        $$.node = new_binary(OR, $1.node, $3.node);
    }
    | LogicalAnd { $$ = $1; }
    ;

LogicalAnd:
      LogicalAnd AND Equality
    {
        require_bool_operands($1.typ, $3.typ, "&&");
        $$.typ = is_known($1.typ) && is_known($3.typ) &&
                 $1.typ == TYPE_BOOL && $3.typ == TYPE_BOOL
                 ? TYPE_BOOL : T_UNKNOWN;
        $$.node = new_binary(AND, $1.node, $3.node);
    }
    | Equality { $$ = $1; }
    ;

Equality:
      Equality EQ Relational
    {
        if (is_known($1.typ) && is_known($3.typ) &&
            !($1.typ == $3.typ || (is_numeric($1.typ) && is_numeric($3.typ))))
            sem_error("Equality operands must have the same type");
        $$.typ = is_known($1.typ) && is_known($3.typ) ? TYPE_BOOL : T_UNKNOWN;
        $$.node = new_binary(EQ, $1.node, $3.node);
    }
    | Equality NE Relational
    {
        if (is_known($1.typ) && is_known($3.typ) &&
            !($1.typ == $3.typ || (is_numeric($1.typ) && is_numeric($3.typ))))
            sem_error("Equality operands must have the same type");
        $$.typ = is_known($1.typ) && is_known($3.typ) ? TYPE_BOOL : T_UNKNOWN;
        $$.node = new_binary(NE, $1.node, $3.node);
    }
    | Relational { $$ = $1; }
    ;

Relational:
      Relational LT Additive
    {
        if (is_known($1.typ) && is_known($3.typ) &&
            !(is_numeric($1.typ) && is_numeric($3.typ)))
            sem_error("Relational operands must be numeric");
        $$.typ = is_known($1.typ) && is_known($3.typ) &&
                 is_numeric($1.typ) && is_numeric($3.typ) ? TYPE_BOOL : T_UNKNOWN;
        $$.node = new_binary(LT, $1.node, $3.node);
    }
    | Relational LE Additive
    {
        if (is_known($1.typ) && is_known($3.typ) &&
            !(is_numeric($1.typ) && is_numeric($3.typ)))
            sem_error("Relational operands must be numeric");
        $$.typ = is_known($1.typ) && is_known($3.typ) &&
                 is_numeric($1.typ) && is_numeric($3.typ) ? TYPE_BOOL : T_UNKNOWN;
        $$.node = new_binary(LE, $1.node, $3.node);
    }
    | Relational GT Additive
    {
        if (is_known($1.typ) && is_known($3.typ) &&
            !(is_numeric($1.typ) && is_numeric($3.typ)))
            sem_error("Relational operands must be numeric");
        $$.typ = is_known($1.typ) && is_known($3.typ) &&
                 is_numeric($1.typ) && is_numeric($3.typ) ? TYPE_BOOL : T_UNKNOWN;
        $$.node = new_binary(GT, $1.node, $3.node);
    }
    | Relational GE Additive
    {
        if (is_known($1.typ) && is_known($3.typ) &&
            !(is_numeric($1.typ) && is_numeric($3.typ)))
            sem_error("Relational operands must be numeric");
        $$.typ = is_known($1.typ) && is_known($3.typ) &&
                 is_numeric($1.typ) && is_numeric($3.typ) ? TYPE_BOOL : T_UNKNOWN;
        $$.node = new_binary(GE, $1.node, $3.node);
    }
    | Additive { $$ = $1; }
    ;

Additive:
      Additive PLUS Multiplicative
    {
        if (is_known($1.typ) && is_known($3.typ) &&
            !(is_numeric($1.typ) && is_numeric($3.typ)))
            sem_error("Operator '+' requires numeric operands");
        $$.typ = is_known($1.typ) && is_known($3.typ) &&
                 is_numeric($1.typ) && is_numeric($3.typ)
                 ? numeric_result($1.typ, $3.typ) : T_UNKNOWN;
        $$.node = new_binary(PLUS, $1.node, $3.node);
    }
    | Additive MINUS Multiplicative
    {
        if (is_known($1.typ) && is_known($3.typ) &&
            !(is_numeric($1.typ) && is_numeric($3.typ)))
            sem_error("Operator '-' requires numeric operands");
        $$.typ = is_known($1.typ) && is_known($3.typ) &&
                 is_numeric($1.typ) && is_numeric($3.typ)
                 ? numeric_result($1.typ, $3.typ) : T_UNKNOWN;
        $$.node = new_binary(MINUS, $1.node, $3.node);
    }
    | Multiplicative { $$ = $1; }
    ;

Multiplicative:
      Multiplicative MULT Unary
    {
        if (is_known($1.typ) && is_known($3.typ) &&
            !(is_numeric($1.typ) && is_numeric($3.typ)))
            sem_error("Operator '*' requires numeric operands");
        $$.typ = is_known($1.typ) && is_known($3.typ) &&
                 is_numeric($1.typ) && is_numeric($3.typ)
                 ? numeric_result($1.typ, $3.typ) : T_UNKNOWN;
        $$.node = new_binary(MULT, $1.node, $3.node);
    }
    | Multiplicative DIV Unary
    {
        if (is_known($1.typ) && is_known($3.typ) &&
            !(is_numeric($1.typ) && is_numeric($3.typ)))
            sem_error("Operator '/' requires numeric operands");
        $$.typ = is_known($1.typ) && is_known($3.typ) &&
                 is_numeric($1.typ) && is_numeric($3.typ)
                 ? numeric_result($1.typ, $3.typ) : T_UNKNOWN;
        $$.node = new_binary(DIV, $1.node, $3.node);
    }
    | Multiplicative MOD Unary
    {
        if (is_known($1.typ) && is_known($3.typ) &&
            !($1.typ == TYPE_INT && $3.typ == TYPE_INT))
            sem_error("Operator '%' requires int operands");
        $$.typ = is_known($1.typ) && is_known($3.typ) &&
                 $1.typ == TYPE_INT && $3.typ == TYPE_INT
                 ? TYPE_INT : T_UNKNOWN;
        $$.node = new_binary(MOD, $1.node, $3.node);
    }
    | Unary { $$ = $1; }
    ;

Unary:
      MINUS Unary
    {
        if (is_known($2.typ) && !is_numeric($2.typ))
            sem_error("Unary '-' requires a numeric operand");
        $$.typ = is_known($2.typ) && is_numeric($2.typ) ? $2.typ : T_UNKNOWN;
        $$.node = new_unary(MINUS, $2.node);
    }
    | NOT Unary
    {
        if (is_known($2.typ) && $2.typ != TYPE_BOOL)
            sem_error("Operator '!' requires a bool operand");
        $$.typ = is_known($2.typ) && $2.typ == TYPE_BOOL ? TYPE_BOOL : T_UNKNOWN;
        $$.node = new_unary(NOT, $2.node);
    }
    | Primary { $$ = $1; }
    ;

Primary:
      ID
    {
        Symbol *s = lookupSymbol($1);
        Expr *e = new_expr(EX_VAR, yylineno);
        if (s == NULL) { error_undeclared($1); $$.typ = T_UNKNOWN; }
        else $$.typ = (int)s->type;
        e->name = $1;
        $$.node = e;
    }
    | INT_LITERAL
    {
        Expr *e = new_expr(EX_INT, yylineno);
        e->ival = $1;
        $$.typ = TYPE_INT; $$.node = e;
    }
    | FLOAT_LITERAL
    {
        Expr *e = new_expr(EX_FLOAT, yylineno);
        e->fval = $1;
        $$.typ = TYPE_FLOAT; $$.node = e;
    }
    | STRING_LITERAL
    {
        Expr *e = new_expr(EX_STRING, yylineno);
        e->sval = strip_quotes($1);
        $$.typ = TYPE_STRING; $$.node = e;
    }
    | TRUE
    {
        Expr *e = new_expr(EX_BOOL, yylineno);
        e->bval = 1;
        $$.typ = TYPE_BOOL; $$.node = e;
    }
    | FALSE
    {
        Expr *e = new_expr(EX_BOOL, yylineno);
        e->bval = 0;
        $$.typ = TYPE_BOOL; $$.node = e;
    }
    | LPAREN Expression RPAREN { $$ = $2; }
    ;

%%

void yyerror(const char *s)
{
    if (had_error) return;
    fprintf(stderr, "Syntax error at line %d: %s\n", yylineno, s);
}

typedef struct {
    int type;
    long long i;
    double f;
    int b;
    const char *s;
} Value;

static Value make_int(long long x)  { Value v; v.type = TYPE_INT;    v.i = x; v.f = 0; v.b = 0; v.s = NULL; return v; }
static Value make_float(double x)   { Value v; v.type = TYPE_FLOAT;  v.i = 0; v.f = x; v.b = 0; v.s = NULL; return v; }
static Value make_bool(int x)       { Value v; v.type = TYPE_BOOL;   v.i = 0; v.f = 0; v.b = x; v.s = NULL; return v; }
static Value make_string(const char *x) { Value v; v.type = TYPE_STRING; v.i = 0; v.f = 0; v.b = 0; v.s = x; return v; }
static Value make_unknown(void)     { Value v; v.type = T_UNKNOWN;   v.i = 0; v.f = 0; v.b = 0; v.s = NULL; return v; }

static double value_as_double(Value v)
{
    return v.type == TYPE_FLOAT ? v.f : (double)v.i;
}

#define MAX_SCOPES 512
#define MAX_VARS   256
typedef struct { const char *name; int decl_type; Value v; } RuntimeVar;
typedef struct { RuntimeVar vars[MAX_VARS]; int count; } RuntimeScope;
static RuntimeScope runtime_scopes[MAX_SCOPES];
static int runtime_top = -1;

static void rt_push_scope(void)
{
    if (runtime_top + 1 < MAX_SCOPES) {
        runtime_top++;
        runtime_scopes[runtime_top].count = 0;
    }
}

static void rt_pop_scope(void)
{
    if (runtime_top >= 0) runtime_top--;
}

static RuntimeVar *rt_find(const char *name)
{
    int sc, i;
    for (sc = runtime_top; sc >= 0; sc--) {
        RuntimeScope *scope = &runtime_scopes[sc];
        for (i = 0; i < scope->count; i++) {
            if (strcmp(scope->vars[i].name, name) == 0)
                return &scope->vars[i];
        }
    }
    return NULL;
}

static RuntimeVar *rt_declare(const char *name, int decl_type, Value v)
{
    RuntimeScope *scope;
    RuntimeVar *nv;
    if (runtime_top < 0) rt_push_scope();
    scope = &runtime_scopes[runtime_top];
    if (scope->count >= MAX_VARS) return NULL;
    nv = &scope->vars[scope->count++];
    nv->name = name; nv->decl_type = decl_type; nv->v = v;
    return nv;
}

static Value rt_convert(Value v, int target_type)
{
    if (target_type == TYPE_FLOAT && v.type == TYPE_INT)
        return make_float((double)v.i);
    return v;
}

static char *out_buf = NULL;
static size_t out_len = 0, out_cap = 0;

static void out_append(const char *text)
{
    size_t n = strlen(text);
    if (out_len + n + 1 > out_cap) {
        size_t nc = out_cap ? out_cap * 2 : 1024;
        while (nc < out_len + n + 1) nc *= 2;
        out_buf = (char *)realloc(out_buf, nc);
        out_cap = nc;
    }
    memcpy(out_buf + out_len, text, n);
    out_len += n;
    out_buf[out_len] = '\0';
}

static void out_append_fmt(const char *fmt, ...)
{
    char tmp[512];
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(tmp, sizeof(tmp), fmt, ap);
    va_end(ap);
    out_append(tmp);
}

static char rt_error_msg[256];
static int rt_error_line = 0;

static int rt_fail(int line, const char *msg)
{
    snprintf(rt_error_msg, sizeof(rt_error_msg), "%s", msg);
    rt_error_line = line;
    return 0;
}

#define MAX_LOOP_ITERATIONS 10000000L

static int exec_stmt(Stmt *s);
static Value eval_expr(Expr *e);

static Value eval_binary(Expr *e)
{

    if (e->op == AND) {
        Value l = eval_expr(e->l);
        if (l.type == T_UNKNOWN) return l;
        if (!l.b) return make_bool(0);
        return eval_expr(e->r);
    }
    if (e->op == OR) {
        Value l = eval_expr(e->l);
        if (l.type == T_UNKNOWN) return l;
        if (l.b) return make_bool(1);
        return eval_expr(e->r);
    }

    {
        Value l = eval_expr(e->l);
        Value r;
        if (l.type == T_UNKNOWN) return l;
        r = eval_expr(e->r);
        if (r.type == T_UNKNOWN) return r;

        switch (e->op) {
        case PLUS: case MINUS: case MULT: case DIV: case MOD: {
            if (l.type == TYPE_FLOAT || r.type == TYPE_FLOAT) {
                double a = value_as_double(l), b = value_as_double(r), res = 0;
                switch (e->op) {
                case PLUS:  res = a + b; break;
                case MINUS: res = a - b; break;
                case MULT:  res = a * b; break;
                case DIV:
                    if (b == 0.0) { rt_fail(e->line, "Division by zero"); return make_unknown(); }
                    res = a / b; break;
                default:    rt_fail(e->line, "Invalid use of '%'"); return make_unknown();
                }
                return make_float(res);
            } else {
                long long a = l.i, b = r.i, res = 0;
                switch (e->op) {
                case PLUS:  res = a + b; break;
                case MINUS: res = a - b; break;
                case MULT:  res = a * b; break;
                case DIV:
                    if (b == 0) { rt_fail(e->line, "Division by zero"); return make_unknown(); }
                    res = a / b; break;
                case MOD:
                    if (b == 0) { rt_fail(e->line, "Modulo by zero"); return make_unknown(); }
                    res = a % b; break;
                }
                return make_int(res);
            }
        }
        case LT: case LE: case GT: case GE: {
            double a = value_as_double(l), b = value_as_double(r);
            int res = 0;
            switch (e->op) {
            case LT: res = a <  b; break;
            case LE: res = a <= b; break;
            case GT: res = a >  b; break;
            case GE: res = a >= b; break;
            }
            return make_bool(res);
        }
        case EQ: case NE: {
            int eq;
            if (l.type == TYPE_STRING && r.type == TYPE_STRING)
                eq = strcmp(l.s ? l.s : "", r.s ? r.s : "") == 0;
            else if (l.type == TYPE_BOOL)
                eq = l.b == r.b;
            else
                eq = value_as_double(l) == value_as_double(r);
            return make_bool(e->op == EQ ? eq : !eq);
        }
        default:
            rt_fail(e->line, "Unknown operator at runtime");
            return make_unknown();
        }
    }
}

static Value eval_expr(Expr *e)
{
    RuntimeVar *var;
    switch (e->kind) {
    case EX_INT:    return make_int(e->ival);
    case EX_FLOAT:  return make_float(e->fval);
    case EX_STRING: return make_string(e->sval);
    case EX_BOOL:   return make_bool(e->bval);
    case EX_VAR:
        var = rt_find(e->name);
        if (var == NULL) {
            char buf[256];
            snprintf(buf, sizeof(buf), "Variable '%s' is not declared", e->name);
            rt_fail(e->line, buf);
            return make_unknown();
        }
        return var->v;
    case EX_UNARY: {
        Value x = eval_expr(e->l);
        if (x.type == T_UNKNOWN) return x;
        if (e->op == NOT) return make_bool(!x.b);
        return x.type == TYPE_FLOAT ? make_float(-x.f) : make_int(-x.i);
    }
    case EX_BINARY:
        return eval_binary(e);
    }
    return make_unknown();
}

static int exec_block_contents(Stmt *list)
{
    Stmt *s;
    for (s = list; s != NULL; s = s->next) {
        if (!exec_stmt(s)) return 0;
    }
    return 1;
}

static int exec_stmt(Stmt *s)
{
    Value v;
    RuntimeVar *var;
    long iter;

    if (s == NULL) return 1;

    switch (s->kind) {
    case ST_BLOCK:
        rt_push_scope();
        if (!exec_block_contents(s->body)) { rt_pop_scope(); return 0; }
        rt_pop_scope();
        return 1;

    case ST_DECL:
        v = eval_expr(s->expr);
        if (v.type == T_UNKNOWN) return 0;
        v = rt_convert(v, s->decl_type);
        if (rt_declare(s->name, s->decl_type, v) == NULL)
            return rt_fail(s->line, "Too many variables in scope");
        return 1;

    case ST_ASSIGN:
        v = eval_expr(s->expr);
        if (v.type == T_UNKNOWN) return 0;
        var = rt_find(s->name);
        if (var == NULL) return rt_fail(s->line, "Variable not found at runtime");
        var->v = rt_convert(v, var->decl_type);
        return 1;

    case ST_PRINT:
        if (s->is_endl) { out_append("\n"); return 1; }
        v = eval_expr(s->expr);
        if (v.type == T_UNKNOWN) return 0;
        switch (v.type) {
        case TYPE_INT:    out_append_fmt("%lld", v.i); break;
        case TYPE_FLOAT:  out_append_fmt("%g", v.f); break;
        case TYPE_BOOL:   out_append(v.b ? "true" : "false"); break;
        case TYPE_STRING: out_append(v.s ? v.s : ""); break;
        default:          out_append(""); break;
        }
        return 1;

    case ST_IF:
        v = eval_expr(s->expr);
        if (v.type == T_UNKNOWN) return 0;
        if (v.b) return exec_stmt(s->body);
        return s->else_body ? exec_stmt(s->else_body) : 1;

    case ST_WHILE:
        iter = 0;
        for (;;) {
            v = eval_expr(s->expr);
            if (v.type == T_UNKNOWN) return 0;
            if (!v.b) return 1;
            if (++iter > MAX_LOOP_ITERATIONS)
                return rt_fail(s->line, "Loop iteration limit exceeded");
            if (!exec_stmt(s->body)) return 0;
        }

    case ST_FOR: {
        Value startv = eval_expr(s->expr);
        Value endv;
        long long start, end;
        if (startv.type == T_UNKNOWN) return 0;
        endv = eval_expr(s->expr2);
        if (endv.type == T_UNKNOWN) return 0;
        start = startv.i; end = endv.i;

        rt_push_scope();
        var = rt_declare(s->name, TYPE_INT, make_int(start));
        if (var == NULL) { rt_pop_scope(); return rt_fail(s->line, "Too many variables in scope"); }
        iter = 0;
        while (var->v.i < end) {
            if (++iter > MAX_LOOP_ITERATIONS) {
                rt_pop_scope();
                return rt_fail(s->line, "Loop iteration limit exceeded");
            }
            if (!exec_stmt(s->body)) { rt_pop_scope(); return 0; }
            var->v.i++;
        }
        rt_pop_scope();
        return 1;
    }
    }
    return 1;
}

static int finish_compile(int code)
{

    fflush(stderr);
    fclose(stderr);
    return code;
}

int main(int argc, char **argv)
{
    int rc, run_mode = 0;

    if (argc < 2 || argc > 3) {
        fprintf(stderr, "Usage: %s <input-file> [output-file]\n", argv[0]);
        return 64;
    }

    if (argc == 3) {
        FILE *out = fopen(argv[2], "w");
        if (out == NULL) {
            perror(argv[2]);
            return 64;
        }

        freopen(argv[2], "w", stderr);
        fclose(out);
        run_mode = 1;
    }

    yyin = fopen(argv[1], "r");
    if (yyin == NULL) {
        fprintf(stderr, "Error: cannot open input file '%s'\n", argv[1]);
        return run_mode ? finish_compile(64) : 64;
    }

    initSymbolTable();
    rc = yyparse();
    closeSymbolTable();

    if (had_error) {
        fprintf(stderr, "Compilation failed: lexical error(s)\n");
        return run_mode ? finish_compile(2) : 2;
    }
    if (rc != 0) {
        fprintf(stderr, "Compilation failed: syntax error(s)\n");
        return run_mode ? finish_compile(1) : 1;
    }
    if (semantic_error) {
        fprintf(stderr, "Compilation failed: semantic error(s)\n");
        return run_mode ? finish_compile(3) : 3;
    }

    if (!run_mode) return 0;

    rt_push_scope();
    if (!exec_block_contents(program_root)) {
        fprintf(stderr, "Runtime error at line %d: %s\n",
                rt_error_line, rt_error_msg);
        return finish_compile(4);
    }
    if (out_buf != NULL) fprintf(stderr, "%s", out_buf);
    return finish_compile(0);
}
