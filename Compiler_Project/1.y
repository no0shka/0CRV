%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "symtab.h"

int  yylex(void);
void yyerror(const char *);
void yyrestart(FILE *);
extern int   yylineno;
extern FILE *yyin;
extern FILE *yyout;

FILE *yyError;          /* outError.txt  */
FILE *treeFile;         /* tree.txt      */
FILE *symFile;          /* symtable.txt  */
char  curFile[256] = "";
int   errorCount = 0;   /* errors in the current input file */
int   halt = 0;         /* set when a runtime error happens */

/* ---------------- Syntax tree ---------------- */
enum { K_BLOCK, K_NUM, K_VAR, K_BIN, K_NEG, K_DECL, K_ASSIGN, K_PRINT, K_IF, K_WHILE };

typedef struct Node {
    int  kind;
    char label[64];
    int  val;               /* number / symbol index / operator code */
    int  line;
    struct Node *c[3];      /* children                              */
    struct Node *next;      /* next statement inside a block         */
} Node;

Node *root = NULL;

Node *new_node(int kind, const char *label, Node *a, Node *b, Node *c) {
    Node *n = (Node *)calloc(1, sizeof(Node));
    n->kind = kind;
    strncpy(n->label, label, 63);
    n->line = yylineno;
    n->c[0] = a; n->c[1] = b; n->c[2] = c;
    return n;
}
Node *num_node(int v) {
    char b[32]; sprintf(b, "%d", v);
    Node *n = new_node(K_NUM, b, NULL, NULL, NULL);
    n->val = v;
    return n;
}
Node *var_node(int idx) {
    Node *n = new_node(K_VAR, symtab[idx].name, NULL, NULL, NULL);
    n->val = idx;
    return n;
}
Node *bin_node(int op, const char *label, Node *a, Node *b) {
    Node *n = new_node(K_BIN, label, a, b, NULL);
    n->val = op;
    return n;
}

/* ---------------- Errors ---------------- */
void semantic_error(const char *fmt, const char *name) {
    fprintf(yyError, "%s: Semantic error in line %d: ", curFile, yylineno);
    fprintf(yyError, fmt, name);
    fprintf(yyError, "\n");
    errorCount++;
}
void runtime_error(int line, const char *msg) {
    fprintf(yyError, "%s: Runtime error in line %d: %s\n", curFile, line, msg);
    errorCount++;
    halt = 1;
}

/* ---------------- Draw the syntax tree into tree.txt ---------------- */
void print_tree(FILE *f, Node *n, const char *prefix, int last, int isRoot) {
    char np[1024];
    Node **kids; int cnt = 0, i;
    fprintf(f, "%s%s%s\n", prefix, isRoot ? "" : (last ? "`-- " : "|-- "), n->label);
    snprintf(np, sizeof np, "%s%s", prefix, isRoot ? "" : (last ? "    " : "|   "));
    if (n->kind == K_BLOCK) { Node *s; for (s = n->c[0]; s; s = s->next) cnt++; }
    else { for (i = 0; i < 3; i++) if (n->c[i]) cnt++; }
    if (cnt == 0) return;
    kids = (Node **)malloc(cnt * sizeof(Node *));
    cnt = 0;
    if (n->kind == K_BLOCK) { Node *s; for (s = n->c[0]; s; s = s->next) kids[cnt++] = s; }
    else { for (i = 0; i < 3; i++) if (n->c[i]) kids[cnt++] = n->c[i]; }
    for (i = 0; i < cnt; i++) print_tree(f, kids[i], np, i == cnt - 1, 0);
    free(kids);
}

/* ---------------- Execute the program (the "target" result) ---------------- */
int eval(Node *n) {
    int a, b;
    switch (n->kind) {
    case K_NUM: return n->val;
    case K_VAR: return symtab[n->val].value;
    case K_NEG: return -eval(n->c[0]);
    case K_BIN:
        a = eval(n->c[0]); b = eval(n->c[1]);
        switch (n->val) {
        case '+': return a + b;
        case '-': return a - b;
        case '*': return a * b;
        case '/': if (b == 0) { runtime_error(n->line, "division by zero"); return 0; }
                  return a / b;
        case '<': return a < b;
        case '>': return a > b;
        case 'E': return a == b;
        case 'N': return a != b;
        case 'L': return a <= b;
        case 'G': return a >= b;
        }
    }
    return 0;
}

void exec(Node *s) {
    int v, it;
    for (; s && !halt; s = s->next) {
        switch (s->kind) {
        case K_DECL:
            v = s->c[1] ? eval(s->c[1]) : 0;
            if (halt) return;
            symtab[s->val].value = v;
            fprintf(yyout, "declare int %s = %d\n", symtab[s->val].name, v);
            break;
        case K_ASSIGN:
            v = eval(s->c[1]);
            if (halt) return;
            symtab[s->c[0]->val].value = v;
            fprintf(yyout, "%s = %d\n", symtab[s->c[0]->val].name, v);
            break;
        case K_PRINT:
            v = eval(s->c[0]);
            if (halt) return;
            fprintf(yyout, "print --> %d\n", v);
            break;
        case K_IF:
            v = eval(s->c[0]);
            if (halt) return;
            fprintf(yyout, "if true=1,false=0,result --> %d\n", v);
            if (v) exec(s->c[1]->c[0]);
            else if (s->c[2]) exec(s->c[2]->c[0]);
            break;
        case K_WHILE:
            it = 0;
            while (!halt) {
                v = eval(s->c[0]);
                if (halt) return;
                fprintf(yyout, "while true=1,false=0,result --> %d\n", v);
                if (!v) break;
                if (++it > 10000) { runtime_error(s->line, "possible infinite loop (more than 10000 iterations)"); break; }
                exec(s->c[1]->c[0]);
            }
            break;
        }
    }
}
%}

%code requires { struct Node; }

%union {
    int  num;
    struct Node *node;
}

%define parse.error verbose

%token INT "int"
%token IF "if"
%token ELSE "else"
%token WHILE "while"
%token END "end"
%token PRINT "print"
%token EQ "=="
%token NE "!="
%token LE "<="
%token GE ">="
%token <num> NUM "number"
%token <num> ID  "identifier"

%type <node> stmts stmt expr

%nonassoc EQ NE '<' '>' LE GE
%left '+' '-'
%left '*' '/'
%right UMINUS

%%
program:
        stmts                           { root = new_node(K_BLOCK, "program", $1, NULL, NULL); }
        ;

stmts:
        /* empty */                     { $$ = NULL; }
      | stmt stmts                      { if ($1) { $1->next = $2; $$ = $1; } else $$ = $2; }
      ;

stmt:
        INT ID '=' expr ';'             {
                                            if (symtab[$2].declared)
                                                semantic_error("variable '%s' is already declared", symtab[$2].name);
                                            symtab[$2].declared = 1;
                                            strcpy(symtab[$2].type, "int");
                                            $$ = new_node(K_DECL, "declare", var_node($2), $4, NULL);
                                            $$->val = $2;
                                        }
      | INT ID ';'                      {
                                            if (symtab[$2].declared)
                                                semantic_error("variable '%s' is already declared", symtab[$2].name);
                                            symtab[$2].declared = 1;
                                            strcpy(symtab[$2].type, "int");
                                            $$ = new_node(K_DECL, "declare", var_node($2), NULL, NULL);
                                            $$->val = $2;
                                        }
      | ID '=' expr ';'                 {
                                            if (!symtab[$1].declared)
                                                semantic_error("variable '%s' used before declaration", symtab[$1].name);
                                            $$ = new_node(K_ASSIGN, "=", var_node($1), $3, NULL);
                                        }
      | PRINT '(' expr ')' ';'          { $$ = new_node(K_PRINT, "print", $3, NULL, NULL); }
      | IF '(' expr ')' ':' stmts END   { $$ = new_node(K_IF, "if", $3, new_node(K_BLOCK, "then", $6, NULL, NULL), NULL); }
      | IF '(' expr ')' ':' stmts ELSE ':' stmts END
                                        { $$ = new_node(K_IF, "if", $3, new_node(K_BLOCK, "then", $6, NULL, NULL),
                                                                        new_node(K_BLOCK, "else", $9, NULL, NULL)); }
      | WHILE '(' expr ')' ':' stmts END
                                        { $$ = new_node(K_WHILE, "while", $3, new_node(K_BLOCK, "body", $6, NULL, NULL), NULL); }
      | error ';'                       { yyerrok; $$ = NULL; }   /* skip the bad statement */
      ;

expr:
        NUM                             { $$ = num_node($1); }
      | ID                              {
                                            if (!symtab[$1].declared)
                                                semantic_error("variable '%s' used before declaration", symtab[$1].name);
                                            $$ = var_node($1);
                                        }
      | expr '+' expr                   { $$ = bin_node('+', "+",  $1, $3); }
      | expr '-' expr                   { $$ = bin_node('-', "-",  $1, $3); }
      | expr '*' expr                   { $$ = bin_node('*', "*",  $1, $3); }
      | expr '/' expr                   { $$ = bin_node('/', "/",  $1, $3); }
      | expr '<' expr                   { $$ = bin_node('<', "<",  $1, $3); }
      | expr '>' expr                   { $$ = bin_node('>', ">",  $1, $3); }
      | expr EQ expr                    { $$ = bin_node('E', "==", $1, $3); }
      | expr NE expr                    { $$ = bin_node('N', "!=", $1, $3); }
      | expr LE expr                    { $$ = bin_node('L', "<=", $1, $3); }
      | expr GE expr                    { $$ = bin_node('G', ">=", $1, $3); }
      | '-' expr %prec UMINUS           { $$ = new_node(K_NEG, "neg", $2, NULL, NULL); }
      | '(' expr ')'                    { $$ = $2; }
      ;
%%

void yyerror(const char *s) {
    if (strncmp(s, "syntax error, ", 14) == 0) s += 14;   /* keep the useful part only */
    fprintf(yyError, "%s: Syntax error in line %d: %s\n", curFile, yylineno, s);
    errorCount++;
}

/* Compile ONE input file; results are appended to the single output files */
int compile_file(const char *name, int *totalErrors) {
    int i, rc;
    yyin = fopen(name, "r");
    if (!yyin) {
        fprintf(yyError, "%s: cannot open input file\n", name);
        fprintf(yyout,   "===== File: %s =====\nCannot open the file.\n\n", name);
        (*totalErrors)++;
        return 1;
    }
    strncpy(curFile, name, 255);
    reset_symtab();
    errorCount = 0; halt = 0; root = NULL;
    yyrestart(yyin);
    yylineno = 1;

    fprintf(yyout,    "===== File: %s =====\n", name);
    fprintf(treeFile, "===== File: %s =====\n", name);
    fprintf(symFile,  "===== File: %s =====\n", name);

    rc = yyparse();

    if (rc == 0 && errorCount == 0) {
        print_tree(treeFile, root, "", 1, 1);     /* syntax tree  */
        exec(root->c[0]);                         /* run program  */
    }
    if (errorCount > 0) {
        fprintf(yyout,    "Compilation FAILED with %d error(s) - see outError.txt\n", errorCount);
        fprintf(treeFile, "No tree: the input has errors.\n");
        *totalErrors += errorCount;
    }

    /* symbol table */
    fprintf(symFile, "%-20s %-6s %-6s %s\n", "Name", "Type", "Line", "Value");
    for (i = 0; i < symCount; i++)
        fprintf(symFile, "%-20s %-6s %-6d %d\n", symtab[i].name, symtab[i].type, symtab[i].line,
                (errorCount == 0) ? symtab[i].value : 0);

    fprintf(yyout, "\n"); fprintf(treeFile, "\n"); fprintf(symFile, "\n");
    fclose(yyin);
    return errorCount;
}

int main(int argc, char **argv) {
    int i, total = 0;
    yyout    = fopen("out.txt",      "w");
    yyError  = fopen("outError.txt", "w");
    treeFile = fopen("tree.txt",     "w");
    symFile  = fopen("symtable.txt", "w");

    if (argc < 2) compile_file("in.txt", &total);          /* default input like the labs */
    else for (i = 1; i < argc; i++) compile_file(argv[i], &total);   /* BONUS: many input files -> one output file */

    if (total == 0) {
        fprintf(yyError, "No errors.\n");
        printf("Compilation finished successfully. See out.txt, tree.txt, symtable.txt\n");
    } else
        printf("Compilation finished with %d error(s). See outError.txt\n", total);

    fclose(yyout); fclose(yyError); fclose(treeFile); fclose(symFile);
    return 0;
}
