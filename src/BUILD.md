# Building CursorBeacon

Made by barthol0 - <https://bartholo.io>

Needs MinGW-w64. Run these in this folder.

**Standalone edition** (`version.dll`):

```
x86_64-w64-mingw32-gcc -shared -O2 -s -Wall -Wextra -DCB_STANDALONE -o version.dll cursorbeacon.c version.def -luser32 -lkernel32 -lgdi32 -static-libgcc
```

**MCM edition**, native part (`CursorBeacon.native.dll`):

```
x86_64-w64-mingw32-gcc -shared -O2 -s -Wall -Wextra -o CursorBeacon.native.dll cursorbeacon.c -luser32 -lkernel32 -lgdi32 -static-libgcc
```

**MCM edition**, BepInEx plugin and auto-updater (`CursorBeacon.MCM.dll`,
`CursorBeacon.Updater.dll`, needs the .NET 8 SDK). Both read their version from
`cursorbeacon.c`:

```
dotnet build -c Release mcm/CursorBeacon.MCM.csproj
dotnet build -c Release mcm/updater/CursorBeacon.Updater.csproj
```

Full instructions: <https://github.com/barthol0/cursor-beacon-dow4/blob/master/docs/BUILD.md>
