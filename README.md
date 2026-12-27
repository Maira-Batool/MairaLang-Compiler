# MairaLang Compiler

Maira Batool | L1F23BSCS0868 | A=22 N=5 V=3

## Status
Baseline: the Phase 1 lexical analyzer. Phase 2 (parser, semantic analysis, three-address code) is built on top of it.

## Build and run (Phase 1 scanner)
```
flex -o lex.yy.cc scanner.l
g++ lex.yy.cc -o scanner
mkdir -p out
./scanner tests/phase1_valid.txt out
```
