/* A Bison parser, made by GNU Bison 3.8.2.  */

/* Bison implementation for Yacc-like parsers in C

   Copyright (C) 1984, 1989-1990, 2000-2015, 2018-2021 Free Software Foundation,
   Inc.

   This program is free software: you can redistribute it and/or modify
   it under the terms of the GNU General Public License as published by
   the Free Software Foundation, either version 3 of the License, or
   (at your option) any later version.

   This program is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
   GNU General Public License for more details.

   You should have received a copy of the GNU General Public License
   along with this program.  If not, see <https://www.gnu.org/licenses/>.  */

/* As a special exception, you may create a larger work that contains
   part or all of the Bison parser skeleton and distribute that work
   under terms of your choice, so long as that work isn't itself a
   parser generator using the skeleton or a modified version thereof
   as a parser skeleton.  Alternatively, if you modify or redistribute
   the parser skeleton itself, you may (at your option) remove this
   special exception, which will cause the skeleton and the resulting
   Bison output files to be licensed under the GNU General Public
   License without this special exception.

   This special exception was added by the Free Software Foundation in
   version 2.2 of Bison.  */

/* C LALR(1) parser skeleton written by Richard Stallman, by
   simplifying the original so-called "semantic" parser.  */

/* DO NOT RELY ON FEATURES THAT ARE NOT DOCUMENTED in the manual,
   especially those whose name start with YY_ or yy_.  They are
   private implementation details that can be changed or removed.  */

/* All symbols defined below should begin with yy or YY, to avoid
   infringing on user name space.  This should be done even for local
   variables, as they might otherwise be expanded by user macros.
   There are some unavoidable exceptions within include files to
   define necessary library symbols; they are noted "INFRINGES ON
   USER NAME SPACE" below.  */

/* Identify Bison output, and Bison version.  */
#define YYBISON 30802

/* Bison version string.  */
#define YYBISON_VERSION "3.8.2"

/* Skeleton name.  */
#define YYSKELETON_NAME "yacc.c"

/* Pure parsers.  */
#define YYPURE 0

/* Push parsers.  */
#define YYPUSH 0

/* Pull parsers.  */
#define YYPULL 1




/* First part of user prologue.  */
#line 1 "parser.y"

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


#line 236 "y.tab.c"

# ifndef YY_CAST
#  ifdef __cplusplus
#   define YY_CAST(Type, Val) static_cast<Type> (Val)
#   define YY_REINTERPRET_CAST(Type, Val) reinterpret_cast<Type> (Val)
#  else
#   define YY_CAST(Type, Val) ((Type) (Val))
#   define YY_REINTERPRET_CAST(Type, Val) ((Type) (Val))
#  endif
# endif
# ifndef YY_NULLPTR
#  if defined __cplusplus
#   if 201103L <= __cplusplus
#    define YY_NULLPTR nullptr
#   else
#    define YY_NULLPTR 0
#   endif
#  else
#   define YY_NULLPTR ((void*)0)
#  endif
# endif

/* Use api.header.include to #include this header
   instead of duplicating it here.  */
#ifndef YY_YY_Y_TAB_H_INCLUDED
# define YY_YY_Y_TAB_H_INCLUDED
/* Debug traces.  */
#ifndef YYDEBUG
# define YYDEBUG 0
#endif
#if YYDEBUG
extern int yydebug;
#endif

/* Token kinds.  */
#ifndef YYTOKENTYPE
# define YYTOKENTYPE
  enum yytokentype
  {
    YYEMPTY = -2,
    YYEOF = 0,                     /* "end of file"  */
    YYerror = 256,                 /* error  */
    YYUNDEF = 257,                 /* "invalid token"  */
    INT = 258,                     /* INT  */
    FLOAT = 259,                   /* FLOAT  */
    BOOL = 260,                    /* BOOL  */
    STRING = 261,                  /* STRING  */
    IF = 262,                      /* IF  */
    ELSE = 263,                    /* ELSE  */
    WHILE = 264,                   /* WHILE  */
    PRINT = 265,                   /* PRINT  */
    ENDL = 266,                    /* ENDL  */
    TRUE = 267,                    /* TRUE  */
    FALSE = 268,                   /* FALSE  */
    EQ = 269,                      /* EQ  */
    NE = 270,                      /* NE  */
    GT = 271,                      /* GT  */
    LT = 272,                      /* LT  */
    GE = 273,                      /* GE  */
    LE = 274,                      /* LE  */
    AND = 275,                     /* AND  */
    OR = 276,                      /* OR  */
    PLUS = 277,                    /* PLUS  */
    MINUS = 278,                   /* MINUS  */
    MULT = 279,                    /* MULT  */
    DIV = 280,                     /* DIV  */
    NOT = 281,                     /* NOT  */
    ASSIGN = 282,                  /* ASSIGN  */
    SEMICOLON = 283,               /* SEMICOLON  */
    COMMA = 284,                   /* COMMA  */
    LPAREN = 285,                  /* LPAREN  */
    RPAREN = 286,                  /* RPAREN  */
    LBRACE = 287,                  /* LBRACE  */
    RBRACE = 288,                  /* RBRACE  */
    ID = 289,                      /* ID  */
    STRING_LITERAL = 290,          /* STRING_LITERAL  */
    INT_LITERAL = 291,             /* INT_LITERAL  */
    FLOAT_LITERAL = 292,           /* FLOAT_LITERAL  */
    INVALID_TOKEN = 293            /* INVALID_TOKEN  */
  };
  typedef enum yytokentype yytoken_kind_t;
#endif

/* Value type.  */
#if ! defined YYSTYPE && ! defined YYSTYPE_IS_DECLARED
union YYSTYPE
{
#line 168 "parser.y"

    int int_value;
    float float_value;
    char *string_value;
    void *ptr;
    int typ;

#line 332 "y.tab.c"

};
typedef union YYSTYPE YYSTYPE;
# define YYSTYPE_IS_TRIVIAL 1
# define YYSTYPE_IS_DECLARED 1
#endif


extern YYSTYPE yylval;


int yyparse (void);


#endif /* !YY_YY_Y_TAB_H_INCLUDED  */
/* Symbol kind.  */
enum yysymbol_kind_t
{
  YYSYMBOL_YYEMPTY = -2,
  YYSYMBOL_YYEOF = 0,                      /* "end of file"  */
  YYSYMBOL_YYerror = 1,                    /* error  */
  YYSYMBOL_YYUNDEF = 2,                    /* "invalid token"  */
  YYSYMBOL_INT = 3,                        /* INT  */
  YYSYMBOL_FLOAT = 4,                      /* FLOAT  */
  YYSYMBOL_BOOL = 5,                       /* BOOL  */
  YYSYMBOL_STRING = 6,                     /* STRING  */
  YYSYMBOL_IF = 7,                         /* IF  */
  YYSYMBOL_ELSE = 8,                       /* ELSE  */
  YYSYMBOL_WHILE = 9,                      /* WHILE  */
  YYSYMBOL_PRINT = 10,                     /* PRINT  */
  YYSYMBOL_ENDL = 11,                      /* ENDL  */
  YYSYMBOL_TRUE = 12,                      /* TRUE  */
  YYSYMBOL_FALSE = 13,                     /* FALSE  */
  YYSYMBOL_EQ = 14,                        /* EQ  */
  YYSYMBOL_NE = 15,                        /* NE  */
  YYSYMBOL_GT = 16,                        /* GT  */
  YYSYMBOL_LT = 17,                        /* LT  */
  YYSYMBOL_GE = 18,                        /* GE  */
  YYSYMBOL_LE = 19,                        /* LE  */
  YYSYMBOL_AND = 20,                       /* AND  */
  YYSYMBOL_OR = 21,                        /* OR  */
  YYSYMBOL_PLUS = 22,                      /* PLUS  */
  YYSYMBOL_MINUS = 23,                     /* MINUS  */
  YYSYMBOL_MULT = 24,                      /* MULT  */
  YYSYMBOL_DIV = 25,                       /* DIV  */
  YYSYMBOL_NOT = 26,                       /* NOT  */
  YYSYMBOL_ASSIGN = 27,                    /* ASSIGN  */
  YYSYMBOL_SEMICOLON = 28,                 /* SEMICOLON  */
  YYSYMBOL_COMMA = 29,                     /* COMMA  */
  YYSYMBOL_LPAREN = 30,                    /* LPAREN  */
  YYSYMBOL_RPAREN = 31,                    /* RPAREN  */
  YYSYMBOL_LBRACE = 32,                    /* LBRACE  */
  YYSYMBOL_RBRACE = 33,                    /* RBRACE  */
  YYSYMBOL_ID = 34,                        /* ID  */
  YYSYMBOL_STRING_LITERAL = 35,            /* STRING_LITERAL  */
  YYSYMBOL_INT_LITERAL = 36,               /* INT_LITERAL  */
  YYSYMBOL_FLOAT_LITERAL = 37,             /* FLOAT_LITERAL  */
  YYSYMBOL_INVALID_TOKEN = 38,             /* INVALID_TOKEN  */
  YYSYMBOL_YYACCEPT = 39,                  /* $accept  */
  YYSYMBOL_Program = 40,                   /* Program  */
  YYSYMBOL_StatementList = 41,             /* StatementList  */
  YYSYMBOL_Statement = 42,                 /* Statement  */
  YYSYMBOL_Declaration = 43,               /* Declaration  */
  YYSYMBOL_44_1 = 44,                      /* $@1  */
  YYSYMBOL_Type = 45,                      /* Type  */
  YYSYMBOL_Assignment = 46,                /* Assignment  */
  YYSYMBOL_PrintStatement = 47,            /* PrintStatement  */
  YYSYMBOL_IfStatement = 48,               /* IfStatement  */
  YYSYMBOL_WhileStatement = 49,            /* WhileStatement  */
  YYSYMBOL_Block = 50,                     /* Block  */
  YYSYMBOL_51_2 = 51,                      /* $@2  */
  YYSYMBOL_Expression = 52,                /* Expression  */
  YYSYMBOL_LogicalOr = 53,                 /* LogicalOr  */
  YYSYMBOL_LogicalAnd = 54,                /* LogicalAnd  */
  YYSYMBOL_Equality = 55,                  /* Equality  */
  YYSYMBOL_Relational = 56,                /* Relational  */
  YYSYMBOL_Additive = 57,                  /* Additive  */
  YYSYMBOL_Multiplicative = 58,            /* Multiplicative  */
  YYSYMBOL_Unary = 59,                     /* Unary  */
  YYSYMBOL_Primary = 60                    /* Primary  */
};
typedef enum yysymbol_kind_t yysymbol_kind_t;




#ifdef short
# undef short
#endif

/* On compilers that do not define __PTRDIFF_MAX__ etc., make sure
   <limits.h> and (if available) <stdint.h> are included
   so that the code can choose integer types of a good width.  */

#ifndef __PTRDIFF_MAX__
# include <limits.h> /* INFRINGES ON USER NAME SPACE */
# if defined __STDC_VERSION__ && 199901 <= __STDC_VERSION__
#  include <stdint.h> /* INFRINGES ON USER NAME SPACE */
#  define YY_STDINT_H
# endif
#endif

/* Narrow types that promote to a signed type and that can represent a
   signed or unsigned integer of at least N bits.  In tables they can
   save space and decrease cache pressure.  Promoting to a signed type
   helps avoid bugs in integer arithmetic.  */

#ifdef __INT_LEAST8_MAX__
typedef __INT_LEAST8_TYPE__ yytype_int8;
#elif defined YY_STDINT_H
typedef int_least8_t yytype_int8;
#else
typedef signed char yytype_int8;
#endif

#ifdef __INT_LEAST16_MAX__
typedef __INT_LEAST16_TYPE__ yytype_int16;
#elif defined YY_STDINT_H
typedef int_least16_t yytype_int16;
#else
typedef short yytype_int16;
#endif

/* Work around bug in HP-UX 11.23, which defines these macros
   incorrectly for preprocessor constants.  This workaround can likely
   be removed in 2023, as HPE has promised support for HP-UX 11.23
   (aka HP-UX 11i v2) only through the end of 2022; see Table 2 of
   <https://h20195.www2.hpe.com/V2/getpdf.aspx/4AA4-7673ENW.pdf>.  */
#ifdef __hpux
# undef UINT_LEAST8_MAX
# undef UINT_LEAST16_MAX
# define UINT_LEAST8_MAX 255
# define UINT_LEAST16_MAX 65535
#endif

#if defined __UINT_LEAST8_MAX__ && __UINT_LEAST8_MAX__ <= __INT_MAX__
typedef __UINT_LEAST8_TYPE__ yytype_uint8;
#elif (!defined __UINT_LEAST8_MAX__ && defined YY_STDINT_H \
       && UINT_LEAST8_MAX <= INT_MAX)
typedef uint_least8_t yytype_uint8;
#elif !defined __UINT_LEAST8_MAX__ && UCHAR_MAX <= INT_MAX
typedef unsigned char yytype_uint8;
#else
typedef short yytype_uint8;
#endif

#if defined __UINT_LEAST16_MAX__ && __UINT_LEAST16_MAX__ <= __INT_MAX__
typedef __UINT_LEAST16_TYPE__ yytype_uint16;
#elif (!defined __UINT_LEAST16_MAX__ && defined YY_STDINT_H \
       && UINT_LEAST16_MAX <= INT_MAX)
typedef uint_least16_t yytype_uint16;
#elif !defined __UINT_LEAST16_MAX__ && USHRT_MAX <= INT_MAX
typedef unsigned short yytype_uint16;
#else
typedef int yytype_uint16;
#endif

#ifndef YYPTRDIFF_T
# if defined __PTRDIFF_TYPE__ && defined __PTRDIFF_MAX__
#  define YYPTRDIFF_T __PTRDIFF_TYPE__
#  define YYPTRDIFF_MAXIMUM __PTRDIFF_MAX__
# elif defined PTRDIFF_MAX
#  ifndef ptrdiff_t
#   include <stddef.h> /* INFRINGES ON USER NAME SPACE */
#  endif
#  define YYPTRDIFF_T ptrdiff_t
#  define YYPTRDIFF_MAXIMUM PTRDIFF_MAX
# else
#  define YYPTRDIFF_T long
#  define YYPTRDIFF_MAXIMUM LONG_MAX
# endif
#endif

#ifndef YYSIZE_T
# ifdef __SIZE_TYPE__
#  define YYSIZE_T __SIZE_TYPE__
# elif defined size_t
#  define YYSIZE_T size_t
# elif defined __STDC_VERSION__ && 199901 <= __STDC_VERSION__
#  include <stddef.h> /* INFRINGES ON USER NAME SPACE */
#  define YYSIZE_T size_t
# else
#  define YYSIZE_T unsigned
# endif
#endif

#define YYSIZE_MAXIMUM                                  \
  YY_CAST (YYPTRDIFF_T,                                 \
           (YYPTRDIFF_MAXIMUM < YY_CAST (YYSIZE_T, -1)  \
            ? YYPTRDIFF_MAXIMUM                         \
            : YY_CAST (YYSIZE_T, -1)))

#define YYSIZEOF(X) YY_CAST (YYPTRDIFF_T, sizeof (X))


/* Stored state numbers (used for stacks). */
typedef yytype_int8 yy_state_t;

/* State numbers in computations.  */
typedef int yy_state_fast_t;

#ifndef YY_
# if defined YYENABLE_NLS && YYENABLE_NLS
#  if ENABLE_NLS
#   include <libintl.h> /* INFRINGES ON USER NAME SPACE */
#   define YY_(Msgid) dgettext ("bison-runtime", Msgid)
#  endif
# endif
# ifndef YY_
#  define YY_(Msgid) Msgid
# endif
#endif


#ifndef YY_ATTRIBUTE_PURE
# if defined __GNUC__ && 2 < __GNUC__ + (96 <= __GNUC_MINOR__)
#  define YY_ATTRIBUTE_PURE __attribute__ ((__pure__))
# else
#  define YY_ATTRIBUTE_PURE
# endif
#endif

#ifndef YY_ATTRIBUTE_UNUSED
# if defined __GNUC__ && 2 < __GNUC__ + (7 <= __GNUC_MINOR__)
#  define YY_ATTRIBUTE_UNUSED __attribute__ ((__unused__))
# else
#  define YY_ATTRIBUTE_UNUSED
# endif
#endif

/* Suppress unused-variable warnings by "using" E.  */
#if ! defined lint || defined __GNUC__
# define YY_USE(E) ((void) (E))
#else
# define YY_USE(E) /* empty */
#endif

/* Suppress an incorrect diagnostic about yylval being uninitialized.  */
#if defined __GNUC__ && ! defined __ICC && 406 <= __GNUC__ * 100 + __GNUC_MINOR__
# if __GNUC__ * 100 + __GNUC_MINOR__ < 407
#  define YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN                           \
    _Pragma ("GCC diagnostic push")                                     \
    _Pragma ("GCC diagnostic ignored \"-Wuninitialized\"")
# else
#  define YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN                           \
    _Pragma ("GCC diagnostic push")                                     \
    _Pragma ("GCC diagnostic ignored \"-Wuninitialized\"")              \
    _Pragma ("GCC diagnostic ignored \"-Wmaybe-uninitialized\"")
# endif
# define YY_IGNORE_MAYBE_UNINITIALIZED_END      \
    _Pragma ("GCC diagnostic pop")
#else
# define YY_INITIAL_VALUE(Value) Value
#endif
#ifndef YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
# define YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
# define YY_IGNORE_MAYBE_UNINITIALIZED_END
#endif
#ifndef YY_INITIAL_VALUE
# define YY_INITIAL_VALUE(Value) /* Nothing. */
#endif

#if defined __cplusplus && defined __GNUC__ && ! defined __ICC && 6 <= __GNUC__
# define YY_IGNORE_USELESS_CAST_BEGIN                          \
    _Pragma ("GCC diagnostic push")                            \
    _Pragma ("GCC diagnostic ignored \"-Wuseless-cast\"")
# define YY_IGNORE_USELESS_CAST_END            \
    _Pragma ("GCC diagnostic pop")
#endif
#ifndef YY_IGNORE_USELESS_CAST_BEGIN
# define YY_IGNORE_USELESS_CAST_BEGIN
# define YY_IGNORE_USELESS_CAST_END
#endif


#define YY_ASSERT(E) ((void) (0 && (E)))

#if 1

/* The parser invokes alloca or malloc; define the necessary symbols.  */

# ifdef YYSTACK_USE_ALLOCA
#  if YYSTACK_USE_ALLOCA
#   ifdef __GNUC__
#    define YYSTACK_ALLOC __builtin_alloca
#   elif defined __BUILTIN_VA_ARG_INCR
#    include <alloca.h> /* INFRINGES ON USER NAME SPACE */
#   elif defined _AIX
#    define YYSTACK_ALLOC __alloca
#   elif defined _MSC_VER
#    include <malloc.h> /* INFRINGES ON USER NAME SPACE */
#    define alloca _alloca
#   else
#    define YYSTACK_ALLOC alloca
#    if ! defined _ALLOCA_H && ! defined EXIT_SUCCESS
#     include <stdlib.h> /* INFRINGES ON USER NAME SPACE */
      /* Use EXIT_SUCCESS as a witness for stdlib.h.  */
#     ifndef EXIT_SUCCESS
#      define EXIT_SUCCESS 0
#     endif
#    endif
#   endif
#  endif
# endif

# ifdef YYSTACK_ALLOC
   /* Pacify GCC's 'empty if-body' warning.  */
#  define YYSTACK_FREE(Ptr) do { /* empty */; } while (0)
#  ifndef YYSTACK_ALLOC_MAXIMUM
    /* The OS might guarantee only one guard page at the bottom of the stack,
       and a page size can be as small as 4096 bytes.  So we cannot safely
       invoke alloca (N) if N exceeds 4096.  Use a slightly smaller number
       to allow for a few compiler-allocated temporary stack slots.  */
#   define YYSTACK_ALLOC_MAXIMUM 4032 /* reasonable circa 2006 */
#  endif
# else
#  define YYSTACK_ALLOC YYMALLOC
#  define YYSTACK_FREE YYFREE
#  ifndef YYSTACK_ALLOC_MAXIMUM
#   define YYSTACK_ALLOC_MAXIMUM YYSIZE_MAXIMUM
#  endif
#  if (defined __cplusplus && ! defined EXIT_SUCCESS \
       && ! ((defined YYMALLOC || defined malloc) \
             && (defined YYFREE || defined free)))
#   include <stdlib.h> /* INFRINGES ON USER NAME SPACE */
#   ifndef EXIT_SUCCESS
#    define EXIT_SUCCESS 0
#   endif
#  endif
#  ifndef YYMALLOC
#   define YYMALLOC malloc
#   if ! defined malloc && ! defined EXIT_SUCCESS
void *malloc (YYSIZE_T); /* INFRINGES ON USER NAME SPACE */
#   endif
#  endif
#  ifndef YYFREE
#   define YYFREE free
#   if ! defined free && ! defined EXIT_SUCCESS
void free (void *); /* INFRINGES ON USER NAME SPACE */
#   endif
#  endif
# endif
#endif /* 1 */

#if (! defined yyoverflow \
     && (! defined __cplusplus \
         || (defined YYSTYPE_IS_TRIVIAL && YYSTYPE_IS_TRIVIAL)))

/* A type that is properly aligned for any stack member.  */
union yyalloc
{
  yy_state_t yyss_alloc;
  YYSTYPE yyvs_alloc;
};

/* The size of the maximum gap between one aligned stack and the next.  */
# define YYSTACK_GAP_MAXIMUM (YYSIZEOF (union yyalloc) - 1)

/* The size of an array large to enough to hold all stacks, each with
   N elements.  */
# define YYSTACK_BYTES(N) \
     ((N) * (YYSIZEOF (yy_state_t) + YYSIZEOF (YYSTYPE)) \
      + YYSTACK_GAP_MAXIMUM)

# define YYCOPY_NEEDED 1

/* Relocate STACK from its old location to the new one.  The
   local variables YYSIZE and YYSTACKSIZE give the old and new number of
   elements in the stack, and YYPTR gives the new location of the
   stack.  Advance YYPTR to a properly aligned location for the next
   stack.  */
# define YYSTACK_RELOCATE(Stack_alloc, Stack)                           \
    do                                                                  \
      {                                                                 \
        YYPTRDIFF_T yynewbytes;                                         \
        YYCOPY (&yyptr->Stack_alloc, Stack, yysize);                    \
        Stack = &yyptr->Stack_alloc;                                    \
        yynewbytes = yystacksize * YYSIZEOF (*Stack) + YYSTACK_GAP_MAXIMUM; \
        yyptr += yynewbytes / YYSIZEOF (*yyptr);                        \
      }                                                                 \
    while (0)

#endif

#if defined YYCOPY_NEEDED && YYCOPY_NEEDED
/* Copy COUNT objects from SRC to DST.  The source and destination do
   not overlap.  */
# ifndef YYCOPY
#  if defined __GNUC__ && 1 < __GNUC__
#   define YYCOPY(Dst, Src, Count) \
      __builtin_memcpy (Dst, Src, YY_CAST (YYSIZE_T, (Count)) * sizeof (*(Src)))
#  else
#   define YYCOPY(Dst, Src, Count)              \
      do                                        \
        {                                       \
          YYPTRDIFF_T yyi;                      \
          for (yyi = 0; yyi < (Count); yyi++)   \
            (Dst)[yyi] = (Src)[yyi];            \
        }                                       \
      while (0)
#  endif
# endif
#endif /* !YYCOPY_NEEDED */

/* YYFINAL -- State number of the termination state.  */
#define YYFINAL  3
/* YYLAST -- Last index in YYTABLE.  */
#define YYLAST   91

/* YYNTOKENS -- Number of terminals.  */
#define YYNTOKENS  39
/* YYNNTS -- Number of nonterminals.  */
#define YYNNTS  22
/* YYNRULES -- Number of rules.  */
#define YYNRULES  53
/* YYNSTATES -- Number of states.  */
#define YYNSTATES  94

/* YYMAXUTOK -- Last valid token kind.  */
#define YYMAXUTOK   293


/* YYTRANSLATE(TOKEN-NUM) -- Symbol number corresponding to TOKEN-NUM
   as returned by yylex, with out-of-bounds checking.  */
#define YYTRANSLATE(YYX)                                \
  (0 <= (YYX) && (YYX) <= YYMAXUTOK                     \
   ? YY_CAST (yysymbol_kind_t, yytranslate[YYX])        \
   : YYSYMBOL_YYUNDEF)

/* YYTRANSLATE[TOKEN-NUM] -- Symbol number corresponding to TOKEN-NUM
   as returned by yylex.  */
static const yytype_int8 yytranslate[] =
{
       0,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     2,     2,     2,     2,
       2,     2,     2,     2,     2,     2,     1,     2,     3,     4,
       5,     6,     7,     8,     9,    10,    11,    12,    13,    14,
      15,    16,    17,    18,    19,    20,    21,    22,    23,    24,
      25,    26,    27,    28,    29,    30,    31,    32,    33,    34,
      35,    36,    37,    38
};

#if YYDEBUG
/* YYRLINE[YYN] -- Source line where rule number YYN was defined.  */
static const yytype_int16 yyrline[] =
{
       0,   195,   195,   202,   203,   207,   208,   209,   210,   211,
     212,   217,   216,   233,   234,   235,   236,   240,   257,   263,
     268,   276,   287,   299,   298,   312,   315,   322,   326,   333,
     337,   344,   351,   355,   362,   369,   376,   383,   387,   394,
     401,   405,   412,   419,   423,   435,   447,   451,   460,   467,
     474,   481,   488,   495
};
#endif

/** Accessing symbol of state STATE.  */
#define YY_ACCESSING_SYMBOL(State) YY_CAST (yysymbol_kind_t, yystos[State])

#if 1
/* The user-facing name of the symbol whose (internal) number is
   YYSYMBOL.  No bounds checking.  */
static const char *yysymbol_name (yysymbol_kind_t yysymbol) YY_ATTRIBUTE_UNUSED;

/* YYTNAME[SYMBOL-NUM] -- String name of the symbol SYMBOL-NUM.
   First, the terminals, then, starting at YYNTOKENS, nonterminals.  */
static const char *const yytname[] =
{
  "\"end of file\"", "error", "\"invalid token\"", "INT", "FLOAT", "BOOL",
  "STRING", "IF", "ELSE", "WHILE", "PRINT", "ENDL", "TRUE", "FALSE", "EQ",
  "NE", "GT", "LT", "GE", "LE", "AND", "OR", "PLUS", "MINUS", "MULT",
  "DIV", "NOT", "ASSIGN", "SEMICOLON", "COMMA", "LPAREN", "RPAREN",
  "LBRACE", "RBRACE", "ID", "STRING_LITERAL", "INT_LITERAL",
  "FLOAT_LITERAL", "INVALID_TOKEN", "$accept", "Program", "StatementList",
  "Statement", "Declaration", "$@1", "Type", "Assignment",
  "PrintStatement", "IfStatement", "WhileStatement", "Block", "$@2",
  "Expression", "LogicalOr", "LogicalAnd", "Equality", "Relational",
  "Additive", "Multiplicative", "Unary", "Primary", YY_NULLPTR
};

static const char *
yysymbol_name (yysymbol_kind_t yysymbol)
{
  return yytname[yysymbol];
}
#endif

#define YYPACT_NINF (-53)

#define yypact_value_is_default(Yyn) \
  ((Yyn) == YYPACT_NINF)

#define YYTABLE_NINF (-1)

#define yytable_value_is_error(Yyn) \
  0

/* YYPACT[STATE-NUM] -- Index in YYTABLE of the portion describing
   STATE-NUM.  */
static const yytype_int8 yypact[] =
{
     -53,     8,    21,   -53,   -53,   -53,   -53,   -53,   -16,    -9,
      -1,   -53,    11,   -53,   -53,    22,   -53,   -53,   -53,   -53,
     -53,    46,    46,    31,   -53,    46,   -53,   -53,   -53,    46,
      46,    46,   -53,   -53,   -53,   -53,    29,    43,    50,    -8,
      -6,    14,    24,   -53,   -53,    40,    42,    44,    13,    49,
      47,   -53,   -53,    48,    52,    46,    46,    46,    46,    46,
      46,    46,    46,    46,    46,    46,    46,    52,    57,    58,
     -53,   -53,    46,   -53,    70,    50,    -8,    -6,    -6,    14,
      14,    14,    14,    24,    24,   -53,   -53,   -53,   -53,   -53,
      59,    52,   -53,   -53
};

/* YYDEFACT[STATE-NUM] -- Default reduction number in state STATE-NUM.
   Performed when YYTABLE does not specify something else to do.  Zero
   means the default is an error.  */
static const yytype_int8 yydefact[] =
{
       3,     0,     2,     1,    13,    14,    15,    16,     0,     0,
       0,    23,     0,     4,     5,     0,     6,     7,     8,     9,
      10,     0,     0,     0,     3,     0,    11,    51,    52,     0,
       0,     0,    47,    50,    48,    49,     0,    25,    27,    29,
      32,    37,    40,    43,    46,     0,     0,     0,     0,     0,
       0,    44,    45,     0,     0,     0,     0,     0,     0,     0,
       0,     0,     0,     0,     0,     0,     0,     0,     0,     0,
      24,    17,     0,    53,    20,    26,    28,    30,    31,    35,
      33,    36,    34,    38,    39,    41,    42,    22,    19,    18,
       0,     0,    12,    21
};

/* YYPGOTO[NTERM-NUM].  */
static const yytype_int8 yypgoto[] =
{
     -53,   -53,    64,   -53,   -53,   -53,   -53,   -53,   -53,   -53,
     -53,   -52,   -53,   -22,   -53,    34,    35,     5,   -27,   -12,
     -25,   -53
};

/* YYDEFGOTO[NTERM-NUM].  */
static const yytype_int8 yydefgoto[] =
{
       0,     1,     2,    13,    14,    50,    15,    16,    17,    18,
      19,    20,    24,    36,    37,    38,    39,    40,    41,    42,
      43,    44
};

/* YYTABLE[YYPACT[STATE-NUM]] -- What to do in state STATE-NUM.  If
   positive, shift that token.  If negative, reduce the rule whose
   number is the opposite.  If YYTABLE_NINF, syntax error.  */
static const yytype_int8 yytable[] =
{
      45,    47,    74,    49,    51,    52,    57,    58,     3,    53,
      59,    60,    61,    62,    21,    87,     4,     5,     6,     7,
       8,    22,     9,    10,     4,     5,     6,     7,     8,    23,
       9,    10,    79,    80,    81,    82,    63,    64,    25,    93,
      85,    86,    46,    27,    28,    11,    70,    12,    65,    66,
      90,    83,    84,    11,    29,    12,    26,    30,    27,    28,
      54,    31,    77,    78,    55,    32,    33,    34,    35,    29,
      56,    67,    30,    68,    72,    69,    31,    71,    91,    73,
      32,    33,    34,    35,    11,    88,    89,    92,    48,    75,
       0,    76
};

static const yytype_int8 yycheck[] =
{
      22,    23,    54,    25,    29,    30,    14,    15,     0,    31,
      16,    17,    18,    19,    30,    67,     3,     4,     5,     6,
       7,    30,     9,    10,     3,     4,     5,     6,     7,    30,
       9,    10,    59,    60,    61,    62,    22,    23,    27,    91,
      65,    66,    11,    12,    13,    32,    33,    34,    24,    25,
      72,    63,    64,    32,    23,    34,    34,    26,    12,    13,
      31,    30,    57,    58,    21,    34,    35,    36,    37,    23,
      20,    31,    26,    31,    27,    31,    30,    28,     8,    31,
      34,    35,    36,    37,    32,    28,    28,    28,    24,    55,
      -1,    56
};

/* YYSTOS[STATE-NUM] -- The symbol kind of the accessing symbol of
   state STATE-NUM.  */
static const yytype_int8 yystos[] =
{
       0,    40,    41,     0,     3,     4,     5,     6,     7,     9,
      10,    32,    34,    42,    43,    45,    46,    47,    48,    49,
      50,    30,    30,    30,    51,    27,    34,    12,    13,    23,
      26,    30,    34,    35,    36,    37,    52,    53,    54,    55,
      56,    57,    58,    59,    60,    52,    11,    52,    41,    52,
      44,    59,    59,    52,    31,    21,    20,    14,    15,    16,
      17,    18,    19,    22,    23,    24,    25,    31,    31,    31,
      33,    28,    27,    31,    50,    54,    55,    56,    56,    57,
      57,    57,    57,    58,    58,    59,    59,    50,    28,    28,
      52,     8,    28,    50
};

/* YYR1[RULE-NUM] -- Symbol kind of the left-hand side of rule RULE-NUM.  */
static const yytype_int8 yyr1[] =
{
       0,    39,    40,    41,    41,    42,    42,    42,    42,    42,
      42,    44,    43,    45,    45,    45,    45,    46,    47,    47,
      48,    48,    49,    51,    50,    52,    53,    53,    54,    54,
      55,    55,    55,    56,    56,    56,    56,    56,    57,    57,
      57,    58,    58,    58,    59,    59,    59,    60,    60,    60,
      60,    60,    60,    60
};

/* YYR2[RULE-NUM] -- Number of symbols on the right-hand side of rule RULE-NUM.  */
static const yytype_int8 yyr2[] =
{
       0,     2,     1,     0,     2,     1,     1,     1,     1,     1,
       1,     0,     6,     1,     1,     1,     1,     4,     5,     5,
       5,     7,     5,     0,     4,     1,     3,     1,     3,     1,
       3,     3,     1,     3,     3,     3,     3,     1,     3,     3,
       1,     3,     3,     1,     2,     2,     1,     1,     1,     1,
       1,     1,     1,     3
};


enum { YYENOMEM = -2 };

#define yyerrok         (yyerrstatus = 0)
#define yyclearin       (yychar = YYEMPTY)

#define YYACCEPT        goto yyacceptlab
#define YYABORT         goto yyabortlab
#define YYERROR         goto yyerrorlab
#define YYNOMEM         goto yyexhaustedlab


#define YYRECOVERING()  (!!yyerrstatus)

#define YYBACKUP(Token, Value)                                    \
  do                                                              \
    if (yychar == YYEMPTY)                                        \
      {                                                           \
        yychar = (Token);                                         \
        yylval = (Value);                                         \
        YYPOPSTACK (yylen);                                       \
        yystate = *yyssp;                                         \
        goto yybackup;                                            \
      }                                                           \
    else                                                          \
      {                                                           \
        yyerror (YY_("syntax error: cannot back up")); \
        YYERROR;                                                  \
      }                                                           \
  while (0)

/* Backward compatibility with an undocumented macro.
   Use YYerror or YYUNDEF. */
#define YYERRCODE YYUNDEF


/* Enable debugging if requested.  */
#if YYDEBUG

# ifndef YYFPRINTF
#  include <stdio.h> /* INFRINGES ON USER NAME SPACE */
#  define YYFPRINTF fprintf
# endif

# define YYDPRINTF(Args)                        \
do {                                            \
  if (yydebug)                                  \
    YYFPRINTF Args;                             \
} while (0)




# define YY_SYMBOL_PRINT(Title, Kind, Value, Location)                    \
do {                                                                      \
  if (yydebug)                                                            \
    {                                                                     \
      YYFPRINTF (stderr, "%s ", Title);                                   \
      yy_symbol_print (stderr,                                            \
                  Kind, Value); \
      YYFPRINTF (stderr, "\n");                                           \
    }                                                                     \
} while (0)


/*-----------------------------------.
| Print this symbol's value on YYO.  |
`-----------------------------------*/

static void
yy_symbol_value_print (FILE *yyo,
                       yysymbol_kind_t yykind, YYSTYPE const * const yyvaluep)
{
  FILE *yyoutput = yyo;
  YY_USE (yyoutput);
  if (!yyvaluep)
    return;
  YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
  YY_USE (yykind);
  YY_IGNORE_MAYBE_UNINITIALIZED_END
}


/*---------------------------.
| Print this symbol on YYO.  |
`---------------------------*/

static void
yy_symbol_print (FILE *yyo,
                 yysymbol_kind_t yykind, YYSTYPE const * const yyvaluep)
{
  YYFPRINTF (yyo, "%s %s (",
             yykind < YYNTOKENS ? "token" : "nterm", yysymbol_name (yykind));

  yy_symbol_value_print (yyo, yykind, yyvaluep);
  YYFPRINTF (yyo, ")");
}

/*------------------------------------------------------------------.
| yy_stack_print -- Print the state stack from its BOTTOM up to its |
| TOP (included).                                                   |
`------------------------------------------------------------------*/

static void
yy_stack_print (yy_state_t *yybottom, yy_state_t *yytop)
{
  YYFPRINTF (stderr, "Stack now");
  for (; yybottom <= yytop; yybottom++)
    {
      int yybot = *yybottom;
      YYFPRINTF (stderr, " %d", yybot);
    }
  YYFPRINTF (stderr, "\n");
}

# define YY_STACK_PRINT(Bottom, Top)                            \
do {                                                            \
  if (yydebug)                                                  \
    yy_stack_print ((Bottom), (Top));                           \
} while (0)


/*------------------------------------------------.
| Report that the YYRULE is going to be reduced.  |
`------------------------------------------------*/

static void
yy_reduce_print (yy_state_t *yyssp, YYSTYPE *yyvsp,
                 int yyrule)
{
  int yylno = yyrline[yyrule];
  int yynrhs = yyr2[yyrule];
  int yyi;
  YYFPRINTF (stderr, "Reducing stack by rule %d (line %d):\n",
             yyrule - 1, yylno);
  /* The symbols being reduced.  */
  for (yyi = 0; yyi < yynrhs; yyi++)
    {
      YYFPRINTF (stderr, "   $%d = ", yyi + 1);
      yy_symbol_print (stderr,
                       YY_ACCESSING_SYMBOL (+yyssp[yyi + 1 - yynrhs]),
                       &yyvsp[(yyi + 1) - (yynrhs)]);
      YYFPRINTF (stderr, "\n");
    }
}

# define YY_REDUCE_PRINT(Rule)          \
do {                                    \
  if (yydebug)                          \
    yy_reduce_print (yyssp, yyvsp, Rule); \
} while (0)

/* Nonzero means print parse trace.  It is left uninitialized so that
   multiple parsers can coexist.  */
int yydebug;
#else /* !YYDEBUG */
# define YYDPRINTF(Args) ((void) 0)
# define YY_SYMBOL_PRINT(Title, Kind, Value, Location)
# define YY_STACK_PRINT(Bottom, Top)
# define YY_REDUCE_PRINT(Rule)
#endif /* !YYDEBUG */


/* YYINITDEPTH -- initial size of the parser's stacks.  */
#ifndef YYINITDEPTH
# define YYINITDEPTH 200
#endif

/* YYMAXDEPTH -- maximum size the stacks can grow to (effective only
   if the built-in stack extension method is used).

   Do not make this value too large; the results are undefined if
   YYSTACK_ALLOC_MAXIMUM < YYSTACK_BYTES (YYMAXDEPTH)
   evaluated with infinite-precision integer arithmetic.  */

#ifndef YYMAXDEPTH
# define YYMAXDEPTH 10000
#endif


/* Context of a parse error.  */
typedef struct
{
  yy_state_t *yyssp;
  yysymbol_kind_t yytoken;
} yypcontext_t;

/* Put in YYARG at most YYARGN of the expected tokens given the
   current YYCTX, and return the number of tokens stored in YYARG.  If
   YYARG is null, return the number of expected tokens (guaranteed to
   be less than YYNTOKENS).  Return YYENOMEM on memory exhaustion.
   Return 0 if there are more than YYARGN expected tokens, yet fill
   YYARG up to YYARGN. */
static int
yypcontext_expected_tokens (const yypcontext_t *yyctx,
                            yysymbol_kind_t yyarg[], int yyargn)
{
  /* Actual size of YYARG. */
  int yycount = 0;
  int yyn = yypact[+*yyctx->yyssp];
  if (!yypact_value_is_default (yyn))
    {
      /* Start YYX at -YYN if negative to avoid negative indexes in
         YYCHECK.  In other words, skip the first -YYN actions for
         this state because they are default actions.  */
      int yyxbegin = yyn < 0 ? -yyn : 0;
      /* Stay within bounds of both yycheck and yytname.  */
      int yychecklim = YYLAST - yyn + 1;
      int yyxend = yychecklim < YYNTOKENS ? yychecklim : YYNTOKENS;
      int yyx;
      for (yyx = yyxbegin; yyx < yyxend; ++yyx)
        if (yycheck[yyx + yyn] == yyx && yyx != YYSYMBOL_YYerror
            && !yytable_value_is_error (yytable[yyx + yyn]))
          {
            if (!yyarg)
              ++yycount;
            else if (yycount == yyargn)
              return 0;
            else
              yyarg[yycount++] = YY_CAST (yysymbol_kind_t, yyx);
          }
    }
  if (yyarg && yycount == 0 && 0 < yyargn)
    yyarg[0] = YYSYMBOL_YYEMPTY;
  return yycount;
}




#ifndef yystrlen
# if defined __GLIBC__ && defined _STRING_H
#  define yystrlen(S) (YY_CAST (YYPTRDIFF_T, strlen (S)))
# else
/* Return the length of YYSTR.  */
static YYPTRDIFF_T
yystrlen (const char *yystr)
{
  YYPTRDIFF_T yylen;
  for (yylen = 0; yystr[yylen]; yylen++)
    continue;
  return yylen;
}
# endif
#endif

#ifndef yystpcpy
# if defined __GLIBC__ && defined _STRING_H && defined _GNU_SOURCE
#  define yystpcpy stpcpy
# else
/* Copy YYSRC to YYDEST, returning the address of the terminating '\0' in
   YYDEST.  */
static char *
yystpcpy (char *yydest, const char *yysrc)
{
  char *yyd = yydest;
  const char *yys = yysrc;

  while ((*yyd++ = *yys++) != '\0')
    continue;

  return yyd - 1;
}
# endif
#endif

#ifndef yytnamerr
/* Copy to YYRES the contents of YYSTR after stripping away unnecessary
   quotes and backslashes, so that it's suitable for yyerror.  The
   heuristic is that double-quoting is unnecessary unless the string
   contains an apostrophe, a comma, or backslash (other than
   backslash-backslash).  YYSTR is taken from yytname.  If YYRES is
   null, do not copy; instead, return the length of what the result
   would have been.  */
static YYPTRDIFF_T
yytnamerr (char *yyres, const char *yystr)
{
  if (*yystr == '"')
    {
      YYPTRDIFF_T yyn = 0;
      char const *yyp = yystr;
      for (;;)
        switch (*++yyp)
          {
          case '\'':
          case ',':
            goto do_not_strip_quotes;

          case '\\':
            if (*++yyp != '\\')
              goto do_not_strip_quotes;
            else
              goto append;

          append:
          default:
            if (yyres)
              yyres[yyn] = *yyp;
            yyn++;
            break;

          case '"':
            if (yyres)
              yyres[yyn] = '\0';
            return yyn;
          }
    do_not_strip_quotes: ;
    }

  if (yyres)
    return yystpcpy (yyres, yystr) - yyres;
  else
    return yystrlen (yystr);
}
#endif


static int
yy_syntax_error_arguments (const yypcontext_t *yyctx,
                           yysymbol_kind_t yyarg[], int yyargn)
{
  /* Actual size of YYARG. */
  int yycount = 0;
  /* There are many possibilities here to consider:
     - If this state is a consistent state with a default action, then
       the only way this function was invoked is if the default action
       is an error action.  In that case, don't check for expected
       tokens because there are none.
     - The only way there can be no lookahead present (in yychar) is if
       this state is a consistent state with a default action.  Thus,
       detecting the absence of a lookahead is sufficient to determine
       that there is no unexpected or expected token to report.  In that
       case, just report a simple "syntax error".
     - Don't assume there isn't a lookahead just because this state is a
       consistent state with a default action.  There might have been a
       previous inconsistent state, consistent state with a non-default
       action, or user semantic action that manipulated yychar.
     - Of course, the expected token list depends on states to have
       correct lookahead information, and it depends on the parser not
       to perform extra reductions after fetching a lookahead from the
       scanner and before detecting a syntax error.  Thus, state merging
       (from LALR or IELR) and default reductions corrupt the expected
       token list.  However, the list is correct for canonical LR with
       one exception: it will still contain any token that will not be
       accepted due to an error action in a later state.
  */
  if (yyctx->yytoken != YYSYMBOL_YYEMPTY)
    {
      int yyn;
      if (yyarg)
        yyarg[yycount] = yyctx->yytoken;
      ++yycount;
      yyn = yypcontext_expected_tokens (yyctx,
                                        yyarg ? yyarg + 1 : yyarg, yyargn - 1);
      if (yyn == YYENOMEM)
        return YYENOMEM;
      else
        yycount += yyn;
    }
  return yycount;
}

/* Copy into *YYMSG, which is of size *YYMSG_ALLOC, an error message
   about the unexpected token YYTOKEN for the state stack whose top is
   YYSSP.

   Return 0 if *YYMSG was successfully written.  Return -1 if *YYMSG is
   not large enough to hold the message.  In that case, also set
   *YYMSG_ALLOC to the required number of bytes.  Return YYENOMEM if the
   required number of bytes is too large to store.  */
static int
yysyntax_error (YYPTRDIFF_T *yymsg_alloc, char **yymsg,
                const yypcontext_t *yyctx)
{
  enum { YYARGS_MAX = 5 };
  /* Internationalized format string. */
  const char *yyformat = YY_NULLPTR;
  /* Arguments of yyformat: reported tokens (one for the "unexpected",
     one per "expected"). */
  yysymbol_kind_t yyarg[YYARGS_MAX];
  /* Cumulated lengths of YYARG.  */
  YYPTRDIFF_T yysize = 0;

  /* Actual size of YYARG. */
  int yycount = yy_syntax_error_arguments (yyctx, yyarg, YYARGS_MAX);
  if (yycount == YYENOMEM)
    return YYENOMEM;

  switch (yycount)
    {
#define YYCASE_(N, S)                       \
      case N:                               \
        yyformat = S;                       \
        break
    default: /* Avoid compiler warnings. */
      YYCASE_(0, YY_("syntax error"));
      YYCASE_(1, YY_("syntax error, unexpected %s"));
      YYCASE_(2, YY_("syntax error, unexpected %s, expecting %s"));
      YYCASE_(3, YY_("syntax error, unexpected %s, expecting %s or %s"));
      YYCASE_(4, YY_("syntax error, unexpected %s, expecting %s or %s or %s"));
      YYCASE_(5, YY_("syntax error, unexpected %s, expecting %s or %s or %s or %s"));
#undef YYCASE_
    }

  /* Compute error message size.  Don't count the "%s"s, but reserve
     room for the terminator.  */
  yysize = yystrlen (yyformat) - 2 * yycount + 1;
  {
    int yyi;
    for (yyi = 0; yyi < yycount; ++yyi)
      {
        YYPTRDIFF_T yysize1
          = yysize + yytnamerr (YY_NULLPTR, yytname[yyarg[yyi]]);
        if (yysize <= yysize1 && yysize1 <= YYSTACK_ALLOC_MAXIMUM)
          yysize = yysize1;
        else
          return YYENOMEM;
      }
  }

  if (*yymsg_alloc < yysize)
    {
      *yymsg_alloc = 2 * yysize;
      if (! (yysize <= *yymsg_alloc
             && *yymsg_alloc <= YYSTACK_ALLOC_MAXIMUM))
        *yymsg_alloc = YYSTACK_ALLOC_MAXIMUM;
      return -1;
    }

  /* Avoid sprintf, as that infringes on the user's name space.
     Don't have undefined behavior even if the translation
     produced a string with the wrong number of "%s"s.  */
  {
    char *yyp = *yymsg;
    int yyi = 0;
    while ((*yyp = *yyformat) != '\0')
      if (*yyp == '%' && yyformat[1] == 's' && yyi < yycount)
        {
          yyp += yytnamerr (yyp, yytname[yyarg[yyi++]]);
          yyformat += 2;
        }
      else
        {
          ++yyp;
          ++yyformat;
        }
  }
  return 0;
}


/*-----------------------------------------------.
| Release the memory associated to this symbol.  |
`-----------------------------------------------*/

static void
yydestruct (const char *yymsg,
            yysymbol_kind_t yykind, YYSTYPE *yyvaluep)
{
  YY_USE (yyvaluep);
  if (!yymsg)
    yymsg = "Deleting";
  YY_SYMBOL_PRINT (yymsg, yykind, yyvaluep, yylocationp);

  YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
  YY_USE (yykind);
  YY_IGNORE_MAYBE_UNINITIALIZED_END
}


/* Lookahead token kind.  */
int yychar;

/* The semantic value of the lookahead symbol.  */
YYSTYPE yylval;
/* Number of syntax errors so far.  */
int yynerrs;




/*----------.
| yyparse.  |
`----------*/

int
yyparse (void)
{
    yy_state_fast_t yystate = 0;
    /* Number of tokens to shift before error messages enabled.  */
    int yyerrstatus = 0;

    /* Refer to the stacks through separate pointers, to allow yyoverflow
       to reallocate them elsewhere.  */

    /* Their size.  */
    YYPTRDIFF_T yystacksize = YYINITDEPTH;

    /* The state stack: array, bottom, top.  */
    yy_state_t yyssa[YYINITDEPTH];
    yy_state_t *yyss = yyssa;
    yy_state_t *yyssp = yyss;

    /* The semantic value stack: array, bottom, top.  */
    YYSTYPE yyvsa[YYINITDEPTH];
    YYSTYPE *yyvs = yyvsa;
    YYSTYPE *yyvsp = yyvs;

  int yyn;
  /* The return value of yyparse.  */
  int yyresult;
  /* Lookahead symbol kind.  */
  yysymbol_kind_t yytoken = YYSYMBOL_YYEMPTY;
  /* The variables used to return semantic value and location from the
     action routines.  */
  YYSTYPE yyval;

  /* Buffer for error messages, and its allocated size.  */
  char yymsgbuf[128];
  char *yymsg = yymsgbuf;
  YYPTRDIFF_T yymsg_alloc = sizeof yymsgbuf;

#define YYPOPSTACK(N)   (yyvsp -= (N), yyssp -= (N))

  /* The number of symbols on the RHS of the reduced rule.
     Keep to zero when no symbol should be popped.  */
  int yylen = 0;

  YYDPRINTF ((stderr, "Starting parse\n"));

  yychar = YYEMPTY; /* Cause a token to be read.  */

  goto yysetstate;


/*------------------------------------------------------------.
| yynewstate -- push a new state, which is found in yystate.  |
`------------------------------------------------------------*/
yynewstate:
  /* In all cases, when you get here, the value and location stacks
     have just been pushed.  So pushing a state here evens the stacks.  */
  yyssp++;


/*--------------------------------------------------------------------.
| yysetstate -- set current state (the top of the stack) to yystate.  |
`--------------------------------------------------------------------*/
yysetstate:
  YYDPRINTF ((stderr, "Entering state %d\n", yystate));
  YY_ASSERT (0 <= yystate && yystate < YYNSTATES);
  YY_IGNORE_USELESS_CAST_BEGIN
  *yyssp = YY_CAST (yy_state_t, yystate);
  YY_IGNORE_USELESS_CAST_END
  YY_STACK_PRINT (yyss, yyssp);

  if (yyss + yystacksize - 1 <= yyssp)
#if !defined yyoverflow && !defined YYSTACK_RELOCATE
    YYNOMEM;
#else
    {
      /* Get the current used size of the three stacks, in elements.  */
      YYPTRDIFF_T yysize = yyssp - yyss + 1;

# if defined yyoverflow
      {
        /* Give user a chance to reallocate the stack.  Use copies of
           these so that the &'s don't force the real ones into
           memory.  */
        yy_state_t *yyss1 = yyss;
        YYSTYPE *yyvs1 = yyvs;

        /* Each stack pointer address is followed by the size of the
           data in use in that stack, in bytes.  This used to be a
           conditional around just the two extra args, but that might
           be undefined if yyoverflow is a macro.  */
        yyoverflow (YY_("memory exhausted"),
                    &yyss1, yysize * YYSIZEOF (*yyssp),
                    &yyvs1, yysize * YYSIZEOF (*yyvsp),
                    &yystacksize);
        yyss = yyss1;
        yyvs = yyvs1;
      }
# else /* defined YYSTACK_RELOCATE */
      /* Extend the stack our own way.  */
      if (YYMAXDEPTH <= yystacksize)
        YYNOMEM;
      yystacksize *= 2;
      if (YYMAXDEPTH < yystacksize)
        yystacksize = YYMAXDEPTH;

      {
        yy_state_t *yyss1 = yyss;
        union yyalloc *yyptr =
          YY_CAST (union yyalloc *,
                   YYSTACK_ALLOC (YY_CAST (YYSIZE_T, YYSTACK_BYTES (yystacksize))));
        if (! yyptr)
          YYNOMEM;
        YYSTACK_RELOCATE (yyss_alloc, yyss);
        YYSTACK_RELOCATE (yyvs_alloc, yyvs);
#  undef YYSTACK_RELOCATE
        if (yyss1 != yyssa)
          YYSTACK_FREE (yyss1);
      }
# endif

      yyssp = yyss + yysize - 1;
      yyvsp = yyvs + yysize - 1;

      YY_IGNORE_USELESS_CAST_BEGIN
      YYDPRINTF ((stderr, "Stack size increased to %ld\n",
                  YY_CAST (long, yystacksize)));
      YY_IGNORE_USELESS_CAST_END

      if (yyss + yystacksize - 1 <= yyssp)
        YYABORT;
    }
#endif /* !defined yyoverflow && !defined YYSTACK_RELOCATE */


  if (yystate == YYFINAL)
    YYACCEPT;

  goto yybackup;


/*-----------.
| yybackup.  |
`-----------*/
yybackup:
  /* Do appropriate processing given the current state.  Read a
     lookahead token if we need one and don't already have one.  */

  /* First try to decide what to do without reference to lookahead token.  */
  yyn = yypact[yystate];
  if (yypact_value_is_default (yyn))
    goto yydefault;

  /* Not known => get a lookahead token if don't already have one.  */

  /* YYCHAR is either empty, or end-of-input, or a valid lookahead.  */
  if (yychar == YYEMPTY)
    {
      YYDPRINTF ((stderr, "Reading a token\n"));
      yychar = yylex ();
    }

  if (yychar <= YYEOF)
    {
      yychar = YYEOF;
      yytoken = YYSYMBOL_YYEOF;
      YYDPRINTF ((stderr, "Now at end of input.\n"));
    }
  else if (yychar == YYerror)
    {
      /* The scanner already issued an error message, process directly
         to error recovery.  But do not keep the error token as
         lookahead, it is too special and may lead us to an endless
         loop in error recovery. */
      yychar = YYUNDEF;
      yytoken = YYSYMBOL_YYerror;
      goto yyerrlab1;
    }
  else
    {
      yytoken = YYTRANSLATE (yychar);
      YY_SYMBOL_PRINT ("Next token is", yytoken, &yylval, &yylloc);
    }

  /* If the proper action on seeing token YYTOKEN is to reduce or to
     detect an error, take that action.  */
  yyn += yytoken;
  if (yyn < 0 || YYLAST < yyn || yycheck[yyn] != yytoken)
    goto yydefault;
  yyn = yytable[yyn];
  if (yyn <= 0)
    {
      if (yytable_value_is_error (yyn))
        goto yyerrlab;
      yyn = -yyn;
      goto yyreduce;
    }

  /* Count tokens shifted since error; after three, turn off error
     status.  */
  if (yyerrstatus)
    yyerrstatus--;

  /* Shift the lookahead token.  */
  YY_SYMBOL_PRINT ("Shifting", yytoken, &yylval, &yylloc);
  yystate = yyn;
  YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
  *++yyvsp = yylval;
  YY_IGNORE_MAYBE_UNINITIALIZED_END

  /* Discard the shifted token.  */
  yychar = YYEMPTY;
  goto yynewstate;


/*-----------------------------------------------------------.
| yydefault -- do the default action for the current state.  |
`-----------------------------------------------------------*/
yydefault:
  yyn = yydefact[yystate];
  if (yyn == 0)
    goto yyerrlab;
  goto yyreduce;


/*-----------------------------.
| yyreduce -- do a reduction.  |
`-----------------------------*/
yyreduce:
  /* yyn is the number of a rule to reduce with.  */
  yylen = yyr2[yyn];

  /* If YYLEN is nonzero, implement the default value of the action:
     '$$ = $1'.

     Otherwise, the following line sets YYVAL to garbage.
     This behavior is undocumented and Bison
     users should not rely upon it.  Assigning to YYVAL
     unconditionally makes the parser a bit smaller, and it avoids a
     GCC warning that YYVAL may be used uninitialized.  */
  yyval = yyvsp[1-yylen];


  YY_REDUCE_PRINT (yyn);
  switch (yyn)
    {
  case 2: /* Program: StatementList  */
#line 196 "parser.y"
    {
        if (roots_count < 64) all_roots[roots_count++] = (yyvsp[0].ptr);
    }
#line 1705 "y.tab.c"
    break;

  case 3: /* StatementList: %empty  */
#line 202 "parser.y"
                    { (yyval.ptr) = NULL; }
#line 1711 "y.tab.c"
    break;

  case 4: /* StatementList: StatementList Statement  */
#line 203 "parser.y"
                                    { (yyval.ptr) = append_node((yyvsp[-1].ptr), (yyvsp[0].ptr)); }
#line 1717 "y.tab.c"
    break;

  case 11: /* $@1: %empty  */
#line 217 "parser.y"
    {
        if (!addSymbol((yyvsp[0].string_value), (DataType)(yyvsp[-1].typ))) semantic_error = 1;
    }
#line 1725 "y.tab.c"
    break;

  case 12: /* Declaration: Type ID $@1 ASSIGN Expression SEMICOLON  */
#line 221 "parser.y"
    {
        Node *n;
        check_compat((yyvsp[-5].typ), type_of((yyvsp[-1].ptr)));
        n = new_node(K_DECL);
        n->type = (yyvsp[-5].typ);
        n->sval = (yyvsp[-4].string_value);
        n->a = (yyvsp[-1].ptr);
        (yyval.ptr) = n;
    }
#line 1739 "y.tab.c"
    break;

  case 13: /* Type: INT  */
#line 233 "parser.y"
             { (yyval.typ) = TYPE_INT; }
#line 1745 "y.tab.c"
    break;

  case 14: /* Type: FLOAT  */
#line 234 "parser.y"
             { (yyval.typ) = TYPE_FLOAT; }
#line 1751 "y.tab.c"
    break;

  case 15: /* Type: BOOL  */
#line 235 "parser.y"
             { (yyval.typ) = TYPE_BOOL; }
#line 1757 "y.tab.c"
    break;

  case 16: /* Type: STRING  */
#line 236 "parser.y"
             { (yyval.typ) = TYPE_STRING; }
#line 1763 "y.tab.c"
    break;

  case 17: /* Assignment: ID ASSIGN Expression SEMICOLON  */
#line 241 "parser.y"
    {
        Symbol *s = lookupSymbol((yyvsp[-3].string_value));
        Node *n;
        if (s == NULL) {
            error_undeclared((yyvsp[-3].string_value));
        } else {
            check_compat((int)s->type, type_of((yyvsp[-1].ptr)));
        }
        n = new_node(K_ASSIGN);
        n->sval = (yyvsp[-3].string_value);
        n->a = (yyvsp[-1].ptr);
        (yyval.ptr) = n;
    }
#line 1781 "y.tab.c"
    break;

  case 18: /* PrintStatement: PRINT LPAREN Expression RPAREN SEMICOLON  */
#line 258 "parser.y"
    {
        Node *n = new_node(K_PRINT);
        n->a = (yyvsp[-2].ptr);
        (yyval.ptr) = n;
    }
#line 1791 "y.tab.c"
    break;

  case 19: /* PrintStatement: PRINT LPAREN ENDL RPAREN SEMICOLON  */
#line 264 "parser.y"
    { (yyval.ptr) = new_node(K_PRINT); }
#line 1797 "y.tab.c"
    break;

  case 20: /* IfStatement: IF LPAREN Expression RPAREN Block  */
#line 269 "parser.y"
    {
        Node *n;
        check_condition(type_of((yyvsp[-2].ptr)), "if");
        n = new_node(K_IF);
        n->a = (yyvsp[-2].ptr); n->b = (yyvsp[0].ptr);
        (yyval.ptr) = n;
    }
#line 1809 "y.tab.c"
    break;

  case 21: /* IfStatement: IF LPAREN Expression RPAREN Block ELSE Block  */
#line 277 "parser.y"
    {
        Node *n;
        check_condition(type_of((yyvsp[-4].ptr)), "if");
        n = new_node(K_IF);
        n->a = (yyvsp[-4].ptr); n->b = (yyvsp[-2].ptr); n->c = (yyvsp[0].ptr);
        (yyval.ptr) = n;
    }
#line 1821 "y.tab.c"
    break;

  case 22: /* WhileStatement: WHILE LPAREN Expression RPAREN Block  */
#line 288 "parser.y"
    {
        Node *n;
        check_condition(type_of((yyvsp[-2].ptr)), "while");
        n = new_node(K_WHILE);
        n->a = (yyvsp[-2].ptr); n->b = (yyvsp[0].ptr);
        (yyval.ptr) = n;
    }
#line 1833 "y.tab.c"
    break;

  case 23: /* $@2: %empty  */
#line 299 "parser.y"
    {
        enterScope();
    }
#line 1841 "y.tab.c"
    break;

  case 24: /* Block: LBRACE $@2 StatementList RBRACE  */
#line 303 "parser.y"
    {
        Node *n;
        exitScope();
        n = new_node(K_BLOCK);
        n->a = (yyvsp[-1].ptr);
        (yyval.ptr) = n;
    }
#line 1853 "y.tab.c"
    break;

  case 25: /* Expression: LogicalOr  */
#line 312 "parser.y"
                      { (yyval.ptr) = (yyvsp[0].ptr); }
#line 1859 "y.tab.c"
    break;

  case 26: /* LogicalOr: LogicalOr OR LogicalAnd  */
#line 316 "parser.y"
    {
        Node *n = new_node(K_BINARY);
        n->op = OR; n->a = (yyvsp[-2].ptr); n->b = (yyvsp[0].ptr);
        n->type = bool_binary_type(type_of((yyvsp[-2].ptr)), type_of((yyvsp[0].ptr)), "||");
        (yyval.ptr) = n;
    }
#line 1870 "y.tab.c"
    break;

  case 27: /* LogicalOr: LogicalAnd  */
#line 322 "parser.y"
                 { (yyval.ptr) = (yyvsp[0].ptr); }
#line 1876 "y.tab.c"
    break;

  case 28: /* LogicalAnd: LogicalAnd AND Equality  */
#line 327 "parser.y"
    {
        Node *n = new_node(K_BINARY);
        n->op = AND; n->a = (yyvsp[-2].ptr); n->b = (yyvsp[0].ptr);
        n->type = bool_binary_type(type_of((yyvsp[-2].ptr)), type_of((yyvsp[0].ptr)), "&&");
        (yyval.ptr) = n;
    }
#line 1887 "y.tab.c"
    break;

  case 29: /* LogicalAnd: Equality  */
#line 333 "parser.y"
               { (yyval.ptr) = (yyvsp[0].ptr); }
#line 1893 "y.tab.c"
    break;

  case 30: /* Equality: Equality EQ Relational  */
#line 338 "parser.y"
    {
        Node *n = new_node(K_BINARY);
        n->op = EQ; n->a = (yyvsp[-2].ptr); n->b = (yyvsp[0].ptr);
        n->type = equality_type(type_of((yyvsp[-2].ptr)), type_of((yyvsp[0].ptr)));
        (yyval.ptr) = n;
    }
#line 1904 "y.tab.c"
    break;

  case 31: /* Equality: Equality NE Relational  */
#line 345 "parser.y"
    {
        Node *n = new_node(K_BINARY);
        n->op = NE; n->a = (yyvsp[-2].ptr); n->b = (yyvsp[0].ptr);
        n->type = equality_type(type_of((yyvsp[-2].ptr)), type_of((yyvsp[0].ptr)));
        (yyval.ptr) = n;
    }
#line 1915 "y.tab.c"
    break;

  case 32: /* Equality: Relational  */
#line 351 "parser.y"
                 { (yyval.ptr) = (yyvsp[0].ptr); }
#line 1921 "y.tab.c"
    break;

  case 33: /* Relational: Relational LT Additive  */
#line 356 "parser.y"
    {
        Node *n = new_node(K_BINARY);
        n->op = LT; n->a = (yyvsp[-2].ptr); n->b = (yyvsp[0].ptr);
        n->type = relational_type(type_of((yyvsp[-2].ptr)), type_of((yyvsp[0].ptr)));
        (yyval.ptr) = n;
    }
#line 1932 "y.tab.c"
    break;

  case 34: /* Relational: Relational LE Additive  */
#line 363 "parser.y"
    {
        Node *n = new_node(K_BINARY);
        n->op = LE; n->a = (yyvsp[-2].ptr); n->b = (yyvsp[0].ptr);
        n->type = relational_type(type_of((yyvsp[-2].ptr)), type_of((yyvsp[0].ptr)));
        (yyval.ptr) = n;
    }
#line 1943 "y.tab.c"
    break;

  case 35: /* Relational: Relational GT Additive  */
#line 370 "parser.y"
    {
        Node *n = new_node(K_BINARY);
        n->op = GT; n->a = (yyvsp[-2].ptr); n->b = (yyvsp[0].ptr);
        n->type = relational_type(type_of((yyvsp[-2].ptr)), type_of((yyvsp[0].ptr)));
        (yyval.ptr) = n;
    }
#line 1954 "y.tab.c"
    break;

  case 36: /* Relational: Relational GE Additive  */
#line 377 "parser.y"
    {
        Node *n = new_node(K_BINARY);
        n->op = GE; n->a = (yyvsp[-2].ptr); n->b = (yyvsp[0].ptr);
        n->type = relational_type(type_of((yyvsp[-2].ptr)), type_of((yyvsp[0].ptr)));
        (yyval.ptr) = n;
    }
#line 1965 "y.tab.c"
    break;

  case 37: /* Relational: Additive  */
#line 383 "parser.y"
               { (yyval.ptr) = (yyvsp[0].ptr); }
#line 1971 "y.tab.c"
    break;

  case 38: /* Additive: Additive PLUS Multiplicative  */
#line 388 "parser.y"
    {
        Node *n = new_node(K_BINARY);
        n->op = PLUS; n->a = (yyvsp[-2].ptr); n->b = (yyvsp[0].ptr);
        n->type = numeric_binary_type(type_of((yyvsp[-2].ptr)), type_of((yyvsp[0].ptr)), "+");
        (yyval.ptr) = n;
    }
#line 1982 "y.tab.c"
    break;

  case 39: /* Additive: Additive MINUS Multiplicative  */
#line 395 "parser.y"
    {
        Node *n = new_node(K_BINARY);
        n->op = MINUS; n->a = (yyvsp[-2].ptr); n->b = (yyvsp[0].ptr);
        n->type = numeric_binary_type(type_of((yyvsp[-2].ptr)), type_of((yyvsp[0].ptr)), "-");
        (yyval.ptr) = n;
    }
#line 1993 "y.tab.c"
    break;

  case 40: /* Additive: Multiplicative  */
#line 401 "parser.y"
                     { (yyval.ptr) = (yyvsp[0].ptr); }
#line 1999 "y.tab.c"
    break;

  case 41: /* Multiplicative: Multiplicative MULT Unary  */
#line 406 "parser.y"
    {
        Node *n = new_node(K_BINARY);
        n->op = MULT; n->a = (yyvsp[-2].ptr); n->b = (yyvsp[0].ptr);
        n->type = numeric_binary_type(type_of((yyvsp[-2].ptr)), type_of((yyvsp[0].ptr)), "*");
        (yyval.ptr) = n;
    }
#line 2010 "y.tab.c"
    break;

  case 42: /* Multiplicative: Multiplicative DIV Unary  */
#line 413 "parser.y"
    {
        Node *n = new_node(K_BINARY);
        n->op = DIV; n->a = (yyvsp[-2].ptr); n->b = (yyvsp[0].ptr);
        n->type = numeric_binary_type(type_of((yyvsp[-2].ptr)), type_of((yyvsp[0].ptr)), "/");
        (yyval.ptr) = n;
    }
#line 2021 "y.tab.c"
    break;

  case 43: /* Multiplicative: Unary  */
#line 419 "parser.y"
            { (yyval.ptr) = (yyvsp[0].ptr); }
#line 2027 "y.tab.c"
    break;

  case 44: /* Unary: MINUS Unary  */
#line 424 "parser.y"
    {
        Node *n = new_node(K_UNARY);
        n->op = MINUS; n->a = (yyvsp[0].ptr);
        if (is_known(type_of((yyvsp[0].ptr))) && !is_numeric(type_of((yyvsp[0].ptr)))) {
            sem_error("Unary '-' requires a numeric operand");
            n->type = T_UNKNOWN;
        } else {
            n->type = type_of((yyvsp[0].ptr));
        }
        (yyval.ptr) = n;
    }
#line 2043 "y.tab.c"
    break;

  case 45: /* Unary: NOT Unary  */
#line 436 "parser.y"
    {
        Node *n = new_node(K_UNARY);
        n->op = NOT; n->a = (yyvsp[0].ptr);
        if (is_known(type_of((yyvsp[0].ptr))) && type_of((yyvsp[0].ptr)) != TYPE_BOOL) {
            sem_error("Operator '!' requires a bool operand");
            n->type = T_UNKNOWN;
        } else {
            n->type = type_of((yyvsp[0].ptr));
        }
        (yyval.ptr) = n;
    }
#line 2059 "y.tab.c"
    break;

  case 46: /* Unary: Primary  */
#line 447 "parser.y"
              { (yyval.ptr) = (yyvsp[0].ptr); }
#line 2065 "y.tab.c"
    break;

  case 47: /* Primary: ID  */
#line 452 "parser.y"
    {
        Symbol *s = lookupSymbol((yyvsp[0].string_value));
        Node *n = new_node(K_VAR);
        n->sval = (yyvsp[0].string_value);
        if (s == NULL) { error_undeclared((yyvsp[0].string_value)); n->type = T_UNKNOWN; }
        else n->type = (int)s->type;
        (yyval.ptr) = n;
    }
#line 2078 "y.tab.c"
    break;

  case 48: /* Primary: INT_LITERAL  */
#line 461 "parser.y"
    {
        Node *n = new_node(K_INT);
        n->ival = (yyvsp[0].int_value);
        n->type = TYPE_INT;
        (yyval.ptr) = n;
    }
#line 2089 "y.tab.c"
    break;

  case 49: /* Primary: FLOAT_LITERAL  */
#line 468 "parser.y"
    {
        Node *n = new_node(K_FLOAT);
        n->fval = (yyvsp[0].float_value);
        n->type = TYPE_FLOAT;
        (yyval.ptr) = n;
    }
#line 2100 "y.tab.c"
    break;

  case 50: /* Primary: STRING_LITERAL  */
#line 475 "parser.y"
    {
        Node *n = new_node(K_STRING);
        n->sval = strip_quotes((yyvsp[0].string_value));
        n->type = TYPE_STRING;
        (yyval.ptr) = n;
    }
#line 2111 "y.tab.c"
    break;

  case 51: /* Primary: TRUE  */
#line 482 "parser.y"
    {
        Node *n = new_node(K_BOOL);
        n->bval = 1;
        n->type = TYPE_BOOL;
        (yyval.ptr) = n;
    }
#line 2122 "y.tab.c"
    break;

  case 52: /* Primary: FALSE  */
#line 489 "parser.y"
    {
        Node *n = new_node(K_BOOL);
        n->bval = 0;
        n->type = TYPE_BOOL;
        (yyval.ptr) = n;
    }
#line 2133 "y.tab.c"
    break;

  case 53: /* Primary: LPAREN Expression RPAREN  */
#line 495 "parser.y"
                               { (yyval.ptr) = (yyvsp[-1].ptr); }
#line 2139 "y.tab.c"
    break;


#line 2143 "y.tab.c"

      default: break;
    }
  /* User semantic actions sometimes alter yychar, and that requires
     that yytoken be updated with the new translation.  We take the
     approach of translating immediately before every use of yytoken.
     One alternative is translating here after every semantic action,
     but that translation would be missed if the semantic action invokes
     YYABORT, YYACCEPT, or YYERROR immediately after altering yychar or
     if it invokes YYBACKUP.  In the case of YYABORT or YYACCEPT, an
     incorrect destructor might then be invoked immediately.  In the
     case of YYERROR or YYBACKUP, subsequent parser actions might lead
     to an incorrect destructor call or verbose syntax error message
     before the lookahead is translated.  */
  YY_SYMBOL_PRINT ("-> $$ =", YY_CAST (yysymbol_kind_t, yyr1[yyn]), &yyval, &yyloc);

  YYPOPSTACK (yylen);
  yylen = 0;

  *++yyvsp = yyval;

  /* Now 'shift' the result of the reduction.  Determine what state
     that goes to, based on the state we popped back to and the rule
     number reduced by.  */
  {
    const int yylhs = yyr1[yyn] - YYNTOKENS;
    const int yyi = yypgoto[yylhs] + *yyssp;
    yystate = (0 <= yyi && yyi <= YYLAST && yycheck[yyi] == *yyssp
               ? yytable[yyi]
               : yydefgoto[yylhs]);
  }

  goto yynewstate;


/*--------------------------------------.
| yyerrlab -- here on detecting error.  |
`--------------------------------------*/
yyerrlab:
  /* Make sure we have latest lookahead translation.  See comments at
     user semantic actions for why this is necessary.  */
  yytoken = yychar == YYEMPTY ? YYSYMBOL_YYEMPTY : YYTRANSLATE (yychar);
  /* If not already recovering from an error, report this error.  */
  if (!yyerrstatus)
    {
      ++yynerrs;
      {
        yypcontext_t yyctx
          = {yyssp, yytoken};
        char const *yymsgp = YY_("syntax error");
        int yysyntax_error_status;
        yysyntax_error_status = yysyntax_error (&yymsg_alloc, &yymsg, &yyctx);
        if (yysyntax_error_status == 0)
          yymsgp = yymsg;
        else if (yysyntax_error_status == -1)
          {
            if (yymsg != yymsgbuf)
              YYSTACK_FREE (yymsg);
            yymsg = YY_CAST (char *,
                             YYSTACK_ALLOC (YY_CAST (YYSIZE_T, yymsg_alloc)));
            if (yymsg)
              {
                yysyntax_error_status
                  = yysyntax_error (&yymsg_alloc, &yymsg, &yyctx);
                yymsgp = yymsg;
              }
            else
              {
                yymsg = yymsgbuf;
                yymsg_alloc = sizeof yymsgbuf;
                yysyntax_error_status = YYENOMEM;
              }
          }
        yyerror (yymsgp);
        if (yysyntax_error_status == YYENOMEM)
          YYNOMEM;
      }
    }

  if (yyerrstatus == 3)
    {
      /* If just tried and failed to reuse lookahead token after an
         error, discard it.  */

      if (yychar <= YYEOF)
        {
          /* Return failure if at end of input.  */
          if (yychar == YYEOF)
            YYABORT;
        }
      else
        {
          yydestruct ("Error: discarding",
                      yytoken, &yylval);
          yychar = YYEMPTY;
        }
    }

  /* Else will try to reuse lookahead token after shifting the error
     token.  */
  goto yyerrlab1;


/*---------------------------------------------------.
| yyerrorlab -- error raised explicitly by YYERROR.  |
`---------------------------------------------------*/
yyerrorlab:
  /* Pacify compilers when the user code never invokes YYERROR and the
     label yyerrorlab therefore never appears in user code.  */
  if (0)
    YYERROR;
  ++yynerrs;

  /* Do not reclaim the symbols of the rule whose action triggered
     this YYERROR.  */
  YYPOPSTACK (yylen);
  yylen = 0;
  YY_STACK_PRINT (yyss, yyssp);
  yystate = *yyssp;
  goto yyerrlab1;


/*-------------------------------------------------------------.
| yyerrlab1 -- common code for both syntax error and YYERROR.  |
`-------------------------------------------------------------*/
yyerrlab1:
  yyerrstatus = 3;      /* Each real token shifted decrements this.  */

  /* Pop stack until we find a state that shifts the error token.  */
  for (;;)
    {
      yyn = yypact[yystate];
      if (!yypact_value_is_default (yyn))
        {
          yyn += YYSYMBOL_YYerror;
          if (0 <= yyn && yyn <= YYLAST && yycheck[yyn] == YYSYMBOL_YYerror)
            {
              yyn = yytable[yyn];
              if (0 < yyn)
                break;
            }
        }

      /* Pop the current state because it cannot handle the error token.  */
      if (yyssp == yyss)
        YYABORT;


      yydestruct ("Error: popping",
                  YY_ACCESSING_SYMBOL (yystate), yyvsp);
      YYPOPSTACK (1);
      yystate = *yyssp;
      YY_STACK_PRINT (yyss, yyssp);
    }

  YY_IGNORE_MAYBE_UNINITIALIZED_BEGIN
  *++yyvsp = yylval;
  YY_IGNORE_MAYBE_UNINITIALIZED_END


  /* Shift the error token.  */
  YY_SYMBOL_PRINT ("Shifting", YY_ACCESSING_SYMBOL (yyn), yyvsp, yylsp);

  yystate = yyn;
  goto yynewstate;


/*-------------------------------------.
| yyacceptlab -- YYACCEPT comes here.  |
`-------------------------------------*/
yyacceptlab:
  yyresult = 0;
  goto yyreturnlab;


/*-----------------------------------.
| yyabortlab -- YYABORT comes here.  |
`-----------------------------------*/
yyabortlab:
  yyresult = 1;
  goto yyreturnlab;


/*-----------------------------------------------------------.
| yyexhaustedlab -- YYNOMEM (memory exhaustion) comes here.  |
`-----------------------------------------------------------*/
yyexhaustedlab:
  yyerror (YY_("memory exhausted"));
  yyresult = 2;
  goto yyreturnlab;


/*----------------------------------------------------------.
| yyreturnlab -- parsing is finished, clean up and return.  |
`----------------------------------------------------------*/
yyreturnlab:
  if (yychar != YYEMPTY)
    {
      /* Make sure we have latest lookahead translation.  See comments at
         user semantic actions for why this is necessary.  */
      yytoken = YYTRANSLATE (yychar);
      yydestruct ("Cleanup: discarding lookahead",
                  yytoken, &yylval);
    }
  /* Do not reclaim the symbols of the rule whose action triggered
     this YYABORT or YYACCEPT.  */
  YYPOPSTACK (yylen);
  YY_STACK_PRINT (yyss, yyssp);
  while (yyssp != yyss)
    {
      yydestruct ("Cleanup: popping",
                  YY_ACCESSING_SYMBOL (+*yyssp), yyvsp);
      YYPOPSTACK (1);
    }
#ifndef yyoverflow
  if (yyss != yyssa)
    YYSTACK_FREE (yyss);
#endif
  if (yymsg != yymsgbuf)
    YYSTACK_FREE (yymsg);
  return yyresult;
}

#line 498 "parser.y"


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
