/* Scoped symbol table and the 8 semantic checks. Type policy T = 1 (widening). */
#include <map>

struct Symbol {
    string name, kind, type;
    int level, line;
    std::vector<string> params;       /* functions only */
};

std::vector<std::map<string, Symbol>> scopes;   /* stack of scopes */
int semantic_errors = 0, symbolCount = 0;
string returnType;                              /* "" = not inside a function */
FILE *symFile;

void semError(int line, const string &msg)
{
    report(line, "SEMANTIC", msg.c_str());
    semantic_errors++;
}

void enterScope() { scopes.push_back({}); }

void leaveScope()                     /* print the scope as it closes */
{
    fprintf(symFile, "\n--- Scope level %zu ---\n", scopes.size() - 1);
    for (auto &p : scopes.back()) {
        Symbol &s = p.second;
        fprintf(symFile, "%-12s %-10s %-7s level=%d line=%d", s.name.c_str(),
                s.kind.c_str(), s.type.c_str(), s.level, s.line);
        if (s.kind == "function") {
            fprintf(symFile, " params=(");
            for (size_t i = 0; i < s.params.size(); i++)
                fprintf(symFile, "%s%s", i ? ", " : "", s.params[i].c_str());
            fprintf(symFile, ")");
        }
        fprintf(symFile, "\n");
    }
    scopes.pop_back();
}

void insert(Symbol s)                 /* check 2: current scope only */
{
    s.level = scopes.size() - 1;
    if (scopes.back().count(s.name)) semError(s.line, "Redeclaration of \"" + s.name + "\"");
    else { scopes.back()[s.name] = s; symbolCount++; }
}

Symbol *lookup(const string &name)    /* innermost scope first */
{
    for (int i = scopes.size() - 1; i >= 0; i--)
        if (scopes[i].count(name)) return &scopes[i][name];
    return nullptr;
}

/* T = 1: same type, or char widened to int. "" = already reported */
bool fits(const string &to, const string &from)
{
    return to.empty() || from.empty() || to == from || (to == "int" && from == "char");
}

string nameOf(Node *n) { return n->label.substr(n->label.find(' ') + 1); }
bool starts(Node *n, const char *p) { return n->label.rfind(p, 0) == 0; }

void check(Node *n);

void checkScoped(Node *n) { enterScope(); check(n); leaveScope(); }

void check(Node *n)
{
    if (starts(n, "Function ")) {
        Symbol f{nameOf(n), "function", n->type, 0, n->line, {}};
        for (Node *p : n->kids[0]->kids) f.params.push_back(p->type);
        insert(f);
        enterScope();                              /* parameters + body */
        for (Node *p : n->kids[0]->kids)
            insert({nameOf(p), "parameter", p->type, 0, p->line, {}});
        returnType = n->type;
        for (Node *s : n->kids[1]->kids) check(s);
        returnType = "";
        leaveScope();
        return;
    }
    if (n->label == "Block") {
        enterScope();
        for (Node *s : n->kids) check(s);
        leaveScope();
        return;
    }
    if (starts(n, "If") || n->label == "While" || n->label == "Until") {
        check(n->kids[0]);                         /* check 5 */
        string t = n->kids[0]->type;
        if (!t.empty() && t != "bool") semError(n->line, "Condition must be bool, found " + t);
        for (size_t i = 1; i < n->kids.size(); i++) {
            if (n->kids[i]->label == "Block") check(n->kids[i]);
            else checkScoped(n->kids[i]);
        }
        return;
    }

    for (Node *k : n->kids) check(k);              /* children first */

    if (starts(n, "VarDecl ")) {                   /* check 3 */
        if (!n->kids.empty() && !fits(n->type, n->kids[0]->type))
            semError(n->line, "Cannot assign " + n->kids[0]->type + " to " + n->type);
        insert({nameOf(n), "variable", n->type, 0, n->line, {}});
    }
    else if (starts(n, "Id ")) {                   /* check 1 */
        Symbol *s = lookup(nameOf(n));
        if (!s) semError(n->line, "Undeclared identifier \"" + nameOf(n) + "\"");
        else if (s->kind == "function") semError(n->line, "Function \"" + s->name + "\" used as a variable");
        else n->type = s->type;
    }
    else if (starts(n, "Assign ")) {
        Symbol *s = lookup(nameOf(n));
        if (!s) semError(n->line, "Undeclared identifier \"" + nameOf(n) + "\"");
        else if (s->kind == "constant" || s->kind == "function")    /* check 8 */
            semError(n->line, "Cannot assign to " + s->kind + " \"" + s->name + "\"");
        else {
            if (!fits(s->type, n->kids[0]->type))
                semError(n->line, "Cannot assign " + n->kids[0]->type + " to " + s->type);
            n->type = s->type;
        }
    }
    else if (n->label == "Swap") {
        string a = n->kids[0]->type, b = n->kids[1]->type;
        if (!a.empty() && !b.empty() && a != b)
            semError(n->line, "Operator '<~>' not defined for " + a + " and " + b);
    }
    else if (starts(n, "BinaryOp ")) {             /* check 4 */
        string op = nameOf(n), a = n->kids[0]->type, b = n->kids[1]->type;
        if (a.empty() || b.empty()) return;
        bool ok;
        if (op == "&&")      ok = a == "bool" && b == "bool";
        else if (op == "<>") ok = fits(a, b) || fits(b, a);
        else                 ok = fits("int", a) && fits("int", b);
        if (!ok) semError(n->line, "Operator '" + op + "' not defined for " + a + " and " + b);
        else n->type = (op == "&&" || op == "<>") ? "bool" : "int";
    }
    else if (starts(n, "Call ")) {                 /* check 6 */
        Symbol *s = lookup(nameOf(n));
        if (!s || s->kind != "function") {
            semError(n->line, "Call of undeclared function \"" + nameOf(n) + "\"");
            return;
        }
        n->type = s->type;
        if (n->kids.size() != s->params.size())
            semError(n->line, "\"" + s->name + "\" expects " + std::to_string(s->params.size()) +
                     " argument(s), got " + std::to_string(n->kids.size()));
        else
            for (size_t i = 0; i < n->kids.size(); i++)
                if (!fits(s->params[i], n->kids[i]->type))
                    semError(n->line, "Cannot pass " + n->kids[i]->type + " as " + s->params[i]);
    }
    else if (n->label == "Return") {               /* check 7 */
        string t = n->kids[0]->type;
        if (returnType.empty()) semError(n->line, "Return outside a function");
        else if (!fits(returnType, t))
            semError(n->line, "Return type mismatch: expected " + returnType + ", found " + t);
    }
}

void analyze(Node *program, const char *banner)
{
    symFile = fopen("symbol_table.txt", "w");
    fprintf(symFile, "%s\n", banner);
    enterScope();                                  /* global scope */
    insert({"LIMIT@", "constant", "int", 0, 0, {}});
    insert({"PIE#", "constant", "int", 0, 0, {}});
    for (Node *n : program->kids) check(n);
    leaveScope();
    fclose(symFile);
}
