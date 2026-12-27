%{
/* CC Project Phase 1 - Personalized Lexical Analyzer (MairaLang) - C++ version
   Maira Batool | L1F23BSCS0868 | A = 22, N = 5, V = 3

   HOW THIS FILE IS ORGANISED (3 parts, separated by two percent signs):
     Part 1: C++ code and macros   (this block and the two macros below)
     Part 2: RULES                 pattern { what to do }
     Part 3: C++ code              (summary function and main)
   Flex reads the input, finds the LONGEST pattern that matches;
   if two patterns match the same length, the one written FIRST wins.

   BUILD:  flex -o lex.yy.cc scanner.l
           g++ lex.yy.cc -o scanner                                      */

#include <iostream>
#include <fstream>
#include <string>
#include <cstdlib>
using namespace std;

int line = 1;                       // current line number

// one counter for every row of the summary
int c_kw = 0, c_id = 0, c_num = 0, c_str = 0, c_bool = 0;
int c_op = 0, c_pun = 0, c_com = 0, c_err = 0;

ofstream ftok, ferr;                // tokens.txt and errors.txt

// the matched text inside quotes, e.g.  "0xG5"
string q() { return string("\"") + yytext + "\""; }

// Prints:  Line 4: IDENTIFIER -> _acount [Length=7]   (screen + tokens.txt)
void token(string type, string extra)
{
    string out = "Line " + to_string(line) + ": " + type + " -> " + yytext + extra;
    ftok << out << endl;
    cout << out << endl;
}

// Prints:  Line 12: ERROR -> Malformed Number "0xG5"  (screen + errors.txt)
void error(string message)
{
    string out = "Line " + to_string(line) + ": ERROR -> " + message;
    ferr << out << endl;
    cout << out << endl;
    c_err++;
}
%}

%option noyywrap

PLAIN    [^\"\\\n]
GOODESC  \\[nt\"\\]

%%

[ \t\r]+      { /* spaces and tabs: ignore */ }
\n            { line++; }

"//".*        { c_com++; }                 /* normal comment            */
"@@".*        { c_com++; }                 /* my comment (V=3 is odd)   */

 /* ---------- 16 KEYWORDS (must be before the identifier rules) ---------- */
"if"|"while"|"for"|"int"|"char"|"return"|"break"|"void"    { token("KEYWORD", ""); c_kw++; }
"warna"|"likho@"|"kaam#"|"dohrao"                          { token("KEYWORD", ""); c_kw++; }
"maira$"|"batool#"|"ucp868"|"fyp23@"                       { token("KEYWORD", ""); c_kw++; }

 /* ---------- BOOLEANS AND CONSTANTS ---------- */
"haan$"|"nahi$"   { token("BOOLEAN_LITERAL", "");  c_bool++; }
"LIMIT@"          { token("CONSTANT_LIMIT", "");   c_bool++; }
"PIE#"            { token("CONSTANT_PIE", "");     c_bool++; }

 /* ---------- IDENTIFIER: _a then letters/digits ---------- */
"_a"[A-Za-z0-9]*  { token("IDENTIFIER", " [Length=" + to_string(yyleng) + "]"); c_id++; }
 /* any other word (optionally ending in $ @ #) is a bad identifier */
[A-Za-z_][A-Za-z0-9_]*[$@#]?   { error("Invalid Identifier Pattern " + q()); }

 /* ---------- NUMBERS: binary and decimal integer ---------- */
0[bB][01]+     { token("BINARY",  " [Value=" + to_string(strtol(yytext + 2, NULL, 2)) + "]"); c_num++; }
[0-9]+         { token("INTEGER", " [Value=" + to_string(atol(yytext)) + "]");                c_num++; }
 /* digits followed by a letter or dot = malformed (0xG5, 0b1021, 9var, 45..7, 1.25) */
[0-9]+[A-Za-z_.][A-Za-z0-9_.]*   { error("Malformed Number " + q()); }

 /* ---------- STRINGS (valid escapes: \n \t \" \\ ) ---------- */
\"[ \t]*\"                  { error("String too short (needs >= 1 visible character) " + string(yytext)); }
\"({PLAIN}|{GOODESC})+\"    { int len = 0;
                              for (int i = 1; i < yyleng - 1; i++) {
                                  if (yytext[i] == '\\') i++;   // an escape counts as ONE character
                                  len++;
                              }
                              token("STRING", " [Length=" + to_string(len) + "]"); c_str++; }
\"({PLAIN}|\\.)*\"          { error("Invalid Escape Sequence in string " + string(yytext)); }
\"({PLAIN}|\\.)*            { error("Unterminated String " + string(yytext)); }

 /* ---------- CHARACTER LITERALS: one char or one valid escape ---------- */
\'([^\'\\\n]|\\[nt\'\\])\'  { token("CHAR_LITERAL", " [Length=1]"); c_str++; }
\'[^\'\n]*\'?               { error("Invalid Character Literal " + string(yytext)); }

 /* ---------- 5 OPERATORS ---------- */
"+"      { token("ARITH_OP", "");  c_op++; }
"<>"     { token("REL_OP", "");    c_op++; }
":="     { token("ASSIGN_OP", ""); c_op++; }
"&&"     { token("MULTI_OP", "");  c_op++; }
"<~>"    { token("CUSTOM_OP", ""); c_op++; }
 /* half-written operators are errors */
"<~"     { error("Incomplete Custom Operator " + q() + " (expected <~>)"); }
":"      { error("Incomplete Operator " + q() + " (expected :=)"); }
"&"      { error("Incomplete Operator " + q() + " (expected &&)"); }
"<"      { error("Incomplete Operator " + q() + " (expected <> or <~>)"); }

 /* ---------- PUNCTUATION ---------- */
[;,(){}]   { token("PUNCTUATION", ""); c_pun++; }

 /* ---------- anything else ---------- */
.          { error("Unknown Symbol " + q()); }

%%

void summary(ostream &f)
{
    f << "\n===== TOKEN SUMMARY =====\n";
    f << "Keywords            : " << c_kw   << "\n";
    f << "Identifiers         : " << c_id   << "\n";
    f << "Numeric literals    : " << c_num  << "\n";
    f << "String/char literals: " << c_str  << "\n";
    f << "Boolean/constants   : " << c_bool << "\n";
    f << "Operators           : " << c_op   << "\n";
    f << "Punctuations        : " << c_pun  << "\n";
    f << "Comments ignored    : " << c_com  << "\n";
    f << "Lexical errors      : " << c_err  << "\n";
}

// usage:  ./scanner input.txt output_folder
int main(int argc, char *argv[])
{
    string dir = ".";

    if (argc > 1) yyin = fopen(argv[1], "r");     // Flex reads from a FILE*
    if (argc > 2) dir = argv[2];
    if (yyin == NULL) { cout << "Cannot open input file" << endl; return 1; }

    ftok.open(dir + "/tokens.txt");
    ferr.open(dir + "/errors.txt");
    ofstream fsum(dir + "/summary.txt");

    yylex();                                       // run the scanner

    summary(fsum);
    summary(cout);
    return 0;
}
