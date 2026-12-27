%{
/* MairaLang scanner, Phase 2: returns tokens to the Bison parser
   Maira Batool | L1F23BSCS0868 | A = 22, N = 5, V = 3              */
#include <cstdio>
#include <cstring>
#include "parser.tab.hh"

int lexical_errors = 0;

void report(int line, const char *kind, const char *msg);

void lexError(const char *msg)
{
    char text[300];
    snprintf(text, sizeof text, "%s \"%s\"", msg, yytext);
    report(yylineno, "LEXICAL", text);
    lexical_errors++;
}

/* pass the matched text to the parser and return the token code */
#define SEND(t) { yylval.text = strdup(yytext); return t; }
/* remember the line of every token */
#define YY_USER_ACTION yylloc.first_line = yylloc.last_line = yylineno;
%}

%option noyywrap yylineno

PLAIN    [^\"\\\n]
GOODESC  \\[nt\"\\]

%%

[ \t\r\n]+     { /* whitespace: yylineno counts the lines */ }
"//".*         { }
"@@".*         { }

 /* ---------- 16 KEYWORDS ---------- */
"int"          { return INT; }
"char"         { return CHAR; }
"batool#"      { return STRING_T; }
"maira$"       { return BOOL; }
"if"           { return IF; }
"warna"        { return ELSE; }
"while"        { return WHILE; }
"dohrao"       { return UNTIL; }
"return"       { return RETURN; }
"likho@"       { return PRINT; }
"ucp868"       { return VAR; }
"kaam#"        { return FUNC; }
"for"|"break"|"void"|"fyp23@"   { return RESERVED; }

 /* ---------- literals, constants, identifiers ---------- */
"haan$"|"nahi$"    SEND(BOOL_LIT)
"LIMIT@"|"PIE#"    SEND(CONSTANT)
"_a"[A-Za-z0-9]*   SEND(IDENT)
[A-Za-z_][A-Za-z0-9_]*[$@#]?     { lexError("Invalid Identifier Pattern"); }
0[bB][01]+         SEND(NUMBER)
[0-9]+             SEND(NUMBER)
[0-9]+[A-Za-z_.][A-Za-z0-9_.]*   { lexError("Malformed Number"); }

\"[ \t]*\"                  { lexError("String too short"); }
\"({PLAIN}|{GOODESC})+\"    SEND(STRING_LIT)
\"({PLAIN}|\\.)*\"          { lexError("Invalid Escape Sequence"); }
\"({PLAIN}|\\.)*            { lexError("Unterminated String"); }
\'([^\'\\\n]|\\[nt\'\\])\'  SEND(CHAR_LIT)
\'[^\'\n]*\'?               { lexError("Invalid Character Literal"); }

 /* ---------- operators ---------- */
":="       { return ASSIGN; }
"<~>"      { return SWAP; }
"&&"       { return AND; }
"<>"       { return NE; }
"+"        { return PLUS; }
"*"        { return STAR; }
"<~"|"&"|"<"    { lexError("Incomplete Operator"); }

 /* ---------- punctuation (':' is new in Phase 2) ---------- */
[;,(){}:]  { return yytext[0]; }

.          { lexError("Unknown Symbol"); }

%%
