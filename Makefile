CC ?= cc
COMMON_FLAGS := -std=c17 -Wall -Wextra -Wpedantic
DEBUG_FLAGS := -g -O0 -fsanitize=address,undefined
CPPFLAGS += -D_POSIX_C_SOURCE=200809L -D_DARWIN_C_SOURCE -Ibuild/generated -Isrc -D_XOPEN_SOURCE=700
SOURCES := src/main.c src/cli.c src/store.c src/document.c src/terminal.c src/task.c src/editor.c src/install.c src/uninstall.c
HEADERS := src/cli.h src/store.h src/document.h src/terminal.h src/task.h src/editor.h src/install.h build/generated/readme.h

.PHONY: install all debug test test-debug clean
all: build/tama
debug: build/debug/tama

build/tama: MODE_FLAGS := -O2
build/debug/tama: MODE_FLAGS := $(DEBUG_FLAGS)
build/tama build/debug/tama: $(SOURCES) $(HEADERS) Makefile
	mkdir -p $(@D)
	$(CC) $(CPPFLAGS) $(COMMON_FLAGS) $(MODE_FLAGS) $(CFLAGS) $(SOURCES) $(LDFLAGS) $(LDLIBS) -o $@

build/generated/readme.h: resources/README.md Makefile
	mkdir -p $(@D)
	od -An -v -tu1 $< > $@.bytes
	awk '{ for (i=1;i<=NF;i++) printf "%s,", $$i; print "" }' $@.bytes > $@
	$(RM) $@.bytes

test: build/tama build/installer
test-debug: build/debug/tama build/installer
test test-debug:
	@set -e; for script in tests/test_*.sh; do sh "$$script" "$(CURDIR)/$<"; done

clean:
	$(RM) build/installer build/tama build/debug/tama build/generated/readme.h build/generated/readme.h.bytes
	$(RM) -r build/debug/tama.dSYM

PREFIX ?= $(HOME)/.local
install: export PREFIX := $(PREFIX)
build/installer: tools/install.c src/install.c src/install.h Makefile
	mkdir -p build
	$(CC) $(CPPFLAGS) $(COMMON_FLAGS) $(CFLAGS) tools/install.c src/install.c $(LDFLAGS) $(LDLIBS) -o $@

install: build/tama build/installer
	@test -n "$$PREFIX" && mkdir -p "$$PREFIX"
	@for dir in bin share share/tama; do \
		if test -L "$$PREFIX/$$dir"; then echo "Refusing symlink: $$PREFIX/$$dir" >&2; exit 1; fi; \
		mkdir -p "$$PREFIX/$$dir" || exit 1; \
	done
	@build/installer "$$PREFIX" build/tama
