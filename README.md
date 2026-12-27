# MairaLang Compiler

Maira Batool | L1F23BSCS0868 | A=22 N=5 V=3 D=1 L=2 T=1

## Status
Scanner connected to a Bison parser. Grammar covers declarations, functions, assignment, calls, return and expressions.
Still to add: if/warna, while, dohrao, likho@, swap, parse tree, error recovery, semantics, three-address code.

## Build and run (Linux / WSL)
Tested with Flex 2.6.4 and Bison 3.8.2.
```
make
./compiler tests/valid_basic.txt
```
