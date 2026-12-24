# CursorBeacon - build the DLLs and the release zips.
#   make          build/version.dll (standalone) + build/CursorBeacon.native.dll (MCM)
#   make mcm      build/mcm/CursorBeacon.MCM.dll + CursorBeacon.Updater.dll (needs .NET SDK 8+)
#   make dist     both zips:
#                   CursorBeacon-DoW4-vX.Y.Z.zip      both editions, the installer asks which one
#                   CursorBeacon-DoW4-MCM-vX.Y.Z.zip  MCM edition only, laid out for Vortex
#   make dist-main / make dist-mcm   one zip
#   make version  print the version
#   make release-notes   print this version's CHANGELOG.md section (used for the GitHub Release)
#   make checksums       print the SHA-256 lines for the zips (the updater checks these)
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
UPDATER := build/mcm/CursorBeacon.Updater.dll
STAGE   := build/stage/CursorBeacon
ZIP     := dist/CursorBeacon-DoW4-v$(VERSION).zip
MSTAGE  := build/stage-mcm
MDIR    := $(MSTAGE)/BepInEx/plugins/CursorBeacon
MZIP    := dist/CursorBeacon-DoW4-MCM-v$(VERSION).zip

# The C# sources. Both projects read their version from src/cursorbeacon.c (mcm/Version.targets).
MCM_SRC     := mcm/Plugin.cs mcm/ColourEditor.cs mcm/McmIntegration.cs mcm/UpdateSettings.cs mcm/Version.targets mcm/Directory.Build.props mcm/CursorBeacon.MCM.csproj mcm/nuget.config
UPDATER_SRC := mcm/updater/UpdateCheck.cs mcm/updater/Updater.cs mcm/updater/CursorBeacon.Updater.csproj

# $(call stage-mcm,<dir>): the MCM edition's game-folder layout under <dir>:
#   <dir>/BepInEx/plugins/CursorBeacon/   plugin, native code, README.md, LICENSE.txt
#   <dir>/BepInEx/patchers/CursorBeacon/  updater
define stage-mcm
	mkdir -p $(1)/BepInEx/plugins/CursorBeacon $(1)/BepInEx/patchers/CursorBeacon
	cp -p $(PLUGIN) $(NATIVE) package-mcm/README.md $(1)/BepInEx/plugins/CursorBeacon/
	cp -p $(UPDATER) $(1)/BepInEx/patchers/CursorBeacon/
	sed 's/$$/\r/' LICENSE > $(1)/BepInEx/plugins/CursorBeacon/LICENSE.txt
endef

# $(call stage-source,<dir>): the sources, laid out so <dir>/mcm builds as it is.
define stage-source
	mkdir -p $(1)/mcm/updater
	cp -p src/cursorbeacon.c src/version.def src/BUILD.md $(1)/
	cp -p $(MCM_SRC) $(1)/mcm/
	cp -p $(UPDATER_SRC) $(1)/mcm/updater/
endef

.PHONY: all mcm dist dist-main dist-mcm clean version release-notes checksums

all: $(DLL) $(NATIVE)

$(DLL): src/cursorbeacon.c src/version.def
	@mkdir -p $(@D)
	$(CC) $(CFLAGS) -DCB_STANDALONE -o $@ src/cursorbeacon.c src/version.def $(LIBS)

$(NATIVE): src/cursorbeacon.c
	@mkdir -p $(@D)
	$(CC) $(CFLAGS) -o $@ src/cursorbeacon.c $(LIBS)

mcm: $(PLUGIN) $(UPDATER)

$(PLUGIN): $(MCM_SRC) src/cursorbeacon.c
	@mkdir -p $(@D)
	$(DOTNET) build -c Release -o build/mcm mcm/CursorBeacon.MCM.csproj

$(UPDATER): $(UPDATER_SRC) mcm/UpdateSettings.cs mcm/Version.targets mcm/nuget.config src/cursorbeacon.c
	@mkdir -p $(@D)
	$(DOTNET) build -c Release -o build/mcm mcm/updater/CursorBeacon.Updater.csproj

dist: dist-main dist-mcm

dist-main: $(ZIP)

dist-mcm: $(MZIP)

# Both editions; files/mcm/ holds the MCM edition in its game-folder layout for the installers.
$(ZIP): $(DLL) $(NATIVE) $(PLUGIN) $(UPDATER) LICENSE package-mcm/README.md $(MCM_SRC) $(UPDATER_SRC) \
        $(shell find package src -type f | sed 's/ /\\ /g')
	rm -rf build/stage
	mkdir -p $(STAGE)/files dist
	cp -Rp package/. $(STAGE)/
	cp -p $(DLL) $(STAGE)/files/version.dll
	$(call stage-mcm,$(STAGE)/files/mcm)
	$(call stage-source,$(STAGE)/source)
	sed 's/$$/\r/' LICENSE > $(STAGE)/LICENSE.txt
	rm -f $@
	cd build/stage && zip -rX ../../$@ CursorBeacon
	@echo "Built $@"

# Extracts into the game folder (or deploys with Vortex) as BepInEx/plugins/CursorBeacon/ and
# BepInEx/patchers/CursorBeacon/. This is also the zip the updater installs. The Linux / Steam
# Deck / macOS installers (Vortex is Windows-only) ride along inside the plugin folder, so
# nothing extra lands in the game's root folder.
MCM_LAUNCHERS := "package/Install - Linux & Steam Deck.desktop" "package/Uninstall - Linux & Steam Deck.desktop" \
                 "package/Install - macOS.command" "package/Uninstall - macOS.command"

$(MZIP): $(NATIVE) $(PLUGIN) $(UPDATER) LICENSE package-mcm/README.md src/cursorbeacon.c src/BUILD.md \
         $(MCM_SRC) $(UPDATER_SRC) package/files/install.sh package/files/launch.sh
	rm -rf $(MSTAGE)
	mkdir -p $(MDIR)/files dist
	$(call stage-mcm,$(MSTAGE))
	cp -p package/files/install.sh package/files/launch.sh $(MDIR)/files/
	cp -p $(MCM_LAUNCHERS) $(MDIR)/
	$(call stage-source,$(MDIR)/source)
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

# One "`name.zip`: `sha256`" line per zip. CI adds these to the release notes, where the MCM
# edition's updater looks for its zip's hash.
checksums: $(ZIP) $(MZIP)
	@for z in $(ZIP) $(MZIP); do \
	  printf '`%s`: `%s`\n' "$$(basename $$z)" "$$(sha256sum $$z | cut -d' ' -f1)"; done

clean:
	rm -rf build dist
