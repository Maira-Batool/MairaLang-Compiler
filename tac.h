/* Three-address code: stored as quadruples, printed in two ways. */
struct Quad { string op, a1, a2, res; };
std::vector<Quad> code;
int tempCount = 0, labelCount = 0;

void emit(string op, string a1 = "-", string a2 = "-", string res = "-")
{
    code.push_back({op, a1, a2, res});
}
string newTemp()  { return "t" + std::to_string(++tempCount); }
string newLabel() { return "L" + std::to_string(++labelCount); }

/* generates code for a node and returns the name that holds its value */
string gen(Node *n)
{
    if (n->isConst) return std::to_string(n->value);
    if (starts(n, "Id ") || starts(n, "Bool ") || starts(n, "String ") || starts(n, "Char "))
        return nameOf(n);

    if (starts(n, "Function ")) {
        emit("FUNC", nameOf(n));
        gen(n->kids[1]);
        emit("ENDFUNC", nameOf(n));
    }
    else if (starts(n, "VarDecl ")) {
        if (!n->kids.empty()) { string v = gen(n->kids[0]); emit("ASSIGN", v, "-", nameOf(n)); }
    }
    else if (starts(n, "Assign ")) {
        string v = gen(n->kids[0]);
        emit("ASSIGN", v, "-", nameOf(n));
        return nameOf(n);
    }
    else if (starts(n, "BinaryOp ")) {
        string a = gen(n->kids[0]), b = gen(n->kids[1]), o = nameOf(n), t = newTemp();
        emit(o == "+" ? "ADD" : o == "*" ? "MUL" : o == "&&" ? "AND" : "NE", a, b, t);
        return t;
    }
    else if (starts(n, "Call ")) {
        std::vector<string> args;
        for (Node *k : n->kids) args.push_back(gen(k));
        for (string &a : args) emit("PARAM", a);
        string t = newTemp();
        emit("CALL", nameOf(n), std::to_string(args.size()), t);
        return t;
    }
    else if (n->label == "If") {
        string c = gen(n->kids[0]), end = newLabel();
        emit("IF_FALSE", c, "-", end);
        gen(n->kids[1]);
        emit("LABEL", "-", "-", end);
    }
    else if (n->label == "IfElse") {
        string c = gen(n->kids[0]), other = newLabel(), end = newLabel();
        emit("IF_FALSE", c, "-", other);
        gen(n->kids[1]);
        emit("GOTO", "-", "-", end);
        emit("LABEL", "-", "-", other);
        gen(n->kids[2]);
        emit("LABEL", "-", "-", end);
    }
    else if (n->label == "While" || n->label == "Until") {
        string top = newLabel(), end = newLabel();
        emit("LABEL", "-", "-", top);
        string c = gen(n->kids[0]);
        /* while leaves when false; dohrao (until) leaves when true */
        emit(n->label == "While" ? "IF_FALSE" : "IF_TRUE", c, "-", end);
        gen(n->kids[1]);
        emit("GOTO", "-", "-", top);
        emit("LABEL", "-", "-", end);
    }
    else if (n->label == "Return") emit("RETURN", gen(n->kids[0]));
    else if (n->label == "Print")  emit("PRINT", gen(n->kids[0]));
    else if (n->label == "Swap")   emit("SWAP", nameOf(n->kids[0]), nameOf(n->kids[1]));
    else for (Node *k : n->kids) gen(k);          /* Program, Block */
    return "";
}

string readable(const Quad &q)
{
    if (q.op == "FUNC")     return "func " + q.a1;
    if (q.op == "ENDFUNC")  return "endfunc";
    if (q.op == "LABEL")    return q.res + ":";
    if (q.op == "GOTO")     return "    goto " + q.res;
    if (q.op == "IF_FALSE") return "    ifFalse " + q.a1 + " goto " + q.res;
    if (q.op == "IF_TRUE")  return "    if " + q.a1 + " goto " + q.res;
    if (q.op == "ASSIGN")   return "    " + q.res + " = " + q.a1;
    if (q.op == "PARAM")    return "    param " + q.a1;
    if (q.op == "CALL")     return "    " + q.res + " = call " + q.a1 + ", " + q.a2;
    if (q.op == "RETURN")   return "    return " + q.a1;
    if (q.op == "PRINT")    return "    print " + q.a1;
    if (q.op == "SWAP")     return "    " + q.a1 + " <~> " + q.a2;
    string sym = q.op == "ADD" ? "+" : q.op == "MUL" ? "*" : q.op == "AND" ? "&&" : "<>";
    return "    " + q.res + " = " + q.a1 + " " + sym + " " + q.a2;
}

void generate(Node *program, const char *banner)
{
    gen(program);
    FILE *t = fopen("tac.txt", "w"), *f = fopen("quads.txt", "w");
    fprintf(t, "%s\n", banner);
    fprintf(f, "%s\n%-4s %-9s %-10s %-10s %s\n", banner, "#", "op", "arg1", "arg2", "result");
    for (size_t i = 0; i < code.size(); i++) {
        Quad &q = code[i];
        fprintf(t, "%s\n", readable(q).c_str());
        fprintf(f, "%-4zu %-9s %-10s %-10s %s\n", i, q.op.c_str(), q.a1.c_str(), q.a2.c_str(), q.res.c_str());
    }
    fclose(t);
    fclose(f);
}
