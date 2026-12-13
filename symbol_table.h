#ifndef SYMBOL_TABLE_H
#define SYMBOL_TABLE_H

#include <stdio.h>

#define MAX_SYMBOLS 1000
#define MAX_NAME_LENGTH 100

typedef enum {
    TYPE_INT,
    TYPE_FLOAT,
    TYPE_BOOL,
    TYPE_STRING
} DataType;

typedef struct {
    char name[MAX_NAME_LENGTH];
    DataType type;
    int scope;
    int is_for_variable;
} Symbol;

void initSymbolTable(void);
int addSymbol(const char *name, DataType type, int is_for_variable);
Symbol *lookupSymbol(const char *name);
void enterScope(void);
void exitScope(void);
int getCurrentScope(void);

void closeSymbolTable(void);

extern int semantic_error;

#endif
