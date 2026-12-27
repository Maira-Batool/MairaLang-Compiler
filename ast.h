#ifndef AST_H
#define AST_H
#include <string>
#include <vector>
using std::string;

/* one node of the syntax tree */
struct Node {
    string label, type;
    int line;
    bool isConst;          /* value known at parse time */
    long value;
    std::vector<Node*> kids;
};
#endif
