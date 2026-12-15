/* symtab.h : Symbol table shared between the Scanner (1.l) and the Parser (1.y) */
#ifndef SYMTAB_H
#define SYMTAB_H

#define MAXSYM 500

typedef struct {
    char name[64];   /* identifier name                              */
    char type[8];    /* data type ("int")  - filled by the parser    */
    int  declared;   /* 1 after "int x;" was seen                    */
    int  value;      /* current value (used when executing)          */
    int  line;       /* line where the identifier first appeared     */
} Symbol;

extern Symbol symtab[MAXSYM];
extern int    symCount;

int  install(const char *name, int line);  /* insert if new, return index */
void reset_symtab(void);                   /* clear table (new input file) */

#endif
