compiler: scanner.l parser.y ast.h semantic.h tac.h
	bison -d -v -o parser.tab.cc parser.y
	flex -o lex.yy.cc scanner.l
	g++ parser.tab.cc lex.yy.cc -o compiler

clean:
	rm -f compiler lex.yy.cc parser.tab.cc parser.tab.hh parser.output
