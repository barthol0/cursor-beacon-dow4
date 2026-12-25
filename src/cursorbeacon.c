/*
 * CursorBeacon - recolours a game's own mouse cursors.
 * Made by barthol0 - https://bartholo.io - MIT License.
 *
 * Every cursor the game shows (normal, attack, move, hover...) is kept with
 * its shape and hotspot - only its colour is changed (optionally size and an
 * outline too). Cursor changes on hover keep working because each cursor the
 * game sets is recoloured on the fly and cached.
 *
 * Two builds from this one file:
 *   - Standalone (-DCB_STANDALONE): ships as version.dll next to the game exe.
 *     Windows loads it automatically; on Linux/macOS (Proton, Wine, CrossOver,
 *     Whisky) the installer adds a Wine DLL override. All real version.dll
 *     calls are forwarded to the system copy. Settings come from
 *     CursorBeacon\CursorBeacon.ini.
 *   - MCM: ships as CursorBeacon.native.dll next to a small BepInEx plugin
 *     (mcm/), which loads it and passes the settings from DoW4 MCM through
 *     CB_Set/CB_Apply, live, while the game runs.
 * Both builds export CB_Set/CB_Apply, so the plugin can also drive an
 * already-loaded standalone version.dll instead of hooking twice.
 *
 * Never reads or writes game memory and doesn't touch game logic: it only
 * changes which pointer image Windows shows over the game window.
 */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>

#define CB_API __declspec(dllexport)
#ifndef CB_VERSION
#define CB_VERSION "1.2.1"
#endif

#ifdef CB_STANDALONE
/* ================================================================== */
/*  version.dll pass-through                                           */
/* ================================================================== */
static const char *const k_names[] = {
    "GetFileVersionInfoA",      "GetFileVersionInfoByHandle",
    "GetFileVersionInfoExA",    "GetFileVersionInfoExW",
    "GetFileVersionInfoSizeA",  "GetFileVersionInfoSizeExA",
    "GetFileVersionInfoSizeExW","GetFileVersionInfoSizeW",
    "GetFileVersionInfoW",      "VerFindFileA",
    "VerFindFileW",             "VerInstallFileA",
    "VerInstallFileW",          "VerLanguageNameA",
    "VerLanguageNameW",         "VerQueryValueA",
    "VerQueryValueW",
};
#define N_EXPORTS (sizeof(k_names) / sizeof(k_names[0]))

__attribute__((used)) FARPROC sc_real[N_EXPORTS];

static INT_PTR WINAPI missing_export(void) {
    SetLastError(ERROR_PROC_NOT_FOUND);
    return 0;
}

#define TRAMP(i, n)                                         \
    __asm__(".text\n"                                       \
            ".globl proxy_" #n "\n"                         \
            "proxy_" #n ":\n"                               \
            "\tjmp *sc_real+" #i "*8(%rip)\n");

TRAMP(0,  GetFileVersionInfoA)
TRAMP(1,  GetFileVersionInfoByHandle)
TRAMP(2,  GetFileVersionInfoExA)
TRAMP(3,  GetFileVersionInfoExW)
TRAMP(4,  GetFileVersionInfoSizeA)
TRAMP(5,  GetFileVersionInfoSizeExA)
TRAMP(6,  GetFileVersionInfoSizeExW)
TRAMP(7,  GetFileVersionInfoSizeW)
TRAMP(8,  GetFileVersionInfoW)
TRAMP(9,  VerFindFileA)
TRAMP(10, VerFindFileW)
TRAMP(11, VerInstallFileA)
TRAMP(12, VerInstallFileW)
TRAMP(13, VerLanguageNameA)
TRAMP(14, VerLanguageNameW)
TRAMP(15, VerQueryValueA)
TRAMP(16, VerQueryValueW)

static void load_real_version(void) {
    WCHAR path[MAX_PATH];
    UINT n = GetSystemDirectoryW(path, MAX_PATH);
    if (n == 0 || n > MAX_PATH - 16) lstrcpyW(path, L"C:\\Windows\\System32");
    lstrcatW(path, L"\\version.dll");
    HMODULE real = LoadLibraryW(path);
    for (unsigned i = 0; i < N_EXPORTS; i++) {
        FARPROC p = real ? GetProcAddress(real, k_names[i]) : NULL;
        sc_real[i] = p ? p : (FARPROC)missing_export;
    }
}
#endif /* CB_STANDALONE */

/* ================================================================== */
/*  settings + log                                                     */
/* ================================================================== */
enum { MODE_TINT, MODE_SYSTEM, MODE_FILE };

static WCHAR   g_dir[MAX_PATH];            /* <game>\CursorBeacon\ */
static HANDLE  g_log = INVALID_HANDLE_VALUE;

static int     g_enabled = 1;
static int     g_mode = MODE_TINT;
static BYTE    g_tr = 0xFF, g_tg = 0xEE, g_tb = 0x00;   /* tint colour */
static int     g_strength = 100;                          /* 0..100 */
#define SCALE_MAX   800                                   /* 8.0x; also in mcm/Plugin.cs and site/index.html */
#define CURSOR_MAX  256                                   /* px, outline included: bigger isn't safe on every GPU */
static int     g_scale100 = 100;                          /* 100 = 1.0x */
#define OUTLINE_MAX 8                                     /* px; also in mcm/Plugin.cs and site/index.html */
static int     g_outline;                                 /* px */
static BYTE    g_or, g_og, g_ob;                          /* outline colour */
static int     g_force_visible;
enum { PREVIEW_OFF, PREVIEW_EDITING, PREVIEW_ALWAYS };
static int     g_preview;                                 /* the preview panel, see below */
static WCHAR   g_file[MAX_PATH];                          /* Mode=file */
static int     g_file_size;
static HCURSOR g_fixed;                                   /* system/file modes */
static int     g_fixed_owned;                             /* loaded from a file */

static HWND    g_hwnd;
static WNDPROC g_orig;
static volatile HCURSOR g_last_mine;

static void tlog(const char *fmt, ...) {
    if (g_log == INVALID_HANDLE_VALUE) return;
    char buf[1024];
    SYSTEMTIME t;
    GetLocalTime(&t);
    int n = wsprintfA(buf, "[%02d:%02d:%02d] ", t.wHour, t.wMinute, t.wSecond);
    va_list ap;
    va_start(ap, fmt);
    n += wvsprintfA(buf + n, fmt, ap);
    va_end(ap);
    buf[n++] = '\r';
    buf[n++] = '\n';
    DWORD w;
    WriteFile(g_log, buf, n, &w, NULL);
}

static void path_in_dir(WCHAR *out, const WCHAR *name) {
    lstrcpyW(out, g_dir);
    lstrcatW(out, name);
}

static int hexval(WCHAR c) {
    if (c >= L'0' && c <= L'9') return c - L'0';
    if (c >= L'a' && c <= L'f') return c - L'a' + 10;
    if (c >= L'A' && c <= L'F') return c - L'A' + 10;
    return -1;
}

/* "#RRGGBB", "RRGGBB" or a few names */
static int parse_colour(const WCHAR *s, BYTE *r, BYTE *g, BYTE *b) {
    static const struct { const WCHAR *n; DWORD rgb; } names[] = {
        {L"yellow", 0xFFEE00}, {L"green", 0x00FF66}, {L"cyan", 0x00E6FF},
        {L"magenta", 0xFF28DC}, {L"pink", 0xFF6EC7}, {L"red", 0xFF2020},
        {L"orange", 0xFF8C00}, {L"white", 0xFFFFFF}, {L"blue", 0x2E7DFF},
        {L"lime", 0x9DFF00}, {L"black", 0x000000},
    };
    for (unsigned i = 0; i < sizeof names / sizeof names[0]; i++)
        if (lstrcmpiW(s, names[i].n) == 0) {
            *r = (BYTE)(names[i].rgb >> 16); *g = (BYTE)(names[i].rgb >> 8); *b = (BYTE)names[i].rgb;
            return 1;
        }
    if (*s == L'#') s++;
    int v[6];
    for (int i = 0; i < 6; i++) if ((v[i] = hexval(s[i])) < 0) return 0;
    *r = (BYTE)(v[0] * 16 + v[1]); *g = (BYTE)(v[2] * 16 + v[3]); *b = (BYTE)(v[4] * 16 + v[5]);
    return 1;
}

/* "1.5" -> 150 */
static int parse_x100(const WCHAR *s, int def) {
    int whole = 0, frac = 0, fd = 0, any = 0;
    while (*s == L' ') s++;
    while (*s >= L'0' && *s <= L'9') { whole = whole * 10 + (*s++ - L'0'); any = 1; }
    if (*s == L'.' || *s == L',') {
        s++;
        while (*s >= L'0' && *s <= L'9') {
            if (fd < 2) { frac = frac * 10 + (*s - L'0'); fd++; }
            s++; any = 1;
        }
    }
    if (!any) return def;
    if (fd == 1) frac *= 10;
    return whole * 100 + frac;
}

static int parse_int(const WCHAR *s) {
    int neg = 0, v = 0;
    while (*s == L' ') s++;
    if (*s == L'-') { neg = 1; s++; }
    while (*s >= L'0' && *s <= L'9') v = v * 10 + (*s++ - L'0');
    return neg ? -v : v;
}

static int clampi(int v, int lo, int hi) { return v < lo ? lo : v > hi ? hi : v; }

/* One setting, by its CursorBeacon.ini key. Takes effect on apply_settings(). */
static void set_value(const WCHAR *k, const WCHAR *v) {
    if      (!lstrcmpiW(k, L"Enabled"))      g_enabled = parse_int(v) != 0;
    else if (!lstrcmpiW(k, L"ForceVisible")) g_force_visible = parse_int(v) != 0;
    else if (!lstrcmpiW(k, L"Strength"))     g_strength = clampi(parse_int(v), 0, 100);
    else if (!lstrcmpiW(k, L"Outline"))      g_outline = clampi(parse_int(v), 0, OUTLINE_MAX);
    else if (!lstrcmpiW(k, L"Scale"))        g_scale100 = clampi(parse_x100(v, 100), 50, SCALE_MAX);
    else if (!lstrcmpiW(k, L"Color")) {
        if (!parse_colour(v, &g_tr, &g_tg, &g_tb)) {
            tlog("Couldn't read Color - using yellow");
            g_tr = 0xFF; g_tg = 0xEE; g_tb = 0x00;
        }
    }
    else if (!lstrcmpiW(k, L"OutlineColor")) {
        if (!parse_colour(v, &g_or, &g_og, &g_ob)) g_or = g_og = g_ob = 0;
    }
    else if (!lstrcmpiW(k, L"Mode"))
        g_mode = lstrcmpiW(v, L"system") == 0 ? MODE_SYSTEM
               : lstrcmpiW(v, L"file")   == 0 ? MODE_FILE : MODE_TINT;
    else if (!lstrcmpiW(k, L"File"))         lstrcpynW(g_file, v, MAX_PATH);
    else if (!lstrcmpiW(k, L"FileSize"))     g_file_size = clampi(parse_int(v), 0, 256);
    else if (!lstrcmpiW(k, L"Preview"))
        g_preview = !lstrcmpiW(v, L"always") || !lstrcmpiW(v, L"2") ? PREVIEW_ALWAYS
                  : !lstrcmpiW(v, L"whileediting") || !lstrcmpiW(v, L"1") ? PREVIEW_EDITING
                  : PREVIEW_OFF;
}

#ifdef CB_STANDALONE
static void load_config(void) {
    static const WCHAR *const keys[][2] = {
        {L"Enabled", L"1"}, {L"ForceVisible", L"0"}, {L"Strength", L"100"},
        {L"Outline", L"0"}, {L"Scale", L"1.0"}, {L"Color", L"#FFEE00"},
        {L"OutlineColor", L"#000000"}, {L"Mode", L"tint"}, {L"File", L""},
        {L"FileSize", L"0"},
    };
    WCHAR ini[MAX_PATH], v[MAX_PATH];
    path_in_dir(ini, L"CursorBeacon.ini");
    for (unsigned i = 0; i < sizeof keys / sizeof keys[0]; i++) {
        GetPrivateProfileStringW(L"Cursor", keys[i][0], keys[i][1], v, MAX_PATH, ini);
        set_value(keys[i][0], v);
    }
}
#endif

/* ================================================================== */
/*  cursor recolouring                                                 */
/* ================================================================== */
/* pixels are straight-alpha BGRA, top-down */
typedef struct { int w, h; DWORD *px; } Img;

static DWORD *read_bitmap32(HDC dc, HBITMAP bmp, int w, int h) {
    DWORD *buf = HeapAlloc(GetProcessHeap(), 0, (SIZE_T)w * h * 4);
    if (!buf) return NULL;
    BITMAPINFO bi;
    ZeroMemory(&bi, sizeof bi);
    bi.bmiHeader.biSize = sizeof bi.bmiHeader;
    bi.bmiHeader.biWidth = w;
    bi.bmiHeader.biHeight = -h;               /* top-down */
    bi.bmiHeader.biPlanes = 1;
    bi.bmiHeader.biBitCount = 32;
    bi.bmiHeader.biCompression = BI_RGB;
    if (!GetDIBits(dc, bmp, 0, h, buf, &bi, DIB_RGB_COLORS)) {
        HeapFree(GetProcessHeap(), 0, buf);
        return NULL;
    }
    return buf;
}

/* Decode any HCURSOR into straight-alpha BGRA. */
static int decode_cursor(HCURSOR c, Img *out, int *hx, int *hy) {
    ICONINFO ii;
    if (!GetIconInfo(c, &ii)) return 0;
    *hx = ii.xHotspot; *hy = ii.yHotspot;
    HDC dc = GetDC(NULL);
    BITMAP bm;
    int ok = 0;

    if (ii.hbmColor && GetObjectW(ii.hbmColor, sizeof bm, &bm)) {
        int w = bm.bmWidth, h = bm.bmHeight;
        DWORD *col = read_bitmap32(dc, ii.hbmColor, w, h);
        DWORD *msk = ii.hbmMask ? read_bitmap32(dc, ii.hbmMask, w, h) : NULL;
        if (col) {
            int has_alpha = 0;
            for (int i = 0; i < w * h; i++) if (col[i] >> 24) { has_alpha = 1; break; }
            if (!has_alpha)   /* old-style colour cursor: alpha from AND mask */
                for (int i = 0; i < w * h; i++) {
                    int transparent = msk && (msk[i] & 0xFFFFFF);
                    col[i] = transparent ? 0 : (col[i] | 0xFF000000);
                }
            out->w = w; out->h = h; out->px = col; ok = 1;
        }
        if (msk) HeapFree(GetProcessHeap(), 0, msk);
    } else if (ii.hbmMask && GetObjectW(ii.hbmMask, sizeof bm, &bm)) {
        /* monochrome: mask is AND (top) + XOR (bottom) */
        int w = bm.bmWidth, h = bm.bmHeight / 2;
        DWORD *m = read_bitmap32(dc, ii.hbmMask, w, h * 2);
        DWORD *px = m ? HeapAlloc(GetProcessHeap(), 0, (SIZE_T)w * h * 4) : NULL;
        if (px) {
            for (int i = 0; i < w * h; i++) {
                int a = (m[i] & 0xFFFFFF) != 0, x = (m[i + w * h] & 0xFFFFFF) != 0;
                if (a && !x)      px[i] = 0;                 /* transparent */
                else if (!a && x) px[i] = 0xFFFFFFFF;        /* white */
                else              px[i] = 0xFF000000;        /* black / inverted */
            }
            out->w = w; out->h = h; out->px = px; ok = 1;
        }
        if (m) HeapFree(GetProcessHeap(), 0, m);
    }
    ReleaseDC(NULL, dc);
    if (ii.hbmColor) DeleteObject(ii.hbmColor);
    if (ii.hbmMask) DeleteObject(ii.hbmMask);
    return ok;
}

static DWORD hash_img(const Img *im, int hx, int hy) {
    DWORD h = 2166136261u;
    h = (h ^ (DWORD)im->w) * 16777619u;
    h = (h ^ (DWORD)im->h) * 16777619u;
    h = (h ^ (DWORD)(hx << 16 | hy)) * 16777619u;
    for (int i = 0; i < im->w * im->h; i++) h = (h ^ im->px[i]) * 16777619u;
    return h;
}

#define A(p) ((p) >> 24)
#define R(p) (((p) >> 16) & 0xFF)
#define G(p) (((p) >> 8) & 0xFF)
#define B(p) ((p) & 0xFF)
#define PX(a, r, g, b) ((DWORD)(a) << 24 | (DWORD)(r) << 16 | (DWORD)(g) << 8 | (DWORD)(b))

/* Recolour keeping shading: brightness of each pixel (normalised so the
   brightest part of the cursor gets the full colour) times the tint colour.
   Dark outlines stay dark, bright bodies take the new colour. */
static void tint(Img *im) {
    int n = im->w * im->h, lmax = 1;
    for (int i = 0; i < n; i++) {
        DWORD p = im->px[i];
        if (A(p) < 32) continue;
        int l = (R(p) * 299 + G(p) * 587 + B(p) * 114) / 1000;
        if (l > lmax) lmax = l;
    }
    int s = g_strength;
    for (int i = 0; i < n; i++) {
        DWORD p = im->px[i];
        if (!A(p)) continue;
        int l = (R(p) * 299 + G(p) * 587 + B(p) * 114) / 1000;
        int ln = l * 255 / lmax; if (ln > 255) ln = 255;
        int r = g_tr * ln / 255, g = g_tg * ln / 255, b = g_tb * ln / 255;
        r = (R(p) * (100 - s) + r * s) / 100;
        g = (G(p) * (100 - s) + g * s) / 100;
        b = (B(p) * (100 - s) + b * s) / 100;
        im->px[i] = PX(A(p), r, g, b);
    }
}

/* bilinear resize in premultiplied space */
static int resize(Img *im, int nw, int nh) {
    DWORD *dst = HeapAlloc(GetProcessHeap(), 0, (SIZE_T)nw * nh * 4);
    if (!dst) return 0;
    for (int y = 0; y < nh; y++) {
        int fy = (int)(((long long)(2 * y + 1) * im->h * 256) / (2 * nh)) - 128;
        if (fy < 0) fy = 0;
        int y0 = fy >> 8, wy = fy & 255, y1 = y0 + 1 < im->h ? y0 + 1 : y0;
        for (int x = 0; x < nw; x++) {
            int fx = (int)(((long long)(2 * x + 1) * im->w * 256) / (2 * nw)) - 128;
            if (fx < 0) fx = 0;
            int x0 = fx >> 8, wx = fx & 255, x1 = x0 + 1 < im->w ? x0 + 1 : x0;
            DWORD q[4] = { im->px[y0 * im->w + x0], im->px[y0 * im->w + x1],
                           im->px[y1 * im->w + x0], im->px[y1 * im->w + x1] };
            int wt[4] = { (256 - wx) * (256 - wy), wx * (256 - wy), (256 - wx) * wy, wx * wy };
            long long sa = 0, sr = 0, sg = 0, sb = 0;
            for (int k = 0; k < 4; k++) {
                int a = A(q[k]);
                sa += (long long)a * wt[k];
                sr += (long long)R(q[k]) * a * wt[k];
                sg += (long long)G(q[k]) * a * wt[k];
                sb += (long long)B(q[k]) * a * wt[k];
            }
            int a = (int)(sa >> 16);
            dst[y * nw + x] = a ? PX(a, sr / sa, sg / sa, sb / sa) : 0;
        }
    }
    HeapFree(GetProcessHeap(), 0, im->px);
    im->px = dst; im->w = nw; im->h = nh;
    return 1;
}

/* add an r-pixel outline around the shape (canvas grows by r each side) */
static int outline(Img *im, int r) {
    int w = im->w, h = im->h, nw = w + 2 * r, nh = h + 2 * r;
    DWORD *dst = HeapAlloc(GetProcessHeap(), HEAP_ZERO_MEMORY, (SIZE_T)nw * nh * 4);
    if (!dst) return 0;
    int reach[OUTLINE_MAX + 1];                          /* the round brush: half-width of each row */
    for (int d = 0, dx = r; d <= r; d++) {
        while (dx * dx + d * d > r * r + r) dx--;
        reach[d] = dx;
    }
    for (int y = 0; y < nh; y++)
        for (int x = 0; x < nw; x++) {
            int sx = x - r, sy = y - r, oa = 0;
            DWORD s = (sx >= 0 && sy >= 0 && sx < w && sy < h) ? im->px[sy * w + sx] : 0;
            int as = A(s);
            if (as == 255) { dst[y * nw + x] = s; continue; }   /* solid: hides the outline */
            /* the strongest alpha under the brush; can stop at fully opaque */
            int v1 = sy + r < h ? sy + r : h - 1;
            for (int v = sy > r ? sy - r : 0; v <= v1 && oa < 255; v++) {
                int k = reach[v < sy ? sy - v : v - sy], u1 = sx + k < w ? sx + k : w - 1;
                for (int u = sx > k ? sx - k : 0; u <= u1 && oa < 255; u++) {
                    int a = A(im->px[v * w + u]);
                    if (a > oa) oa = a;
                }
            }
            int ao = oa * (255 - as) / 255;              /* outline under the cursor */
            int a = as + ao;
            if (!a) continue;
            int rr = (R(s) * as + g_or * ao) / a;
            int gg = (G(s) * as + g_og * ao) / a;
            int bb = (B(s) * as + g_ob * ao) / a;
            dst[y * nw + x] = PX(a, rr, gg, bb);
        }
    HeapFree(GetProcessHeap(), 0, im->px);
    im->px = dst; im->w = nw; im->h = nh;
    return 1;
}

/* The settings' look: tint, then size, then outline. Shared by the cursors the game shows and
   the preview panel, so the preview is exactly what the game gets. */
static void apply_look(Img *im, int *hx, int *hy) {
    tint(im);
    int s = g_scale100;
    if (s > 100) {                                       /* enlarge only as far as CURSOR_MAX allows */
        int fit = (CURSOR_MAX - 2 * g_outline) * 100 / (im->w > im->h ? im->w : im->h);
        if (s > fit) s = fit > 100 ? fit : 100;
    }
    if (s != 100) {
        int nw = (im->w * s + 50) / 100, nh = (im->h * s + 50) / 100;
        if (resize(im, nw, nh)) { *hx = *hx * s / 100; *hy = *hy * s / 100; }
    }
    if (g_outline && outline(im, g_outline)) { *hx += g_outline; *hy += g_outline; }
}

static HCURSOR build_cursor(const Img *im, int hx, int hy) {
    BITMAPV5HEADER bh;
    ZeroMemory(&bh, sizeof bh);
    bh.bV5Size = sizeof bh;
    bh.bV5Width = im->w;
    bh.bV5Height = -im->h;
    bh.bV5Planes = 1;
    bh.bV5BitCount = 32;
    bh.bV5Compression = BI_BITFIELDS;
    bh.bV5RedMask = 0x00FF0000; bh.bV5GreenMask = 0x0000FF00;
    bh.bV5BlueMask = 0x000000FF; bh.bV5AlphaMask = 0xFF000000;

    HDC dc = GetDC(NULL);
    void *bits = NULL;
    HBITMAP col = CreateDIBSection(dc, (BITMAPINFO *)&bh, DIB_RGB_COLORS, &bits, NULL, 0);
    ReleaseDC(NULL, dc);
    if (!col) return NULL;
    CopyMemory(bits, im->px, (SIZE_T)im->w * im->h * 4);

    int stride = ((im->w + 15) / 16) * 2;               /* WORD-aligned rows */
    BYTE *mbits = HeapAlloc(GetProcessHeap(), HEAP_ZERO_MEMORY, (SIZE_T)stride * im->h);
    if (mbits)
        for (int y = 0; y < im->h; y++)
            for (int x = 0; x < im->w; x++)
                if (A(im->px[y * im->w + x]) == 0) mbits[y * stride + x / 8] |= (BYTE)(0x80 >> (x % 8));
    HBITMAP msk = CreateBitmap(im->w, im->h, 1, 1, mbits);
    if (mbits) HeapFree(GetProcessHeap(), 0, mbits);

    ICONINFO ii;
    ii.fIcon = FALSE; ii.xHotspot = hx; ii.yHotspot = hy;
    ii.hbmMask = msk; ii.hbmColor = col;
    HCURSOR c = msk ? (HCURSOR)CreateIconIndirect(&ii) : NULL;
    DeleteObject(col);
    if (msk) DeleteObject(msk);
    return c;
}

/* cache: content hash -> our cursor. "mine" may equal the game's own
   cursor when recolouring failed, so we never retry it in a loop. */
#define CACHE_N 128
static struct { DWORD hash; HCURSOR mine; int owned; } g_cache[CACHE_N];
static int g_cache_next, g_made;

static int is_ours(HCURSOR c) {
    if (!c) return 0;
    if (c == g_fixed) return 1;
    for (int i = 0; i < CACHE_N; i++) if (g_cache[i].mine == c) return 1;
    return 0;
}

/* fast path: game cursor handle -> our cursor, re-checked every 500 ms
   (the game may call SetCursor every frame while the mouse moves) */
#define HMAP_N 32
static struct { HCURSOR game, mine; DWORD checked; } g_hmap[HMAP_N];
static int g_hmap_next;

static void forget_mine(HCURSOR mine) {
    for (int i = 0; i < HMAP_N; i++) if (g_hmap[i].mine == mine) g_hmap[i].game = NULL;
}

static HCURSOR tinted_for(HCURSOR game) {
    Img im; int hx, hy;
    if (!decode_cursor(game, &im, &hx, &hy)) return NULL;
    DWORD h = hash_img(&im, hx, hy);
    for (int i = 0; i < CACHE_N; i++)
        if (g_cache[i].mine && g_cache[i].hash == h) {
            HeapFree(GetProcessHeap(), 0, im.px);
            return g_cache[i].mine;
        }

    int ow = im.w, oh = im.h;
    apply_look(&im, &hx, &hy);
    HCURSOR mine = build_cursor(&im, hx, hy);
    HeapFree(GetProcessHeap(), 0, im.px);

    int slot = g_cache_next; g_cache_next = (g_cache_next + 1) % CACHE_N;
    if (g_cache[slot].owned && g_cache[slot].mine && g_cache[slot].mine != g_last_mine) {
        forget_mine(g_cache[slot].mine);
        DestroyCursor(g_cache[slot].mine);
    }
    g_cache[slot].hash = h;
    g_cache[slot].mine = mine ? mine : game;
    g_cache[slot].owned = mine != NULL;

    if (mine) {
        if (g_made++ < 40) tlog("Recoloured a game cursor (%dx%d -> %dx%d)", ow, oh, im.w, im.h);
        else if (g_made == 41) tlog("(further cursor messages suppressed)");
    } else {
        tlog("Couldn't recolour a cursor (error %lu) - leaving it as is", GetLastError());
    }
    return mine ? mine : game;
}

static CRITICAL_SECTION g_cs;

static volatile HCURSOR g_last_game;   /* the last cursor the game asked for: what the preview shows */

static HCURSOR tinted_fast(HCURSOR game) {
    DWORD now = GetTickCount();
    g_last_game = game;
    HCURSOR mine = NULL;
    EnterCriticalSection(&g_cs);
    for (int i = 0; i < HMAP_N; i++)
        if (g_hmap[i].game == game && now - g_hmap[i].checked < 500) { mine = g_hmap[i].mine; break; }
    if (!mine) {
        mine = tinted_for(game);
        if (mine) {
            int slot = -1;
            for (int i = 0; i < HMAP_N; i++) if (g_hmap[i].game == game) { slot = i; break; }
            if (slot < 0) { slot = g_hmap_next; g_hmap_next = (g_hmap_next + 1) % HMAP_N; }
            g_hmap[slot].game = game; g_hmap[slot].mine = mine; g_hmap[slot].checked = now;
        }
    }
    LeaveCriticalSection(&g_cs);
    return mine ? mine : game;
}

/* Make the current settings take effect: drop every recoloured cursor so the
   next one the game sets is rebuilt, and (re)load the system/file cursor.
   The cursor on screen is kept alive until the game replaces it. */
static void apply_settings(void) {
    EnterCriticalSection(&g_cs);
    for (int i = 0; i < CACHE_N; i++) {
        if (g_cache[i].owned && g_cache[i].mine && g_cache[i].mine != g_last_mine)
            DestroyCursor(g_cache[i].mine);
        g_cache[i].mine = NULL; g_cache[i].owned = 0; g_cache[i].hash = 0;
    }
    for (int i = 0; i < HMAP_N; i++) g_hmap[i].game = g_hmap[i].mine = NULL;

    if (g_fixed_owned && g_fixed && g_fixed != g_last_mine) DestroyCursor(g_fixed);
    g_fixed = NULL; g_fixed_owned = 0;
    if (g_mode == MODE_FILE) {
        WCHAR full[MAX_PATH];
        if (g_file[0] && (g_file[1] == L':' || g_file[0] == L'\\' || g_file[0] == L'/'))
            lstrcpyW(full, g_file);
        else path_in_dir(full, g_file);
        g_fixed = (HCURSOR)LoadImageW(NULL, full, IMAGE_CURSOR, g_file_size, g_file_size, LR_LOADFROMFILE);
        if (!g_fixed) g_fixed = LoadCursorFromFileW(full);
        if (g_fixed) g_fixed_owned = 1;
        else { tlog("Couldn't load cursor File - using tint mode"); g_mode = MODE_TINT; }
    }
    if (g_mode == MODE_SYSTEM) g_fixed = LoadCursorW(NULL, (LPCWSTR)IDC_ARROW);

    tlog("Enabled=%d Mode=%s Color=#%02X%02X%02X Strength=%d Scale=%d%% Outline=%d ForceVisible=%d",
         g_enabled, g_mode == MODE_TINT ? "tint" : g_mode == MODE_SYSTEM ? "system" : "file",
         g_tr, g_tg, g_tb, g_strength, g_scale100, g_outline, g_force_visible);
    LeaveCriticalSection(&g_cs);
}

/* what to show instead of a cursor the game asked for */
static HCURSOR replacement(HCURSOR game) {
    if (!game) return NULL;                       /* game hides the pointer: keep hidden */
    if (g_mode != MODE_TINT) return g_fixed;
    return is_ours(game) ? game : tinted_fast(game);
}

/* ================================================================== */
/*  SetCursor interception (import-table patch)                        */
/* ================================================================== */
/* The game calls SetCursor itself (e.g. on every mouse move). We redirect
   its SetCursor import to ours so every cursor it sets is recoloured
   before it reaches the screen. */
typedef HCURSOR (WINAPI *SetCursor_t)(HCURSOR);
static SetCursor_t real_SetCursor;
static HMODULE g_self;
static volatile LONG g_intercepts;

static HCURSOR WINAPI my_SetCursor(HCURSOR c) {
    if (!g_enabled) return real_SetCursor(c);
    HCURSOR want = replacement(c);
    if (!want && g_force_visible) want = g_mode == MODE_TINT ? g_last_mine : g_fixed;
    if (want) g_last_mine = want;
    if (InterlockedIncrement(&g_intercepts) == 1) tlog("Intercepting the game's SetCursor calls");
    return real_SetCursor(want);
}

static int patch_module_iat(HMODULE m) {
    BYTE *base = (BYTE *)m;
    IMAGE_DOS_HEADER *dos = (IMAGE_DOS_HEADER *)base;
    if (dos->e_magic != IMAGE_DOS_SIGNATURE) return 0;
    IMAGE_NT_HEADERS *nt = (IMAGE_NT_HEADERS *)(base + dos->e_lfanew);
    if (nt->Signature != IMAGE_NT_SIGNATURE) return 0;
    IMAGE_DATA_DIRECTORY dir = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
    if (!dir.VirtualAddress || !dir.Size) return 0;

    int patched = 0;
    for (IMAGE_IMPORT_DESCRIPTOR *imp = (IMAGE_IMPORT_DESCRIPTOR *)(base + dir.VirtualAddress);
         imp->Name; imp++) {
        IMAGE_THUNK_DATA *thunk = (IMAGE_THUNK_DATA *)(base + imp->FirstThunk);
        IMAGE_THUNK_DATA *names = imp->OriginalFirstThunk
                                ? (IMAGE_THUNK_DATA *)(base + imp->OriginalFirstThunk) : NULL;
        for (int i = 0; thunk[i].u1.Function; i++) {
            int hit = thunk[i].u1.Function == (ULONG_PTR)real_SetCursor;
            if (!hit && names && !IMAGE_SNAP_BY_ORDINAL(names[i].u1.Ordinal)) {
                IMAGE_IMPORT_BY_NAME *ibn = (IMAGE_IMPORT_BY_NAME *)(base + names[i].u1.AddressOfData);
                hit = lstrcmpA((const char *)ibn->Name, "SetCursor") == 0 &&
                      lstrcmpiA((const char *)(base + imp->Name), "user32.dll") == 0;
            }
            if (!hit) continue;
            DWORD old;
            if (VirtualProtect(&thunk[i].u1.Function, sizeof(ULONG_PTR), PAGE_READWRITE, &old)) {
                thunk[i].u1.Function = (ULONG_PTR)my_SetCursor;
                VirtualProtect(&thunk[i].u1.Function, sizeof(ULONG_PTR), old, &old);
                patched++;
            }
        }
    }
    return patched;
}

#define DONE_N 512
static HMODULE g_done[DONE_N];
static int g_done_n;

/* patch every non-system module once; call again later to catch DLLs loaded since */
static void patch_all_modules(void) {
    HMODULE mods[1024];
    DWORD need = 0;
    typedef BOOL (WINAPI *Enum_t)(HANDLE, HMODULE *, DWORD, LPDWORD);
    static Enum_t enum_mods;
    if (!enum_mods) enum_mods = (Enum_t)(void *)GetProcAddress(GetModuleHandleW(L"kernel32.dll"), "K32EnumProcessModules");
    if (!enum_mods) enum_mods = (Enum_t)(void *)GetProcAddress(LoadLibraryW(L"psapi.dll"), "EnumProcessModules");
    if (!enum_mods || !enum_mods(GetCurrentProcess(), mods, sizeof mods, &need)) return;
    int n = (int)(need / sizeof(HMODULE));
    if (n > 1024) n = 1024;

    WCHAR win[MAX_PATH];
    UINT wl = GetWindowsDirectoryW(win, MAX_PATH);

    for (int i = 0; i < n; i++) {
        HMODULE m = mods[i];
        if (m == g_self) continue;
        int seen = 0;
        for (int k = 0; k < g_done_n; k++) if (g_done[k] == m) { seen = 1; break; }
        if (seen) continue;
        if (g_done_n < DONE_N) g_done[g_done_n++] = m;

        WCHAR path[MAX_PATH];
        if (!GetModuleFileNameW(m, path, MAX_PATH)) continue;
        if (wl && CompareStringW(LOCALE_INVARIANT, NORM_IGNORECASE, path, wl, win, wl) == CSTR_EQUAL)
            continue;                               /* skip Windows/Wine system DLLs */
        int p = patch_module_iat(m);
        if (p) {
            const WCHAR *fn = path;
            for (const WCHAR *q = path; *q; q++) if (*q == L'\\' || *q == L'/') fn = q + 1;
            char a[MAX_PATH];
            WideCharToMultiByte(CP_UTF8, 0, fn, -1, a, sizeof a, NULL, NULL);
            tlog("Redirected SetCursor in %s", a);
        }
    }
}

/* ================================================================== */
/*  window subclass                                                    */
/* ================================================================== */
static LRESULT CALLBACK hook_proc(HWND h, UINT m, WPARAM w, LPARAM l) {
    if (m == WM_SETCURSOR && LOWORD(l) == HTCLIENT && g_enabled) {
        CallWindowProcW(g_orig, h, m, w, l);        /* the game picks its cursor */
        HCURSOR game = GetCursor();
        HCURSOR want = replacement(game);
        if (!want && g_force_visible) want = g_mode == MODE_TINT ? g_last_mine : g_fixed;
        if (want && want != game) real_SetCursor(want);
        if (want) g_last_mine = want;
        return TRUE;
    }
    return CallWindowProcW(g_orig, h, m, w, l);
}

struct find_ctx { DWORD pid; HWND best; int best_score; };

static BOOL CALLBACK find_cb(HWND h, LPARAM lp) {
    struct find_ctx *c = (struct find_ctx *)lp;
    DWORD pid = 0;
    GetWindowThreadProcessId(h, &pid);
    if (pid != c->pid || !IsWindowVisible(h) || GetWindow(h, GW_OWNER)) return TRUE;
    RECT r;
    GetClientRect(h, &r);
    int area = (r.right - r.left) * (r.bottom - r.top);
    if (area < 320 * 240) return TRUE;
    WCHAR cls[64];
    GetClassNameW(h, cls, 64);
    int score = area;
    if (lstrcmpW(cls, L"UnityWndClass") == 0) score += 0x40000000;
    if (score > c->best_score) { c->best = h; c->best_score = score; }
    return TRUE;
}

static void attach(HWND h) {
    WNDPROC prev = (WNDPROC)GetWindowLongPtrW(h, GWLP_WNDPROC);
    if (!prev) return;
    g_orig = prev;
    g_hwnd = h;
    SetLastError(0);
    if (!SetWindowLongPtrW(h, GWLP_WNDPROC, (LONG_PTR)hook_proc) && GetLastError()) {
        tlog("Failed to hook game window (error %lu)", GetLastError());
        g_hwnd = NULL;
        return;
    }
    WCHAR cls[64]; char a[64];
    GetClassNameW(h, cls, 64);
    WideCharToMultiByte(CP_UTF8, 0, cls, -1, a, sizeof a, NULL, NULL);
    tlog("Hooked game window (class %s)", a);
}

static DWORD WINAPI worker(LPVOID unused) {
    (void)unused;
    int hidden_ticks = 0, hinted = 0;
    DWORD start = GetTickCount(), last_scan = 0;
    for (;;) {
        DWORD now = GetTickCount();
        if (g_mode == MODE_TINT || g_mode == MODE_SYSTEM || g_mode == MODE_FILE) {
            DWORD every = now - start < 120000 ? 1000 : 10000;
            if (!last_scan || now - last_scan >= every) { patch_all_modules(); last_scan = now; }
        }
        if (!g_hwnd || !IsWindow(g_hwnd)) {
            if (g_hwnd) { tlog("Game window closed"); g_hwnd = NULL; }
            struct find_ctx c = { GetCurrentProcessId(), NULL, 0 };
            EnumWindows(find_cb, (LPARAM)&c);
            if (c.best) attach(c.best);
            Sleep(250);
            continue;
        }
        /* The game may switch cursor (e.g. hover over an enemy) without the
           mouse moving. If the visible pointer isn't one of ours, ask the
           window to pick again so it gets recoloured. */
        CURSORINFO ci;
        ZeroMemory(&ci, sizeof ci);
        ci.cbSize = sizeof ci;
        if (g_enabled && GetForegroundWindow() == g_hwnd && GetCursorInfo(&ci) &&
            WindowFromPoint(ci.ptScreenPos) == g_hwnd) {
            int hidden = !ci.hCursor || !(ci.flags & CURSOR_SHOWING);
            if ((!hidden && !is_ours(ci.hCursor)) || (hidden && g_force_visible && g_last_mine))
                PostMessageW(g_hwnd, WM_SETCURSOR, (WPARAM)g_hwnd, MAKELPARAM(HTCLIENT, WM_MOUSEMOVE));
            if (hidden && !g_force_visible) {
                if (++hidden_ticks == 66 * 20 && !hinted) {
                    tlog("Hint: the Windows pointer stayed hidden for 20 s while over the game. "
                         "If the game draws its own cursor in-engine, this mod can't recolour it.");
                    hinted = 1;
                }
            } else {
                hidden_ticks = 0;
            }
        }
        Sleep(15);
    }
    return 0;
}

/* ================================================================== */
/*  preview panel                                                      */
/* ================================================================== */
/* A small panel in the top-right corner of the game window while you change settings in
   DoW4 MCM (which can't draw colours itself): the cursor the game is showing, recoloured with
   the current settings on a dark and a light tile, swatches for the colour and the outline, and
   the web editor's address. Preview=whileediting shows it for a few seconds after each change,
   always keeps it up, off never shows it (CB_ShowPreview still can, for the MCM button), and
   CB_ShowPreview(0) hides it until the next change (the MCM "Hide preview" button).
   It's a topmost popup with its own thread: click-through, never takes focus, and hidden
   whenever the game isn't the active window. Not owned by the game window on purpose: a
   cross-thread owner would attach the two threads' input queues, so a hiccup here could stall
   the game's input. Plain GDI, no game or Unity code. */
#define PV_W        300
#define PV_PAD      12
#define PV_TILE     132
#define PV_ROW      26
#define PV_H        (40 + PV_TILE + 10 + 3 * PV_ROW + 30)
#define PV_EDIT_MS  6000

static HWND g_pv;
static volatile DWORD g_pv_until;              /* shown until this tick (while editing / button) */
static volatile LONG g_pv_hidden;              /* "Hide preview": hidden until the next change or Show */
static volatile LONG g_pv_dirty, g_pv_applies;
static HCURSOR g_pv_drawn;                     /* the game cursor last drawn */
static HFONT g_pv_title, g_pv_text, g_pv_small;

static int ticks_left(DWORD until) { return (LONG)(until - GetTickCount()) > 0; }

static void pv_fill(DWORD *px, int x, int y, int w, int h, DWORD c) {
    for (int j = y; j < y + h; j++)
        if (j >= 0 && j < PV_H)
            for (int i = x; i < x + w; i++)
                if (i >= 0 && i < PV_W) px[j * PV_W + i] = c;
}

/* nearest-neighbour zoom of a straight-alpha image, blended over what's there */
static void pv_blit(DWORD *px, int x0, int y0, const Img *im, int z) {
    for (int y = 0; y < im->h * z; y++) {
        int dy = y0 + y;
        if (dy < 0 || dy >= PV_H) continue;
        for (int x = 0; x < im->w * z; x++) {
            int dx = x0 + x;
            if (dx < 0 || dx >= PV_W) continue;
            DWORD s = im->px[(y / z) * im->w + x / z], d = px[dy * PV_W + dx];
            int a = A(s);
            if (!a) continue;
            px[dy * PV_W + dx] = PX(255, (R(s) * a + R(d) * (255 - a)) / 255,
                                    (G(s) * a + G(d) * (255 - a)) / 255,
                                    (B(s) * a + B(d) * (255 - a)) / 255);
        }
    }
}

static void pv_text(HDC dc, HFONT f, COLORREF c, int x, int y, int w, int h, const WCHAR *t, UINT fmt) {
    RECT r = { x, y, x + w, y + h };
    SelectObject(dc, f);
    SetTextColor(dc, c);
    DrawTextW(dc, t, -1, &r, fmt | DT_SINGLELINE | DT_VCENTER | DT_NOPREFIX | DT_END_ELLIPSIS);
}

static void pv_paint(HDC target) {
    BITMAPINFO bi;
    ZeroMemory(&bi, sizeof bi);
    bi.bmiHeader.biSize = sizeof bi.bmiHeader;
    bi.bmiHeader.biWidth = PV_W;
    bi.bmiHeader.biHeight = -PV_H;
    bi.bmiHeader.biPlanes = 1;
    bi.bmiHeader.biBitCount = 32;
    bi.bmiHeader.biCompression = BI_RGB;
    DWORD *px = NULL;
    HDC dc = CreateCompatibleDC(target);
    HBITMAP bmp = CreateDIBSection(target, &bi, DIB_RGB_COLORS, (void **)&px, NULL, 0);
    if (!dc || !bmp) { if (dc) DeleteDC(dc); if (bmp) DeleteObject(bmp); return; }
    HGDIOBJ old = SelectObject(dc, bmp);

    const DWORD panel = 0xFF15181C, edge = 0xFF3A4048, dark = 0xFF1E2328, light = 0xFFD8D2C4;
    pv_fill(px, 0, 0, PV_W, PV_H, edge);
    pv_fill(px, 1, 1, PV_W - 2, PV_H - 2, panel);
    int ty = 40, tx1 = PV_PAD, tx2 = PV_W - PV_PAD - PV_TILE;
    pv_fill(px, tx1, ty, PV_TILE, PV_TILE, dark);
    pv_fill(px, tx2, ty, PV_TILE, PV_TILE, light);

    /* the cursor, exactly as the game gets it, from the settings of this moment */
    WCHAR status[64] = L"";
    int enabled, mode, outl, strength, scale100;
    BYTE cr, cg, cb, orr, og, ob;
    Img im = { 0, 0, NULL };
    int hx, hy, have = 0;
    EnterCriticalSection(&g_cs);
    enabled = g_enabled; mode = g_mode; outl = g_outline; strength = g_strength; scale100 = g_scale100;
    cr = g_tr; cg = g_tg; cb = g_tb; orr = g_or; og = g_og; ob = g_ob;
    HCURSOR src = g_last_game ? g_last_game : LoadCursorW(NULL, (LPCWSTR)IDC_ARROW);
    g_pv_drawn = g_last_game;
    if (mode != MODE_TINT && g_fixed) have = decode_cursor(g_fixed, &im, &hx, &hy);
    else if (decode_cursor(src, &im, &hx, &hy)) { if (enabled) apply_look(&im, &hx, &hy); have = 1; }
    LeaveCriticalSection(&g_cs);

    if (have) {
        int w = im.w, h = im.h, big = w > h ? w : h;
        if (big > PV_TILE && resize(&im, w * PV_TILE / big, h * PV_TILE / big)) big = PV_TILE;   /* shrink to the tile */
        int z = big ? (PV_TILE - 12) / big : 1;
        if (z > 3) z = 3;
        if (z < 1) z = 1;
        int iw = im.w * z, ih = im.h * z;
        pv_blit(px, tx1 + (PV_TILE - iw) / 2, ty + (PV_TILE - ih) / 2, &im, z);
        pv_blit(px, tx2 + (PV_TILE - iw) / 2, ty + (PV_TILE - ih) / 2, &im, z);
        wsprintfW(status, L"%d\x00D7%d px%s", w, h, im.w < w ? L" \x00B7 shown smaller" : z > 1 ? (z == 2 ? L" \x00B7 shown 2\x00D7" : L" \x00B7 shown 3\x00D7") : L"");
        HeapFree(GetProcessHeap(), 0, im.px);
    } else {
        lstrcpyW(status, L"no cursor to show yet");
    }

    /* swatches */
    int ry = ty + PV_TILE + 10, sw = 18;
    pv_fill(px, PV_PAD, ry + 4, sw, sw, edge);
    pv_fill(px, PV_PAD + 1, ry + 5, sw - 2, sw - 2, PX(255, cr, cg, cb));
    if (outl) {
        pv_fill(px, PV_PAD, ry + PV_ROW + 4, sw, sw, edge);
        pv_fill(px, PV_PAD + 1, ry + PV_ROW + 5, sw - 2, sw - 2, PX(255, orr, og, ob));
    }
    GdiFlush();

    SetBkMode(dc, TRANSPARENT);
    const COLORREF fg = RGB(0xE6, 0xE6, 0xE6), muted = RGB(0x9A, 0xA3, 0xAD);
    pv_text(dc, g_pv_title, fg, PV_PAD, 8, PV_W - 2 * PV_PAD, 24,
            enabled ? L"CursorBeacon preview" : L"CursorBeacon preview (mod off)", DT_LEFT);
    pv_text(dc, g_pv_small, muted, PV_PAD, 8, PV_W - 2 * PV_PAD, 24, status, DT_RIGHT);

    WCHAR line[96];
    int lx = PV_PAD + sw + 8, lw = PV_W - lx - PV_PAD;
    if (mode == MODE_TINT)
        wsprintfW(line, L"Colour  #%02X%02X%02X  \x00B7  strength %d%%", cr, cg, cb, strength);
    else
        lstrcpyW(line, mode == MODE_SYSTEM ? L"Mode: system pointer (no colour)" : L"Mode: cursor file (no colour)");
    pv_text(dc, g_pv_text, fg, lx, ry, lw, PV_ROW, line, DT_LEFT);
    if (outl) wsprintfW(line, L"Outline  #%02X%02X%02X  \x00B7  %d px", orr, og, ob, outl);
    else lstrcpyW(line, L"Outline off");
    pv_text(dc, g_pv_text, outl ? fg : muted, outl ? lx : PV_PAD, ry + PV_ROW, outl ? lw : PV_W - 2 * PV_PAD, PV_ROW, line, DT_LEFT);
    wsprintfW(line, L"Size %d.%02d\x00D7", scale100 / 100, scale100 % 100);
    pv_text(dc, g_pv_text, fg, PV_PAD, ry + 2 * PV_ROW, PV_W - 2 * PV_PAD, PV_ROW, line, DT_LEFT);
    pv_text(dc, g_pv_small, muted, PV_PAD, PV_H - 28, PV_W - 2 * PV_PAD, 20,
            L"Web editor: barthol0.github.io/cursor-beacon-dow4", DT_LEFT);

    BitBlt(target, 0, 0, PV_W, PV_H, dc, 0, 0, SRCCOPY);
    SelectObject(dc, old);
    DeleteObject(bmp);
    DeleteDC(dc);
}

static LRESULT CALLBACK pv_proc(HWND h, UINT m, WPARAM w, LPARAM l) {
    switch (m) {
    case WM_PAINT: {
        PAINTSTRUCT ps;
        HDC dc = BeginPaint(h, &ps);
        pv_paint(dc);
        EndPaint(h, &ps);
        return 0;
    }
    case WM_ERASEBKGND: return 1;
    case WM_MOUSEACTIVATE: return MA_NOACTIVATE;
    case WM_NCHITTEST: return HTTRANSPARENT;
    }
    return DefWindowProcW(h, m, w, l);
}

static int pv_wanted(HWND game) {
    if (!game || !IsWindow(game) || IsIconic(game) || !IsWindowVisible(game)) return 0;
    if (GetForegroundWindow() != game) return 0;
    if (g_pv_hidden) return 0;                     /* the MCM "Hide preview" button, even in Always */
    if (ticks_left(g_pv_until)) return 1;          /* after a change, or the MCM button */
    return g_preview == PREVIEW_ALWAYS;
}

static void pv_tick(void) {
    HWND game = g_hwnd;
    if (!pv_wanted(game)) {
        if (g_pv && IsWindowVisible(g_pv)) ShowWindow(g_pv, SW_HIDE);
        return;
    }
    if (!g_pv) {
        g_pv = CreateWindowExW(WS_EX_TOPMOST | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE | WS_EX_LAYERED | WS_EX_TRANSPARENT,
                               L"CursorBeaconPreview", L"CursorBeacon preview", WS_POPUP,
                               0, 0, PV_W, PV_H, NULL, NULL, g_self, NULL);
        if (!g_pv) { tlog("Couldn't create the preview panel (error %lu)", GetLastError()); g_pv_until = 0; return; }
        SetLayeredWindowAttributes(g_pv, 0, 240, LWA_ALPHA);
        tlog("Preview panel created");
    }
    RECT rc;
    POINT pt = { 0, 0 };
    GetClientRect(game, &rc);
    ClientToScreen(game, &pt);
    int x = pt.x + rc.right - PV_W - 16, y = pt.y + 16;
    RECT now;
    GetWindowRect(g_pv, &now);
    if (!IsWindowVisible(g_pv) || now.left != x || now.top != y)
        SetWindowPos(g_pv, HWND_TOPMOST, x, y, PV_W, PV_H, SWP_NOACTIVATE | SWP_SHOWWINDOW);
    if (InterlockedExchange(&g_pv_dirty, 0) || g_pv_drawn != g_last_game)
        InvalidateRect(g_pv, NULL, FALSE);
}

static DWORD WINAPI pv_thread(LPVOID unused) {
    (void)unused;
    WNDCLASSW wc;
    ZeroMemory(&wc, sizeof wc);
    wc.lpfnWndProc = pv_proc;
    wc.hInstance = g_self;
    wc.lpszClassName = L"CursorBeaconPreview";
    RegisterClassW(&wc);
    g_pv_title = CreateFontW(-15, 0, 0, 0, FW_SEMIBOLD, 0, 0, 0, DEFAULT_CHARSET, 0, 0, ANTIALIASED_QUALITY, 0, L"Segoe UI");
    g_pv_text  = CreateFontW(-14, 0, 0, 0, FW_NORMAL,   0, 0, 0, DEFAULT_CHARSET, 0, 0, ANTIALIASED_QUALITY, 0, L"Segoe UI");
    g_pv_small = CreateFontW(-12, 0, 0, 0, FW_NORMAL,   0, 0, 0, DEFAULT_CHARSET, 0, 0, ANTIALIASED_QUALITY, 0, L"Segoe UI");
    SetTimer(NULL, 0, 120, NULL);
    MSG msg;
    while (GetMessageW(&msg, NULL, 0, 0) > 0) {
        if (msg.message == WM_TIMER && !msg.hwnd) { pv_tick(); continue; }
        DispatchMessageW(&msg);
    }
    return 0;
}

/* Start the panel's thread the first time it's needed. */
static void pv_ensure(void) {
    static volatile LONG started;
    if (InterlockedExchange(&started, 1)) return;
    HANDLE t = CreateThread(NULL, 0, pv_thread, NULL, 0, NULL);
    if (t) CloseHandle(t);
}

/* After the settings changed: redraw, and in "while editing" mode show for a few seconds.
   A real edit also undoes "Hide preview". The plugin's first apply is just loading the
   settings, not an edit. */
static void pv_settings_changed(void) {
    InterlockedExchange(&g_pv_dirty, 1);
    if (InterlockedIncrement(&g_pv_applies) > 1) {
        InterlockedExchange(&g_pv_hidden, 0);
        if (g_preview == PREVIEW_EDITING) g_pv_until = GetTickCount() + PV_EDIT_MS;
    }
    if (g_preview != PREVIEW_OFF || ticks_left(g_pv_until)) pv_ensure();
}

/* ================================================================== */
/*  entry points                                                       */
/* ================================================================== */
static void ensure_worker(void) {
    static volatile LONG started;
    if (InterlockedExchange(&started, 1)) return;
    HANDLE t = CreateThread(NULL, 0, worker, NULL, 0, NULL);
    if (t) CloseHandle(t);
}

/* Change one setting by its CursorBeacon.ini key, e.g. CB_Set(L"Color", L"#00E1FF").
   Nothing changes on screen until CB_Apply. */
CB_API void WINAPI CB_Set(const WCHAR *key, const WCHAR *value) {
    if (!key || !value) return;
    EnterCriticalSection(&g_cs);
    set_value(key, value);
    LeaveCriticalSection(&g_cs);
}

/* Apply the settings changed with CB_Set. Safe to call any time. */
CB_API void WINAPI CB_Apply(void) {
    apply_settings();
    if (g_enabled) ensure_worker();
    pv_settings_changed();
}

/* Show the preview panel for ms milliseconds, whatever Preview says (the MCM "Show preview"
   button). It still only shows while the game is the active window.
   ms = 0 hides it right away (the "Hide preview" button), even with Preview=always, until the
   next settings change or the next CB_ShowPreview(ms > 0). */
CB_API void WINAPI CB_ShowPreview(int ms) {
    if (ms <= 0) {
        g_pv_until = 0;
        InterlockedExchange(&g_pv_hidden, 1);
        return;                                    /* the panel's timer hides it within 120 ms */
    }
    if (ms > 600000) ms = 600000;
    InterlockedExchange(&g_pv_hidden, 0);
    g_pv_until = GetTickCount() + (DWORD)ms;
    InterlockedExchange(&g_pv_dirty, 1);
    pv_ensure();
}

CB_API const char *WINAPI CB_Version(void) { return CB_VERSION; }

BOOL WINAPI DllMain(HINSTANCE inst, DWORD reason, LPVOID reserved) {
    (void)reserved;
    if (reason != DLL_PROCESS_ATTACH) return TRUE;
    DisableThreadLibraryCalls(inst);
    g_self = inst;
    InitializeCriticalSection(&g_cs);
#ifdef CB_STANDALONE
    load_real_version();
#endif
    real_SetCursor = (SetCursor_t)(void *)GetProcAddress(GetModuleHandleW(L"user32.dll"), "SetCursor");
    if (!real_SetCursor) real_SetCursor = SetCursor;

    DWORD n = GetModuleFileNameW(inst, g_dir, MAX_PATH);
    while (n > 0 && g_dir[n - 1] != L'\\' && g_dir[n - 1] != L'/') n--;
    g_dir[n] = 0;
#ifdef CB_STANDALONE
    lstrcatW(g_dir, L"CursorBeacon\\");               /* <game>\CursorBeacon\ */
    CreateDirectoryW(g_dir, NULL);
#endif                                               /* MCM: the plugin's own folder */

    WCHAR logp[MAX_PATH];
    path_in_dir(logp, L"CursorBeacon.log");
    g_log = CreateFileW(logp, GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS,
                        FILE_ATTRIBUTE_NORMAL, NULL);
    tlog("CursorBeacon 1.2.1 loaded");

#ifdef CB_STANDALONE
    tlog("Standalone build, settings from CursorBeacon.ini");
    load_config();
    apply_settings();
    if (!g_enabled) { tlog("Disabled in CursorBeacon.ini"); return TRUE; }
    ensure_worker();
#else
    tlog("MCM build, waiting for settings from the BepInEx plugin");
    g_enabled = 0;                                    /* until the plugin's first CB_Apply */
#endif
    return TRUE;
}
