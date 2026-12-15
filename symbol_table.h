#ifndef SYMBOL_TABLE_H
#define SYMBOL_TABLE_H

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
} Symbol;

void initSymbolTable(void);
int addSymbol(const char *name, DataType type);
Symbol *lookupSymbol(const char *name);
void enterScope(void);
void exitScope(void);
int getCurrentScope(void);

void closeSymbolTable(void);

extern int semantic_error;

#endif
