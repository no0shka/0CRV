
#ifndef AST_H
#define AST_H

typedef enum { EX_INT, EX_FLOAT, EX_STRING, EX_BOOL,
               EX_VAR, EX_UNARY, EX_BINARY } ExprKind;

typedef struct Expr {
    ExprKind kind;
    int line;
    int op;
    long long ival;
    double fval;
    int bval;
    char *sval;
    char *name;
    struct Expr *l, *r;
} Expr;

typedef enum { ST_DECL, ST_ASSIGN, ST_PRINT, ST_IF,
               ST_WHILE, ST_FOR, ST_BLOCK } StmtKind;

typedef struct Stmt {
    StmtKind kind;
    int line;
    char *name;
    int decl_type;
    int is_endl;
    Expr *expr;
    Expr *expr2;
    struct Stmt *body;
    struct Stmt *else_body;
    struct Stmt *next;
} Stmt;

typedef struct { int typ; Expr *node; } ExprInfo;
typedef struct { int typ; char *name; } SymInfo;

#endif
