#include <stdio.h>
#include <string.h>
#include "symbol_table.h"

extern int yylineno;                 
static Symbol symbolTable[MAX_SYMBOLS];
static int symbolCount = 0;
static int currentScope = 0;
static FILE *symbolLog = NULL;       

int semantic_error = 0;            

static const char *typeName(DataType t) {
    switch (t) {
        case TYPE_INT:    return "int";
        case TYPE_FLOAT:  return "float";
        case TYPE_BOOL:   return "bool";
        default:          return "string";
    }
}

static void logSymbol(const Symbol *s) {
    if (symbolLog)
        fprintf(symbolLog, "%-20s %-8s %-6d %s\n",
                s->name, typeName(s->type), s->scope,
                s->is_for_variable ? "yes" : "no");
}

void initSymbolTable(void) {
    symbolCount = 0;
    currentScope = 0;
    semantic_error = 0;
    symbolLog = fopen("symbol_table.txt", "w");
    if (symbolLog) {
        fprintf(symbolLog, "========== SYMBOL TABLE ==========\n");
        fprintf(symbolLog, "%-20s %-8s %-6s %s\n", "Name", "Type", "Scope", "ForVar");
    }
}

int addSymbol(const char *name, DataType type, int is_for_variable) {

    if (symbolCount >= MAX_SYMBOLS) {
        fprintf(stderr, "Error at line %d: Symbol Table is full.\n", yylineno);
        semantic_error = 1;
        return 0;
    }

    if (strlen(name) >= MAX_NAME_LENGTH) {         
        fprintf(stderr, "Error at line %d: Identifier '%.20s...' is too long (max %d characters).\n",
                yylineno, name, MAX_NAME_LENGTH - 1);
        semantic_error = 1;
        return 0;
    }

    for (int i = 0; i < symbolCount; i++) {
        if (strcmp(symbolTable[i].name, name) == 0 &&
            symbolTable[i].scope == currentScope) {

            fprintf(stderr, "Semantic error at line %d: Variable '%s' is already declared in this scope.\n",
                    yylineno, name);
            semantic_error = 1;
            return 0;
        }
    }

    strcpy(symbolTable[symbolCount].name, name);
    symbolTable[symbolCount].type = type;
    symbolTable[symbolCount].scope = currentScope;
    symbolTable[symbolCount].is_for_variable = is_for_variable;

    symbolCount++;
    return 1;
}

Symbol *lookupSymbol(const char *name) {
    for (int i = symbolCount - 1; i >= 0; i--) {
        if (strcmp(symbolTable[i].name, name) == 0) {
            return &symbolTable[i];
        }
    }
    return NULL;
}

void enterScope(void) {
    currentScope++;
}

void exitScope(void) {

    if (currentScope == 0) {
        return;
    }

    int i = 0;
    while (i < symbolCount) {
        if (symbolTable[i].scope == currentScope) {

            logSymbol(&symbolTable[i]);      

            for (int j = i; j < symbolCount - 1; j++) {
                symbolTable[j] = symbolTable[j + 1];
            }
            symbolCount--;
        }
        else {
            i++;
        }
    }

    currentScope--;
}

int getCurrentScope(void) {
    return currentScope;
}


void closeSymbolTable(void) {
    for (int i = 0; i < symbolCount; i++)
        logSymbol(&symbolTable[i]);
    if (symbolLog) fclose(symbolLog);
}
