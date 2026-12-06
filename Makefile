# CursorBeacon - build the DLL and the release zip.
#   make          build/version.dll
#   make dist     dist/CursorBeacon-DoW4-v$(VERSION).zip
#   make clean
# Needs MinGW-w64 (Arch: mingw-w64-gcc, Debian/Ubuntu: gcc-mingw-w64-x86-64) and zip.

VERSION := $(shell sed -n 's/.*tlog("CursorBeacon \([0-9.]*\) loaded").*/\1/p' src/cursorbeacon.c)
CC      ?= x86_64-w64-mingw32-gcc
ifeq ($(origin CC),default)
CC      := x86_64-w64-mingw32-gcc
endif
CFLAGS  := -shared -O2 -s -Wall -Wextra
LIBS    := -luser32 -lkernel32 -lgdi32 -static-libgcc

DLL     := build/version.dll
STAGE   := build/stage/CursorBeacon
ZIP     := dist/CursorBeacon-DoW4-v$(VERSION).zip

.PHONY: all dist clean

all: $(DLL)

$(DLL): src/cursorbeacon.c src/version.def
	@mkdir -p $(@D)
	$(CC) $(CFLAGS) -o $@ src/cursorbeacon.c src/version.def $(LIBS)

dist: $(ZIP)

$(ZIP): $(DLL) LICENSE $(shell find package src -type f | sed 's/ /\\ /g')
	rm -rf build/stage
	mkdir -p $(STAGE)/source dist
	cp -Rp package/. $(STAGE)/
	cp -p $(DLL) $(STAGE)/files/version.dll
	cp -p src/cursorbeacon.c src/version.def src/BUILD.txt $(STAGE)/source/
	sed 's/$$/\r/' LICENSE > $(STAGE)/LICENSE.txt
	rm -f $@
	cd build/stage && zip -rX ../../$@ CursorBeacon
	@echo "Built $@"

clean:
	rm -rf build dist
