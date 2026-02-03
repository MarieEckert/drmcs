BINDIR    ?= /usr/bin
FPC_FLAGS = -Fu'TRegExpr/src'

debug: drmcs.pas
	fpc $^ $(FPC_FLAGS) -gl

release: drmcs.pas
	fpc $^ $(FPC_FLAGS) -O4 -XX -Xs

.PHONY: clean
clean:
	find -iname '*.o' -type f -exec rm {} ';'
	find -iname '*.ppu' -type f -exec rm {} ';'
	rm -f drmcs

.PHONY: install
install: release
	install -m 0755 ./drmcs $(BINDIR)