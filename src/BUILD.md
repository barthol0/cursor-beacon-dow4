# Building CursorBeacon

Needs MinGW-w64. Run these in this folder.

**Standalone edition** (`version.dll`):

```
x86_64-w64-mingw32-gcc -shared -O2 -s -Wall -Wextra -DCB_STANDALONE -o version.dll cursorbeacon.c version.def -luser32 -lkernel32 -lgdi32 -static-libgcc
```

**MCM edition**, native part (`CursorBeacon.native.dll`):

```
x86_64-w64-mingw32-gcc -shared -O2 -s -Wall -Wextra -o CursorBeacon.native.dll cursorbeacon.c -luser32 -lkernel32 -lgdi32 -static-libgcc
```

**MCM edition**, BepInEx plugin (`CursorBeacon.MCM.dll`, needs the .NET 8 SDK):

```
dotnet build -c Release CursorBeacon.MCM.csproj
```

Full instructions: <https://github.com/barthol0/cursor-beacon-dow4/blob/master/docs/BUILD.md>
