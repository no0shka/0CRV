%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "symbol_table.h"

extern int yylex(void);
extern FILE *yyin;
extern void yyrestart(FILE *input_file);
extern int yylineno;
extern int had_error;       /* defined in the scanner */
void yyerror(const char *s);

extern FILE *yyout;
int syntax_error_flag = 0;
#define T_UNKNOWN (-1)

typedef enum {
    K_INT, K_FLOAT, K_STRING, K_BOOL, K_VAR, K_UNARY, K_BINARY,
    K_DECL, K_ASSIGN, K_PRINT, K_IF, K_WHILE, K_BLOCK
} NodeKind;

typedef struct Node {
    NodeKind kind;
    int type;
    int line;
    int op;
    long long ival;
    double fval;
    int bval;
    char *sval;
    struct Node *a, *b, *c, *next;
} Node;

static Node *new_node(NodeKind kind)
{
    Node *n = calloc(1, sizeof(Node));
    n->kind = kind;
    n->line = yylineno;
    n->type = T_UNKNOWN;
    return n;
}

static int type_of(void *p)
{
    Node *n = (Node *)p;
    return n ? n->type : T_UNKNOWN;
}

static Node *append_node(Node *list, Node *item)
{
    Node *t;
    if (item == NULL) return list;
    if (list == NULL) { item->next = NULL; return item; }
    for (t = list; t->next != NULL; t = t->next) { }
    t->next = item;
    item->next = NULL;
    return list;
}

static char *strip_quotes(const char *s)
{
    size_t n = strlen(s);
    char *r = malloc(n - 1);
    memcpy(r, s + 1, n - 2);
    r[n - 2] = '\0';
    return r;
}

Node *all_roots[64];
int roots_count = 0;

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

static void check_compat(int target, int expr)
{
    char buf[256];
    if (!is_known(target) || !is_known(expr)) return;
    if (target == expr) return;
    if (target == TYPE_FLOAT && expr == TYPE_INT) return;
    snprintf(buf, sizeof(buf), "Type mismatch: cannot assign %s value to %s variable",
             type_name(expr), type_name(target));
    sem_error(buf);
}

static void check_condition(int expr_type, const char *keyword)
{
    char buf[256];
    if (!is_known(expr_type) || expr_type == TYPE_BOOL) return;
    snprintf(buf, sizeof(buf), "'%s' condition must be bool, got %s",
             keyword, type_name(expr_type));
    sem_error(buf);
}

static int bool_binary_type(int a, int b, const char *op)
{
    char buf[256];
    if (!is_known(a) || !is_known(b)) return T_UNKNOWN;
    if (a != TYPE_BOOL || b != TYPE_BOOL) {
        snprintf(buf, sizeof(buf), "Operator '%s' requires bool operands", op);
        sem_error(buf);
        return T_UNKNOWN;
    }
    return TYPE_BOOL;
}

static int equality_type(int a, int b)
{
    if (!is_known(a) || !is_known(b)) return T_UNKNOWN;
    if (a != b && !(is_numeric(a) && is_numeric(b))) {
        sem_error("Equality operands must have the same type");
        return T_UNKNOWN;
    }
    return TYPE_BOOL;
}

static int relational_type(int a, int b)
{
    if (!is_known(a) || !is_known(b)) return T_UNKNOWN;
    if (!is_numeric(a) || !is_numeric(b)) {
        sem_error("Relational operands must be numeric");
        return T_UNKNOWN;
    }
    return TYPE_BOOL;
}

static int numeric_binary_type(int a, int b, const char *op)
{
    char buf[256];
    if (!is_known(a) || !is_known(b)) return T_UNKNOWN;
    if (!is_numeric(a) || !is_numeric(b)) {
        snprintf(buf, sizeof(buf), "Operator '%s' requires numeric operands", op);
        sem_error(buf);
        return T_UNKNOWN;
    }
    return (a == TYPE_FLOAT || b == TYPE_FLOAT) ? TYPE_FLOAT : TYPE_INT;
}

%}

%define parse.error verbose

%union {
    int int_value;
    float float_value;
    char *string_value;
    void *ptr;
    int typ;
}

%token INT FLOAT BOOL STRING
%token IF ELSE WHILE PRINT ENDL TRUE FALSE
%token EQ NE GT LT GE LE AND OR
%token PLUS MINUS MULT DIV NOT ASSIGN
%token SEMICOLON COMMA LPAREN RPAREN LBRACE RBRACE
%token <string_value> ID STRING_LITERAL
%token <int_value>    INT_LITERAL
%token <float_value>  FLOAT_LITERAL
%token INVALID_TOKEN

%type <ptr> Expression LogicalOr LogicalAnd Equality Relational
%type <ptr> Additive Multiplicative Unary Primary
%type <ptr> StatementList Statement Declaration Assignment
%type <ptr> PrintStatement IfStatement WhileStatement Block
%type <typ> Type

%%

Program:
    StatementList
    {
        if (roots_count < 64) all_roots[roots_count++] = $1;
    }
    ;

StatementList:
                    { $$ = NULL; }
    | StatementList Statement       { $$ = append_node($1, $2); }
    ;

Statement:
      Declaration
    | Assignment
    | PrintStatement
    | IfStatement
    | WhileStatement
    | Block
    ;

Declaration:
    Type ID
    {
        if (!addSymbol($2, (DataType)$1)) semantic_error = 1;
    }
    ASSIGN Expression SEMICOLON
    {
        Node *n;
        check_compat($1, type_of($5));
        n = new_node(K_DECL);
        n->type = $1;
        n->sval = $2;
        n->a = $5;
        $$ = n;
    }
    ;

Type:
      INT    { $$ = TYPE_INT; }
    | FLOAT  { $$ = TYPE_FLOAT; }
    | BOOL   { $$ = TYPE_BOOL; }
    | STRING { $$ = TYPE_STRING; }
    ;

Assignment:
    ID ASSIGN Expression SEMICOLON
    {
        Symbol *s = lookupSymbol($1);
        Node *n;
        if (s == NULL) {
            error_undeclared($1);
        } else {
            check_compat((int)s->type, type_of($3));
        }
        n = new_node(K_ASSIGN);
        n->sval = $1;
        n->a = $3;
        $$ = n;
    }
    ;

PrintStatement:
      PRINT LPAREN Expression RPAREN SEMICOLON
    {
        Node *n = new_node(K_PRINT);
        n->a = $3;
        $$ = n;
    }
    | PRINT LPAREN ENDL RPAREN SEMICOLON
    { $$ = new_node(K_PRINT); }
    ;

IfStatement:
      IF LPAREN Expression RPAREN Block
    {
        Node *n;
        check_condition(type_of($3), "if");
        n = new_node(K_IF);
        n->a = $3; n->b = $5;
        $$ = n;
    }
    | IF LPAREN Expression RPAREN Block ELSE Block
    {
        Node *n;
        check_condition(type_of($3), "if");
        n = new_node(K_IF);
        n->a = $3; n->b = $5; n->c = $7;
        $$ = n;
    }
    ;

WhileStatement:
    WHILE LPAREN Expression RPAREN Block
    {
        Node *n;
        check_condition(type_of($3), "while");
        n = new_node(K_WHILE);
        n->a = $3; n->b = $5;
        $$ = n;
    }
    ;

Block:
    LBRACE
    {
        enterScope();
    }
    StatementList RBRACE
    {
        Node *n;
        exitScope();
        n = new_node(K_BLOCK);
        n->a = $3;
        $$ = n;
    }
    ;

Expression: LogicalOr { $$ = $1; } ;

LogicalOr:
      LogicalOr OR LogicalAnd
    {
        Node *n = new_node(K_BINARY);
        n->op = OR; n->a = $1; n->b = $3;
        n->type = bool_binary_type(type_of($1), type_of($3), "||");
        $$ = n;
    }
    | LogicalAnd { $$ = $1; }
    ;

LogicalAnd:
      LogicalAnd AND Equality
    {
        Node *n = new_node(K_BINARY);
        n->op = AND; n->a = $1; n->b = $3;
        n->type = bool_binary_type(type_of($1), type_of($3), "&&");
        $$ = n;
    }
    | Equality { $$ = $1; }
    ;

Equality:
      Equality EQ Relational
    {
        Node *n = new_node(K_BINARY);
        n->op = EQ; n->a = $1; n->b = $3;
        n->type = equality_type(type_of($1), type_of($3));
        $$ = n;
    }
    | Equality NE Relational
    {
        Node *n = new_node(K_BINARY);
        n->op = NE; n->a = $1; n->b = $3;
        n->type = equality_type(type_of($1), type_of($3));
        $$ = n;
    }
    | Relational { $$ = $1; }
    ;

Relational:
      Relational LT Additive
    {
        Node *n = new_node(K_BINARY);
        n->op = LT; n->a = $1; n->b = $3;
        n->type = relational_type(type_of($1), type_of($3));
        $$ = n;
    }
    | Relational LE Additive
    {
        Node *n = new_node(K_BINARY);
        n->op = LE; n->a = $1; n->b = $3;
        n->type = relational_type(type_of($1), type_of($3));
        $$ = n;
    }
    | Relational GT Additive
    {
        Node *n = new_node(K_BINARY);
        n->op = GT; n->a = $1; n->b = $3;
        n->type = relational_type(type_of($1), type_of($3));
        $$ = n;
    }
    | Relational GE Additive
    {
        Node *n = new_node(K_BINARY);
        n->op = GE; n->a = $1; n->b = $3;
        n->type = relational_type(type_of($1), type_of($3));
        $$ = n;
    }
    | Additive { $$ = $1; }
    ;

Additive:
      Additive PLUS Multiplicative
    {
        Node *n = new_node(K_BINARY);
        n->op = PLUS; n->a = $1; n->b = $3;
        n->type = numeric_binary_type(type_of($1), type_of($3), "+");
        $$ = n;
    }
    | Additive MINUS Multiplicative
    {
        Node *n = new_node(K_BINARY);
        n->op = MINUS; n->a = $1; n->b = $3;
        n->type = numeric_binary_type(type_of($1), type_of($3), "-");
        $$ = n;
    }
    | Multiplicative { $$ = $1; }
    ;

Multiplicative:
      Multiplicative MULT Unary
    {
        Node *n = new_node(K_BINARY);
        n->op = MULT; n->a = $1; n->b = $3;
        n->type = numeric_binary_type(type_of($1), type_of($3), "*");
        $$ = n;
    }
    | Multiplicative DIV Unary
    {
        Node *n = new_node(K_BINARY);
        n->op = DIV; n->a = $1; n->b = $3;
        n->type = numeric_binary_type(type_of($1), type_of($3), "/");
        $$ = n;
    }
    | Unary { $$ = $1; }
    ;

Unary:
      MINUS Unary
    {
        Node *n = new_node(K_UNARY);
        n->op = MINUS; n->a = $2;
        if (is_known(type_of($2)) && !is_numeric(type_of($2))) {
            sem_error("Unary '-' requires a numeric operand");
            n->type = T_UNKNOWN;
        } else {
            n->type = type_of($2);
        }
        $$ = n;
    }
    | NOT Unary
    {
        Node *n = new_node(K_UNARY);
        n->op = NOT; n->a = $2;
        if (is_known(type_of($2)) && type_of($2) != TYPE_BOOL) {
            sem_error("Operator '!' requires a bool operand");
            n->type = T_UNKNOWN;
        } else {
            n->type = type_of($2);
        }
        $$ = n;
    }
    | Primary { $$ = $1; }
    ;

Primary:
      ID
    {
        Symbol *s = lookupSymbol($1);
        Node *n = new_node(K_VAR);
        n->sval = $1;
        if (s == NULL) { error_undeclared($1); n->type = T_UNKNOWN; }
        else n->type = (int)s->type;
        $$ = n;
    }
    | INT_LITERAL
    {
        Node *n = new_node(K_INT);
        n->ival = $1;
        n->type = TYPE_INT;
        $$ = n;
    }
    | FLOAT_LITERAL
    {
        Node *n = new_node(K_FLOAT);
        n->fval = $1;
        n->type = TYPE_FLOAT;
        $$ = n;
    }
    | STRING_LITERAL
    {
        Node *n = new_node(K_STRING);
        n->sval = strip_quotes($1);
        n->type = TYPE_STRING;
        $$ = n;
    }
    | TRUE
    {
        Node *n = new_node(K_BOOL);
        n->bval = 1;
        n->type = TYPE_BOOL;
        $$ = n;
    }
    | FALSE
    {
        Node *n = new_node(K_BOOL);
        n->bval = 0;
        n->type = TYPE_BOOL;
        $$ = n;
    }
    | LPAREN Expression RPAREN { $$ = $2; }
    ;

%%

void yyerror(const char *s)
{
    if (had_error) return;
    syntax_error_flag = 1;
    fprintf(stderr, "Syntax error at line %d: %s\n", yylineno, s);
}

typedef struct {
    int type;
    long long i;
    double f;
    int b;
    const char *s;
} Value;

static Value make_int(long long x)      { Value v; v.type = TYPE_INT;    v.i = x; v.f = 0;   v.b = 0; v.s = NULL; return v; }
static Value make_float(double x)       { Value v; v.type = TYPE_FLOAT;  v.i = 0; v.f = x;   v.b = 0; v.s = NULL; return v; }
static Value make_bool(int x)           { Value v; v.type = TYPE_BOOL;   v.i = 0; v.f = 0;   v.b = x; v.s = NULL; return v; }
static Value make_string(const char *x) { Value v; v.type = TYPE_STRING; v.i = 0; v.f = 0;   v.b = 0; v.s = x;    return v; }
static Value make_unknown(void)         { Value v; v.type = T_UNKNOWN;   v.i = 0; v.f = 0;   v.b = 0; v.s = NULL; return v; }

static double as_double(Value v)
{
    return v.type == TYPE_FLOAT ? v.f : (double)v.i;
}

#define MAX_VARS 1024

typedef struct { const char *name; int decl_type; Value v; } RuntimeVar;

static RuntimeVar vars[MAX_VARS];
static int var_count = 0;

static int push_scope(void) { return var_count; }
static void pop_scope(int mark) { var_count = mark; }

static RuntimeVar *find_var(const char *name)
{
    int i;
    for (i = var_count - 1; i >= 0; i--) {
        if (strcmp(vars[i].name, name) == 0) return &vars[i];
    }
    return NULL;
}

static RuntimeVar *declare_var(const char *name, int decl_type, Value v)
{
    RuntimeVar *nv;
    if (var_count >= MAX_VARS) return NULL;
    nv = &vars[var_count++];
    nv->name = name;
    nv->decl_type = decl_type;
    nv->v = v;
    return nv;
}

static Value convert(Value v, int target_type)
{
    if (target_type == TYPE_FLOAT && v.type == TYPE_INT)
        return make_float((double)v.i);
    if (target_type == TYPE_INT && v.type == TYPE_FLOAT &&
        v.f == (double)(long long)v.f)
        return make_int((long long)v.f);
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
        out_buf = realloc(out_buf, nc);
        out_cap = nc;
    }
    memcpy(out_buf + out_len, text, n);
    out_len += n;
    out_buf[out_len] = '\0';
}

static char rt_msg[256];
static int rt_line = 0;

static int rt_fail(int line, const char *msg)
{
    snprintf(rt_msg, sizeof(rt_msg), "%s", msg);
    rt_line = line;
    return 0;
}

#define MAX_LOOP_ITERATIONS 10000000L

static int exec_node(Node *n);
static Value eval_node(Node *n);

static Value eval_binary(Node *e)
{
    Value l, r;

    if (e->op == AND) {
        l = eval_node(e->a);
        if (l.type == T_UNKNOWN) return l;
        if (!l.b) return make_bool(0);
        return eval_node(e->b);
    }
    if (e->op == OR) {
        l = eval_node(e->a);
        if (l.type == T_UNKNOWN) return l;
        if (l.b) return make_bool(1);
        return eval_node(e->b);
    }

    l = eval_node(e->a);
    if (l.type == T_UNKNOWN) return l;
    r = eval_node(e->b);
    if (r.type == T_UNKNOWN) return r;

    switch (e->op) {
    case PLUS: case MINUS: case MULT: case DIV:

        if (l.type == TYPE_FLOAT || r.type == TYPE_FLOAT) {
            double a = as_double(l), b = as_double(r), res = 0;
            switch (e->op) {
            case PLUS:  res = a + b; break;
            case MINUS: res = a - b; break;
            case MULT:  res = a * b; break;
            case DIV:
                if (b == 0.0) { rt_fail(e->line, "Division by zero"); return make_unknown(); }
                res = a / b; break;
            default:
                rt_fail(e->line, "Unknown operator at runtime");
                return make_unknown();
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
            }
            return make_int(res);
        }
    case LT: case LE: case GT: case GE: {
        double a = as_double(l), b = as_double(r);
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
            eq = as_double(l) == as_double(r);
        return make_bool(e->op == EQ ? eq : !eq);
    }
    default:
        rt_fail(e->line, "Unknown operator at runtime");
        return make_unknown();
    }
}

static Value eval_node(Node *n)
{
    RuntimeVar *var;
    Value x;

    switch (n->kind) {
    case K_INT:    return make_int(n->ival);
    case K_FLOAT:  return make_float(n->fval);
    case K_STRING: return make_string(n->sval);
    case K_BOOL:   return make_bool(n->bval);
    case K_VAR:
        var = find_var(n->sval);
        if (var == NULL) {
            char buf[256];
            snprintf(buf, sizeof(buf), "Variable '%s' is not declared", n->sval);
            rt_fail(n->line, buf);
            return make_unknown();
        }
        return var->v;
    case K_UNARY:
        x = eval_node(n->a);
        if (x.type == T_UNKNOWN) return x;
        if (n->op == NOT) return make_bool(!x.b);
        return x.type == TYPE_FLOAT ? make_float(-x.f) : make_int(-x.i);
    case K_BINARY:
        return eval_binary(n);
    default:
        return make_unknown();
    }
}

static int exec_list(Node *list)
{
    Node *s;
    for (s = list; s != NULL; s = s->next) {
        if (!exec_node(s)) return 0;
    }
    return 1;
}

static int exec_node(Node *n)
{
    Value v;
    RuntimeVar *var;
    long iter;

    if (n == NULL) return 1;

    switch (n->kind) {
    case K_BLOCK: {
        int mark = push_scope();
        int ok = exec_list(n->a);
        pop_scope(mark);
        return ok;
    }

    case K_DECL:
        v = eval_node(n->a);
        if (v.type == T_UNKNOWN) return 0;
        v = convert(v, n->type);
        if (declare_var(n->sval, n->type, v) == NULL)
            return rt_fail(n->line, "Too many variables in scope");
        return 1;

    case K_ASSIGN:
        v = eval_node(n->a);
        if (v.type == T_UNKNOWN) return 0;
        var = find_var(n->sval);
        if (var == NULL) return rt_fail(n->line, "Variable not found at runtime");
        var->v = convert(v, var->decl_type);
        return 1;

    case K_PRINT: {
        char tmp[64];
        if (n->a == NULL) { out_append("\n"); return 1; }
        v = eval_node(n->a);
        if (v.type == T_UNKNOWN) return 0;
        switch (v.type) {
        case TYPE_INT:    snprintf(tmp, sizeof(tmp), "%lld", v.i); out_append(tmp); break;
        case TYPE_FLOAT:  snprintf(tmp, sizeof(tmp), "%g", v.f);   out_append(tmp); break;
        case TYPE_BOOL:   out_append(v.b ? "true" : "false"); break;
        case TYPE_STRING: out_append(v.s ? v.s : ""); break;
        default:          break;
        }
        return 1;
    }

    case K_IF:
        v = eval_node(n->a);
        if (v.type == T_UNKNOWN) return 0;
        if (v.b) return exec_node(n->b);
        return n->c ? exec_node(n->c) : 1;

    case K_WHILE:
        iter = 0;
        for (;;) {
            v = eval_node(n->a);
            if (v.type == T_UNKNOWN) return 0;
            if (!v.b) return 1;
            if (++iter > MAX_LOOP_ITERATIONS)
                return rt_fail(n->line, "Loop iteration limit exceeded");
            if (!exec_node(n->b)) return 0;
        }

    default:
        return 1;
    }
}


static int finish_run(int code)
{
    fflush(stderr);
    fclose(stderr);
    return code;
}

int main(int argc, char **argv)
{
    const char *inputs[64];
    const char *output = "out.txt";
    int n_inputs = 0;
    int run_mode = 0;
    int rc = 0;
    int i;

    if (argc == 1) {
        inputs[n_inputs++] = "in.txt";
        run_mode = 1;
    } else if (argc == 2) {
        inputs[n_inputs++] = argv[1];
    } else if (argc >= 3 && argc <= 65) {
        for (i = 1; i < argc - 1; i++) inputs[n_inputs++] = argv[i];
        output = argv[argc - 1];
        run_mode = 1;
    } else {
        fprintf(stderr, "Usage: %s [input-file [output-file]]\n", argv[0]);
        return 64;
    }

    if (run_mode) {
        FILE *out = fopen(output, "w");
        if (out == NULL) {
            perror(output);
            return 64;
        }
        freopen(output, "w", stderr);
        fclose(out);
        yyout = stderr;
    }

    initSymbolTable();
    for (i = 0; i < n_inputs; i++) {
        int r1;
        yyin = fopen(inputs[i], "r");
        if (yyin == NULL) {
            fprintf(stderr, "Error: cannot open input file '%s'\n", inputs[i]);
            return run_mode ? finish_run(64) : 64;
        }
        if (i > 0) {
            yyrestart(yyin);
            yylineno = 1;
        }
        r1 = yyparse();
        if (r1 != 0) rc = r1;
        fclose(yyin);
    }
    closeSymbolTable();

    if (had_error) {
        fprintf(stderr, "Compilation failed: lexical error(s)\n");
        return run_mode ? finish_run(2) : 2;
    }
    if (rc != 0 || syntax_error_flag) {
        fprintf(stderr, "Compilation failed: syntax error(s)\n");
        return run_mode ? finish_run(1) : 1;
    }
    if (semantic_error) {
        fprintf(stderr, "Compilation failed: semantic error(s)\n");
        return run_mode ? finish_run(3) : 3;
    }


    if (!run_mode) return 0;

    for (i = 0; i < roots_count; i++) {
        if (!exec_list(all_roots[i])) {
            fprintf(stderr, "Runtime error at line %d: %s\n", rt_line, rt_msg);
            return finish_run(4);
        }
    }
    if (out_buf != NULL) fprintf(yyout, "%s", out_buf);
    return finish_run(0);
}
