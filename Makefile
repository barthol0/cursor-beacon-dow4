# CursorBeacon - build the DLLs and the release zips.
#   make          build/version.dll (standalone) + build/CursorBeacon.native.dll (MCM)
#   make mcm      build/mcm/CursorBeacon.MCM.dll (the BepInEx plugin, needs .NET SDK 8+)
#   make dist     both zips:
#                   CursorBeacon-DoW4-vX.Y.Z.zip      both editions, the installer asks which one
#                   CursorBeacon-DoW4-MCM-vX.Y.Z.zip  MCM edition only, laid out for Vortex
#   make dist-main / make dist-mcm   one zip
#   make version  print the version
#   make release-notes   print this version's CHANGELOG.md section (used for the GitHub Release)
#   make clean
# Needs MinGW-w64 (Arch: mingw-w64-gcc, Debian/Ubuntu: gcc-mingw-w64-x86-64) and zip.
# The MCM plugin also needs the .NET SDK (dotnet). Without it locally, use Docker:
#   make mcm DOTNET=scripts/dotnet-docker.sh

# MAJOR.MINOR.PATCH, read from the "CursorBeacon X.Y.Z loaded" log line in the source
VERSION := $(shell sed -n 's/.*tlog("CursorBeacon \([0-9]*\.[0-9]*\.[0-9]*\) loaded").*/\1/p' src/cursorbeacon.c)
ifeq ($(VERSION),)
$(error Couldn't read a MAJOR.MINOR.PATCH version from src/cursorbeacon.c)
endif
CC      ?= x86_64-w64-mingw32-gcc
ifeq ($(origin CC),default)
CC      := x86_64-w64-mingw32-gcc
endif
CFLAGS  := -shared -O2 -s -Wall -Wextra -DCB_VERSION='"$(VERSION)"'
LIBS    := -luser32 -lkernel32 -lgdi32 -static-libgcc
DOTNET  ?= dotnet

DLL     := build/version.dll
NATIVE  := build/CursorBeacon.native.dll
PLUGIN  := build/mcm/CursorBeacon.MCM.dll
STAGE   := build/stage/CursorBeacon
ZIP     := dist/CursorBeacon-DoW4-v$(VERSION).zip
MSTAGE  := build/stage-mcm
MDIR    := $(MSTAGE)/BepInEx/plugins/CursorBeacon
MZIP    := dist/CursorBeacon-DoW4-MCM-v$(VERSION).zip

# The plugin's version is a C# const (BepInPlugin needs one); it must match the C source.
PLUGIN_VERSION := $(shell sed -n 's/.*const string Version = "\([0-9.]*\)".*/\1/p' mcm/Plugin.cs)

.PHONY: all mcm dist dist-main dist-mcm clean version release-notes

all: $(DLL) $(NATIVE)

$(DLL): src/cursorbeacon.c src/version.def
	@mkdir -p $(@D)
	$(CC) $(CFLAGS) -DCB_STANDALONE -o $@ src/cursorbeacon.c src/version.def $(LIBS)

$(NATIVE): src/cursorbeacon.c
	@mkdir -p $(@D)
	$(CC) $(CFLAGS) -o $@ src/cursorbeacon.c $(LIBS)

mcm: $(PLUGIN)

$(PLUGIN): mcm/Plugin.cs mcm/CursorBeacon.MCM.csproj mcm/nuget.config
	@if [ "$(PLUGIN_VERSION)" != "$(VERSION)" ]; then \
	  echo "mcm/Plugin.cs Version ($(PLUGIN_VERSION)) doesn't match src/cursorbeacon.c ($(VERSION))"; exit 1; fi
	@mkdir -p $(@D)
	$(DOTNET) build -c Release -p:Version=$(VERSION) -o build/mcm mcm/CursorBeacon.MCM.csproj

dist: dist-main dist-mcm

dist-main: $(ZIP)

dist-mcm: $(MZIP)

$(ZIP): $(DLL) $(NATIVE) $(PLUGIN) LICENSE package-mcm/README.md $(shell find package src mcm -maxdepth 1 -type f | sed 's/ /\\ /g')
	rm -rf build/stage
	mkdir -p $(STAGE)/source $(STAGE)/files/mcm dist
	cp -Rp package/. $(STAGE)/
	cp -p $(DLL) $(STAGE)/files/version.dll
	cp -p $(PLUGIN) $(NATIVE) package-mcm/README.md $(STAGE)/files/mcm/
	sed 's/$$/\r/' LICENSE > $(STAGE)/files/mcm/LICENSE.txt
	cp -p mcm/Plugin.cs mcm/CursorBeacon.MCM.csproj mcm/nuget.config $(STAGE)/source/
	cp -p src/cursorbeacon.c src/version.def src/BUILD.md $(STAGE)/source/
	sed 's/$$/\r/' LICENSE > $(STAGE)/LICENSE.txt
	rm -f $@
	cd build/stage && zip -rX ../../$@ CursorBeacon
	@echo "Built $@"

# Extracts into the game folder (or deploys with Vortex) as BepInEx/plugins/CursorBeacon/.
# Linux / Steam Deck / macOS installers (Vortex is Windows-only) ride along inside the plugin
# folder, so nothing extra lands in the game's root folder.
MCM_LAUNCHERS := "package/Install - Linux & Steam Deck.desktop" "package/Uninstall - Linux & Steam Deck.desktop" \
                 "package/Install - macOS.command" "package/Uninstall - macOS.command"

$(MZIP): $(NATIVE) $(PLUGIN) LICENSE package-mcm/README.md src/cursorbeacon.c mcm/Plugin.cs mcm/CursorBeacon.MCM.csproj \
         package/files/install.sh package/files/launch.sh
	rm -rf $(MSTAGE)
	mkdir -p $(MDIR)/source $(MDIR)/files dist
	cp -p $(PLUGIN) $(NATIVE) package-mcm/README.md $(MDIR)/
	cp -p package/files/install.sh package/files/launch.sh $(MDIR)/files/
	cp -p $(MCM_LAUNCHERS) $(MDIR)/
	cp -p src/cursorbeacon.c src/BUILD.md mcm/Plugin.cs mcm/CursorBeacon.MCM.csproj mcm/nuget.config $(MDIR)/source/
	sed 's/$$/\r/' LICENSE > $(MDIR)/LICENSE.txt
	rm -f $@
	cd $(MSTAGE) && zip -rX ../../$@ BepInEx
	@echo "Built $@"

version:
	@echo $(VERSION)

# The "## [X.Y.Z]" section of CHANGELOG.md, without blank lines around it or the link list.
release-notes:
	@notes="$$(awk -v h="## [$(VERSION)]" ' \
	    index($$0, h) == 1 { f = 1; next } \
	    /^## \[/ || /^\[[^]]*\]: / { f = 0 } \
	    f && NF { for (; b > 0; b--) print ""; print; s = 1; next } \
	    f && s { b++ }' CHANGELOG.md)"; \
	if [ -z "$$notes" ]; then echo "CHANGELOG.md has no notes under '## [$(VERSION)]'" >&2; exit 1; fi; \
	printf '%s\n' "$$notes"

clean:
	rm -rf build dist
