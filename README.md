# MairaLang Compiler

Maira Batool | L1F23BSCS0868 | A=22 N=5 V=3 D=1 L=2 T=1

A compiler front end written with Flex and Bison: lexical, syntax and semantic analysis, parse tree, scoped symbol table and three-address code.

## Build and run (Linux / WSL)
Tested with Flex 2.6.4, Bison 3.8.2 and g++ 13.3.0.
```
make
./compiler tests/valid_program.txt
```
`make clean` removes the build files.

## Source files
| File | Purpose |
|---|---|
| scanner.l | tokens |
| parser.y | grammar, parse tree, constant folding, error recovery, reports |
| ast.h | tree node |
| semantic.h | symbol table and semantic checks |
| tac.h | three-address code and quadruples |

## Test files (in tests/)
valid_program.txt, syntax_errors.txt, semantic_errors.txt, plus smaller tests used during development.

## Output files
parse_tree.txt, symbol_table.txt, tac.txt, quads.txt, errors.txt, summary.txt and parser.output. tac.txt and quads.txt are written only when there are no errors. Documentation is in docs/.
