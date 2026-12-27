%code requires { struct Node; }

%{
/* MairaLang parser, Phase 2 (starting grammar) */
#include <cstdio>
#include <cstdlib>
#include <string>
#include <vector>
using std::string;

#include "ast.h"
Node *root;
FILE *errFile;

/* every diagnostic goes to the console and errors.txt */
void report(int line, const char *kind, const char *msg)
{
    printf("Line %d: %s ERROR -> %s\n", line, kind, msg);
    fprintf(errFile, "Line %d: %s ERROR -> %s\n", line, kind, msg);
}
#include "semantic.h"
#include "tac.h"

int yylex();
void yyerror(const char *msg);
extern int yylineno;
extern FILE *yyin;
extern int lexical_errors;
int syntax_errors = 0;
%}

%{
Node *mk(string label, int line, std::vector<Node*> kids = {}, string type = "")
{
    return new Node{label, type, line, false, 0, kids};
}

Node *num(long v, int line, string label)
{
    Node *n = mk(label, line, {}, "int");
    n->isConst = true;
    n->value = v;
    return n;
}

/* constant folding: both sides known, so compute now */
Node *binary(char op, Node *a, Node *b, int line)
{
    if ((op == '+' || op == '*') && a->isConst && b->isConst) {
        long v = op == '+' ? a->value + b->value : a->value * b->value;
        return num(v, line, "Number " + std::to_string(v));
    }
    string name = op == '&' ? "&&" : op == '!' ? "<>" : string(1, op);
    return mk("BinaryOp " + name, line, {a, b});
}
%}

%define parse.error verbose
%locations

%union { char *text; Node *node; }

%token <text> IDENT "identifier" NUMBER "number" STRING_LIT "string" CHAR_LIT "character"
%token <text> BOOL_LIT "boolean" CONSTANT "constant"
%token INT "int" CHAR "char" STRING_T "batool#" BOOL "maira$" IF "if" ELSE "warna"
%token WHILE "while" UNTIL "dohrao" RETURN "return" PRINT "likho@" VAR "ucp868"
%token FUNC "kaam#" RESERVED "reserved word"
%token ASSIGN ":=" SWAP "<~>" AND "&&" NE "<>" PLUS "+" STAR "*"

%type <node> program func_def params_opt params param block stmts stmt
%type <node> var_decl assignment expr primary args_opt args
%type <text> type

/* lowest precedence first */
%left AND
%left NE
%left PLUS
%left STAR

/* dangling else: warna binds to the nearest if */
%nonassoc LOWER_THAN_ELSE
%nonassoc ELSE

%%

program     : %empty              { $$ = root = mk("Program", 1); }
            | program var_decl    { $1->kids.push_back($2); $$ = $1; }
            | program func_def    { $1->kids.push_back($2); $$ = $1; }
            | program error ';'   { yyerrok; $$ = $1; }
            | program error '}'   { yyerrok; $$ = $1; }
            | program RETURN expr ';'   /* accepted here so semantics can report it */
                { $1->kids.push_back(mk("Return", @2.first_line, {$3})); $$ = $1; }
            ;

func_def    : FUNC IDENT '(' params_opt ')' ':' type block
                { $$ = mk(string("Function ") + $2, @1.first_line, {$4, $8}, $7); }
            ;

params_opt  : %empty              { $$ = mk("Params", 0); }
            | params
            ;

params      : param               { $$ = mk("Params", @1.first_line, {$1}); }
            | params ',' param    { $1->kids.push_back($3); $$ = $1; }
            ;

param       : IDENT ':' type      { $$ = mk(string("Param ") + $1, @1.first_line, {}, $3); }
            ;

type        : INT       { $$ = (char*)"int"; }
            | CHAR      { $$ = (char*)"char"; }
            | STRING_T  { $$ = (char*)"string"; }
            | BOOL      { $$ = (char*)"bool"; }
            ;

block       : '{' stmts '}'       { $$ = $2; $$->line = @1.first_line; }
            | '{' stmts error '}' { yyerrok; $$ = $2; $$->line = @1.first_line; }
            ;

stmts       : %empty              { $$ = mk("Block", 0); }
            | stmts stmt          { $1->kids.push_back($2); $$ = $1; }
            ;

stmt        : var_decl
            | error ';'           { yyerrok; $$ = mk("Error", @1.first_line); }
            | assignment ';'
            | expr ';'
            | RETURN expr ';'     { $$ = mk("Return", @1.first_line, {$2}); }
            | block
            | IF '(' expr ')' stmt %prec LOWER_THAN_ELSE
                { $$ = mk("If", @1.first_line, {$3, $5}); }
            | IF '(' expr ')' stmt ELSE stmt
                { $$ = mk("IfElse", @1.first_line, {$3, $5, $7}); }
            | WHILE '(' expr ')' stmt   { $$ = mk("While", @1.first_line, {$3, $5}); }
            | UNTIL '(' expr ')' stmt   { $$ = mk("Until", @1.first_line, {$3, $5}); }
            | PRINT expr ';'            { $$ = mk("Print", @1.first_line, {$2}); }
            | IDENT SWAP IDENT ';'
                { $$ = mk("Swap", @1.first_line, {mk(string("Id ") + $1, @1.first_line),
                                                 mk(string("Id ") + $3, @3.first_line)}); }
            ;

var_decl    : VAR IDENT ':' type ';'
                { $$ = mk(string("VarDecl ") + $2, @1.first_line, {}, $4); }
            | VAR IDENT ':' type ASSIGN expr ';'
                { $$ = mk(string("VarDecl ") + $2, @1.first_line, {$6}, $4); }
            ;

/* right associative:  _a := _b := 5 */
assignment  : IDENT ASSIGN expr       { $$ = mk(string("Assign ") + $1, @1.first_line, {$3}); }
            | IDENT ASSIGN assignment { $$ = mk(string("Assign ") + $1, @1.first_line, {$3}); }
            | CONSTANT ASSIGN expr    /* parsed so semantics can report it */
                { $$ = mk(string("Assign ") + $1, @1.first_line, {$3}); }
            ;

expr        : expr AND expr     { $$ = binary('&', $1, $3, @2.first_line); }
            | expr NE expr      { $$ = binary('!', $1, $3, @2.first_line); }
            | expr PLUS expr    { $$ = binary('+', $1, $3, @2.first_line); }
            | expr STAR expr    { $$ = binary('*', $1, $3, @2.first_line); }
            | primary
            ;

primary     : IDENT       { $$ = mk(string("Id ") + $1, @1.first_line); }
            | NUMBER
                { long v = ($1[0]=='0' && ($1[1]=='b' || $1[1]=='B')) ? strtol($1 + 2, NULL, 2) : atol($1);
                  $$ = num(v, @1.first_line, "Number " + std::to_string(v)); }
            | STRING_LIT  { $$ = mk(string("String ") + $1, @1.first_line, {}, "string"); }
            | CHAR_LIT    { $$ = mk(string("Char ") + $1, @1.first_line, {}, "char"); }
            | BOOL_LIT    { $$ = mk(string("Bool ") + $1, @1.first_line, {}, "bool"); }
            | CONSTANT    /* LIMIT@ = 100, PIE# = 3 */
                { $$ = num(string($1) == "LIMIT@" ? 100 : 3, @1.first_line, string("Constant ") + $1); }
            | IDENT '(' args_opt ')'
                { $3->label = string("Call ") + $1; $3->line = @1.first_line; $$ = $3; }
            | '(' expr ')'    { $$ = $2; }
            ;

args_opt    : %empty              { $$ = mk("Args", 0); }
            | args
            ;

args        : expr                { $$ = mk("Args", @1.first_line, {$1}); }
            | args ',' expr       { $1->kids.push_back($3); $$ = $1; }
            ;

%%

void printTree(FILE *f, Node *n, int depth)
{
    if (n->label == "Params") {            /* show params directly */
        for (Node *k : n->kids) printTree(f, k, depth);
        return;
    }
    fprintf(f, "%*s%s", depth * 2, "", n->label.c_str());
    if (!n->type.empty()) fprintf(f, " [Type=%s]", n->type.c_str());
    if (n->line > 0)      fprintf(f, " [Line=%d]", n->line);
    fprintf(f, "\n");
    for (Node *k : n->kids) printTree(f, k, depth + 1);
}

void yyerror(const char *msg)
{
    report(yylineno, "SYNTAX", msg);
    syntax_errors++;
}

/* totals for summary.txt */
int functions = 0, declarations = 0, statements = 0;

void count(Node *n)
{
    if (starts(n, "Function ")) functions++;
    if (starts(n, "VarDecl "))  declarations++;
    if (n->label == "Block")
        for (Node *k : n->kids) if (k->label != "Block") statements++;
    bool control = starts(n, "If") || n->label == "While" || n->label == "Until";
    for (size_t i = 0; i < n->kids.size(); i++) {
        if (control && i > 0 && n->kids[i]->label != "Block") statements++;
        count(n->kids[i]);
    }
}

void writeSummary(Node *program, const char *banner)
{
    if (program) count(program);
    FILE *f = fopen("summary.txt", "w");
    fprintf(f, "%s\n", banner);
    fprintf(f, "Functions                : %d\n", functions);
    fprintf(f, "Declarations             : %d\n", declarations);
    fprintf(f, "Statements               : %d\n", statements);
    fprintf(f, "Symbol-table entries     : %d\n", symbolCount);
    fprintf(f, "Intermediate instructions: %zu\n", code.size());
    fprintf(f, "Lexical errors           : %d\n", lexical_errors);
    fprintf(f, "Syntax errors            : %d\n", syntax_errors);
    fprintf(f, "Semantic errors          : %d\n", semantic_errors);
    fclose(f);
}

int main(int argc, char *argv[])
{
    const char *banner = "Phase 2 | Maira Batool | L1F23BSCS0868 | A=22 N=5 V=3 D=1 L=2 T=1 | Built " __DATE__ " " __TIME__;
    printf("%s\n", banner);

    if (argc < 2 || (yyin = fopen(argv[1], "r")) == NULL) {
        printf("Usage: ./compiler input.txt\n");
        return 1;
    }

    remove("tac.txt");            /* no stale code after an error */
    remove("quads.txt");
    remove("parse_tree.txt");
    remove("symbol_table.txt");
    errFile = fopen("errors.txt", "w");
    fprintf(errFile, "%s\n", banner);
    int failed = yyparse();

    if (!failed && syntax_errors == 0) {
        analyze(root, banner);              /* writes symbol_table.txt */
        FILE *f = fopen("parse_tree.txt", "w");
        fprintf(f, "%s\n", banner);
        printTree(f, root, 0);
        fclose(f);
    }

    printf("Lexical errors: %d | Syntax errors: %d | Semantic errors: %d\n",
           lexical_errors, syntax_errors, semantic_errors);
    if (!failed && lexical_errors + syntax_errors + semantic_errors == 0) {
        generate(root, banner);
        printf("Compiled successfully.\n");
    }

    fclose(errFile);
    writeSummary(root, banner);
    return 0;
}
