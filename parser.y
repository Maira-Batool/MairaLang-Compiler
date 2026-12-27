%{
/* MairaLang parser, Phase 2 (starting grammar) */
#include <cstdio>

int yylex();
void yyerror(const char *msg);
extern int yylineno;
extern FILE *yyin;
extern int lexical_errors;
int syntax_errors = 0;
%}

%define parse.error verbose

%union { char *text; }

%token <text> IDENT NUMBER STRING_LIT CHAR_LIT BOOL_LIT CONSTANT
%token INT CHAR STRING_T BOOL IF ELSE WHILE UNTIL RETURN PRINT VAR FUNC RESERVED
%token ASSIGN SWAP AND NE PLUS STAR

/* lowest precedence first */
%left AND
%left NE
%left PLUS
%left STAR

/* dangling else: warna binds to the nearest if */
%nonassoc LOWER_THAN_ELSE
%nonassoc ELSE

%%

program     : /* empty */
            | program var_decl
            | program func_def
            ;

func_def    : FUNC IDENT '(' params_opt ')' ':' type block
            ;

params_opt  : /* empty */
            | params
            ;

params      : param
            | params ',' param
            ;

param       : IDENT ':' type
            ;

type        : INT | CHAR | STRING_T | BOOL
            ;

block       : '{' stmts '}'
            ;

stmts       : /* empty */
            | stmts stmt
            ;

stmt        : var_decl
            | assignment ';'
            | expr ';'
            | RETURN expr ';'
            | block
            | IF '(' expr ')' stmt %prec LOWER_THAN_ELSE
            | IF '(' expr ')' stmt ELSE stmt
            | WHILE '(' expr ')' stmt
            | UNTIL '(' expr ')' stmt
            | PRINT expr ';'
            | IDENT SWAP IDENT ';'
            ;

var_decl    : VAR IDENT ':' type ';'
            | VAR IDENT ':' type ASSIGN expr ';'
            ;

/* right associative:  _a := _b := 5 */
assignment  : IDENT ASSIGN expr
            | IDENT ASSIGN assignment
            ;

expr        : expr AND expr
            | expr NE expr
            | expr PLUS expr
            | expr STAR expr
            | primary
            ;

primary     : IDENT
            | NUMBER
            | STRING_LIT
            | CHAR_LIT
            | BOOL_LIT
            | CONSTANT
            | IDENT '(' args_opt ')'
            | '(' expr ')'
            ;

args_opt    : /* empty */
            | args
            ;

args        : expr
            | args ',' expr
            ;

%%

void yyerror(const char *msg)
{
    printf("Line %d: SYNTAX ERROR -> %s\n", yylineno, msg);
    syntax_errors++;
}

int main(int argc, char *argv[])
{
    printf("Phase 2 | Maira Batool | L1F23BSCS0868 | A=22 N=5 V=3 D=1 L=2 T=1 | Built %s %s\n",
           __DATE__, __TIME__);

    if (argc < 2 || (yyin = fopen(argv[1], "r")) == NULL) {
        printf("Usage: ./compiler input.txt\n");
        return 1;
    }

    int failed = yyparse();

    printf("Lexical errors: %d | Syntax errors: %d\n", lexical_errors, syntax_errors);
    if (!failed && lexical_errors == 0 && syntax_errors == 0)
        printf("Parsed successfully.\n");
    return 0;
}
