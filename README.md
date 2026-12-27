# MairaLang Compiler

A compiler front end for **MairaLang**, a small C++-like language of my own design, built with **Flex, Bison and C++**. It turns source code into a syntax tree and three-address code.

**By Maira Batool**, BSCS, University of Central Punjab. Compiler Construction course project.

## Features
- Lexical analysis with custom keywords and operators, including a swap operator `<~>`
- LALR parsing with no unresolved conflicts, and recovery from syntax errors
- Scoped symbol table and eight semantic checks
- Type checking with implicit `char` to `int` widening
- Constant folding
- Three-address code and quadruples

## Example
MairaLang source:
```
kaam# _asquare ( _an : int ) : int {
    return _an * _an ;
}

kaam# _amain ( ) : int {
    ucp868 _asum : int := 2 + 3 ;
    _asum := _asum + _asquare ( 4 ) ;
    likho@ _asum ;
    return _asum ;
}
```

Generated three-address code:
```
func _asquare
    t1 = _an * _an
    return t1
endfunc
func _amain
    _asum = 5
    param 4
    t2 = call _asquare, 1
    t3 = _asum + t2
    _asum = t3
    print _asum
    return _asum
endfunc
```

## Language at a glance
| MairaLang | Meaning |
|---|---|
| `kaam#` | function |
| `ucp868 x : int` | variable declaration |
| `maira$`, `batool#` | bool, string |
| `if` / `warna` | if / else |
| `while`, `dohrao` | while loop, until loop |
| `likho@` | print |

## Build and run (Linux / WSL)
Tested with Flex 2.6.4, Bison 3.8.2 and g++ 13.3.0.
```
make
./compiler tests/valid_program.txt
```
Try `tests/syntax_errors.txt` and `tests/semantic_errors.txt` to see the diagnostics. `make clean` removes the build files.

## Project structure
| Path | Purpose |
|---|---|
| `scanner.l` | tokens |
| `parser.y` | grammar, syntax tree, constant folding, error recovery, reports |
| `ast.h` | tree node |
| `semantic.h` | symbol table and semantic checks |
| `tac.h` | three-address code and quadruples |
| `tests/` | valid and error test programs |
| `docs/` | specification and documentation |

Each run writes its results to text files: parse tree, symbol table, errors and summary, plus three-address code and quadruples when there are no errors.
