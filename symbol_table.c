#include <stdio.h>
#include <string.h>
#include "symbol_table.h"

static Symbol symbolTable[MAX_SYMBOLS];
static int symbolCount = 0;
static int currentScope = 0;

void initSymbolTable(void) {
    symbolCount = 0;
    currentScope = 0;
}

int addSymbol(const char *name, DataType type, int is_for_variable) {

    if (symbolCount >= MAX_SYMBOLS) {
        printf("Error: Symbol Table is full.\n");
        return 0;
    }


    for (int i = 0; i < symbolCount; i++) {
        if (strcmp(symbolTable[i].name, name) == 0 &&
            symbolTable[i].scope == currentScope) {

            printf("Error: Variable '%s' is already declared in this scope.\n", name);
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
