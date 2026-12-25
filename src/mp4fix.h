// Windows can't open many fragmented (DASH / YouTube style) MP4s. This rewrites one as an ordinary MP4:
// same compressed video, new index, no re-encoding. Audio is left behind because Lowkey never plays it.
namespace mp4 {
typedef unsigned long long u64;
struct Sample { u64 off; UINT32 size, dur; int cts; bool key; };
struct Box { u64 at, body, end; UINT32 type; };
constexpr UINT32 T(const char (&s)[5]) { return (UINT32)(BYTE)s[0] << 24 | (UINT32)(BYTE)s[1] << 16 | (UINT32)(BYTE)s[2] << 8 | (BYTE)s[3]; }
static UINT32 r32(const BYTE* p) { return (UINT32)p[0] << 24 | (UINT32)p[1] << 16 | (UINT32)p[2] << 8 | p[3]; }
static u64 r64(const BYTE* p) { return (u64)r32(p) << 32 | r32(p + 4); }
static bool next(const BYTE* d, u64& a, u64 end, Box& b) {
    if (a + 8 > end) return false;
    u64 n = r32(d + a), h = 8; if (n == 1) { if (a + 16 > end) return false; n = r64(d + a + 8); h = 16; } else if (!n) n = end - a;
    if (n < h || n > end - a) return false;
    b = {a, a + h, a + n, r32(d + a + 4)}; a += n; return true;
}
static bool child(const BYTE* d, const Box& p, UINT32 t, Box& o) { u64 a = p.body; while (next(d, a, p.end, o)) if (o.type == t) return true; return false; }
struct Out {
    vector<BYTE> v; vector<size_t> open;
    void u32(UINT32 x) { for (int s = 24; s >= 0; s -= 8) v.push_back((BYTE)(x >> s)); }
    void raw(const BYTE* p, u64 n) { v.insert(v.end(), p, p + n); }
    void begin(UINT32 t) { open.push_back(v.size()); u32(0); u32(t); }
    void put(size_t at, UINT32 x) { for (int i = 0; i < 4; i++) v[at + i] = (BYTE)(x >> (24 - 8 * i)); }
    void end() { size_t a = open.back(); open.pop_back(); put(a, (UINT32)(v.size() - a)); }
};
struct Map {
    HANDLE f = INVALID_HANDLE_VALUE, m = nullptr; const BYTE* d = nullptr; u64 n = 0;
    Map(const wstring& p) {
        f = CreateFileW(p.c_str(), GENERIC_READ, FILE_SHARE_READ, nullptr, OPEN_EXISTING, 0, nullptr); LARGE_INTEGER z;
        if (f == INVALID_HANDLE_VALUE || !GetFileSizeEx(f, &z) || z.QuadPart < 16) return;
        m = CreateFileMappingW(f, nullptr, PAGE_READONLY, 0, 0, nullptr); if (m) d = (const BYTE*)MapViewOfFile(m, FILE_MAP_READ, 0, 0, 0); if (d) n = z.QuadPart;
    }
    ~Map() { if (d) UnmapViewOfFile(d); if (m) CloseHandle(m); if (f != INVALID_HANDLE_VALUE) CloseHandle(f); }
};
static bool fragmented(const wstring& p) {
    wstring e = ext(p); if (e != L".mp4" && e != L".m4v" && e != L".mov") return false;
    Map f(p); if (!f.d) return false; u64 a = 0; Box b, x;
    while (next(f.d, a, f.n, b)) if (b.type == T("moov")) return child(f.d, b, T("mvex"), x);
    return false;
}
static bool rewrite(const wstring& from, const wstring& to) {
    Map f(from); const BYTE* d = f.d; if (!d) return false;
    Box moov = {}, b, mvhd, mvex, trak = {}, tkhd, mdia, mdhd, hdlr, minf, vmhd, dinf, stbl, stsd; u64 a = 0;
    while (next(d, a, f.n, b)) if (b.type == T("moov")) moov = b;
    if (!moov.end || !child(d, moov, T("mvhd"), mvhd) || !child(d, moov, T("mvex"), mvex)) return false;
    bool found = false; a = moov.body;
    while (!found && next(d, a, moov.end, b)) if (b.type == T("trak") && child(d, b, T("mdia"), mdia) && child(d, mdia, T("hdlr"), hdlr) && hdlr.end - hdlr.body >= 12 && r32(d + hdlr.body + 8) == T("vide")) { trak = b; found = true; }
    if (!found || !child(d, trak, T("tkhd"), tkhd) || !child(d, mdia, T("mdhd"), mdhd) || !child(d, mdia, T("minf"), minf) || !child(d, minf, T("vmhd"), vmhd) || !child(d, minf, T("dinf"), dinf) || !child(d, minf, T("stbl"), stbl) || !child(d, stbl, T("stsd"), stsd)) return false;
    bool tk1 = d[tkhd.body] == 1, md1 = d[mdhd.body] == 1, mv1 = d[mvhd.body] == 1;
    if (tkhd.end - tkhd.body < (tk1 ? 96u : 84u) || mdhd.end - mdhd.body < (md1 ? 32u : 20u) || mvhd.end - mvhd.body < (mv1 ? 32u : 20u)) return false;
    UINT32 id = r32(d + tkhd.body + (tk1 ? 20 : 12)), scale = r32(d + mdhd.body + (md1 ? 20 : 12)), mscale = r32(d + mvhd.body + (mv1 ? 20 : 12)), dDur = 0, dSize = 0, dFlags = 0;
    if (!scale) return false;
    a = mvex.body; while (next(d, a, mvex.end, b)) if (b.type == T("trex") && b.end - b.body >= 24 && r32(d + b.body + 4) == id) { dDur = r32(d + b.body + 12); dSize = r32(d + b.body + 16); dFlags = r32(d + b.body + 20); }
    vector<Sample> s; u64 total = 0, bytes = 0; a = 0; Box moof;
    while (next(d, a, f.n, moof)) if (moof.type == T("moof")) {
        u64 q = moof.body; Box traf;
        while (next(d, q, moof.end, traf)) if (traf.type == T("traf")) {
            Box h; if (!child(d, traf, T("tfhd"), h) || h.end - h.body < 8 || r32(d + h.body + 4) != id) continue;
            UINT32 fl = r32(d + h.body) & 0xFFFFFF, du = dDur, sz = dSize, sf = dFlags; u64 base = moof.at, p = h.body + 8;
            UINT32 need = (fl & 1 ? 8 : 0) + (fl & 2 ? 4 : 0) + (fl & 8 ? 4 : 0) + (fl & 16 ? 4 : 0) + (fl & 32 ? 4 : 0); if (p + need > h.end) return false;
            if (fl & 1) { base = r64(d + p); p += 8; } if (fl & 2) p += 4; if (fl & 8) { du = r32(d + p); p += 4; } if (fl & 16) { sz = r32(d + p); p += 4; } if (fl & 32) sf = r32(d + p);
            u64 off = base, w = traf.body; Box t;
            while (next(d, w, traf.end, t)) if (t.type == T("trun")) {
                if (t.end - t.body < 8) return false;
                UINT32 tf = r32(d + t.body) & 0xFFFFFF, n = r32(d + t.body + 4), first = sf; p = t.body + 8;
                if (p + (tf & 1 ? 4 : 0) + (tf & 4 ? 4 : 0) > t.end) return false;
                if (tf & 1) { off = base + (INT64)(INT32)r32(d + p); p += 4; } if (tf & 4) { first = r32(d + p); p += 4; }
                UINT32 each = (tf & 0x100 ? 4 : 0) + (tf & 0x200 ? 4 : 0) + (tf & 0x400 ? 4 : 0) + (tf & 0x800 ? 4 : 0);
                if (n > 4000000 || (u64)n * each > t.end - p) return false;
                for (UINT32 i = 0; i < n; i++) {
                    Sample x = {off, sz, du, 0, false}; UINT32 g = !i && (tf & 4) ? first : sf;
                    if (tf & 0x100) { x.dur = r32(d + p); p += 4; } if (tf & 0x200) { x.size = r32(d + p); p += 4; } if (tf & 0x400) { g = r32(d + p); p += 4; } if (tf & 0x800) { x.cts = (int)r32(d + p); p += 4; }
                    x.key = !(g & 0x10000); if (off > f.n || x.size > f.n - off) return false;
                    off += x.size; total += x.dur; bytes += x.size; s.push_back(x);
                }
            }
        }
    }
    if (s.empty() || total > 0xFFFFFFFFull || bytes > 0xFFF00000ull) return false;
    int lead = s[0].cts; for (auto& x : s) lead = std::min(lead, x.cts);                       // start at zero, keep frame order
    Out o; o.begin(T("ftyp")); o.u32(T("isom")); o.u32(512); o.u32(T("isom")); o.u32(T("iso2")); o.u32(T("avc1")); o.u32(T("mp41")); o.end();
    UINT32 mdur = (UINT32)(total * mscale / scale);
    auto header = [&](const Box& x, bool v1, int at, UINT32 dur) { size_t z = o.v.size(); o.raw(d + x.at, x.end - x.at); size_t k = z + (x.body - x.at) + at; if (v1) { o.put(k, 0); o.put(k + 4, dur); } else o.put(k, dur); };
    o.begin(T("moov")); header(mvhd, mv1, mv1 ? 24 : 16, mdur);
    o.begin(T("trak")); header(tkhd, tk1, tk1 ? 28 : 20, mdur);
    o.begin(T("mdia")); header(mdhd, md1, md1 ? 24 : 16, (UINT32)total); o.raw(d + hdlr.at, hdlr.end - hdlr.at);
    o.begin(T("minf")); o.raw(d + vmhd.at, vmhd.end - vmhd.at); o.raw(d + dinf.at, dinf.end - dinf.at);
    o.begin(T("stbl")); o.raw(d + stsd.at, stsd.end - stsd.at);
    auto runs = [&](UINT32 t, auto val) {
        o.begin(t); o.u32(0); size_t c = o.v.size(); o.u32(0); UINT32 k = 0;
        for (size_t i = 0; i < s.size();) { size_t j = i; while (j < s.size() && val(s[j]) == val(s[i])) j++; o.u32((UINT32)(j - i)); o.u32(val(s[i])); k++; i = j; }
        o.put(c, k); o.end();
    };
    runs(T("stts"), [](const Sample& x) { return x.dur; });
    runs(T("ctts"), [&](const Sample& x) { return (UINT32)(x.cts - lead); });
    o.begin(T("stss")); o.u32(0); size_t c = o.v.size(), keys = 0; o.u32(0); for (size_t i = 0; i < s.size(); i++) if (s[i].key || !i) { o.u32((UINT32)i + 1); keys++; } o.put(c, (UINT32)keys); o.end();
    const UINT32 PER = 30; UINT32 chunks = (UINT32)((s.size() + PER - 1) / PER), tail = (UINT32)(s.size() - (size_t)(chunks - 1) * PER);
    o.begin(T("stsc")); o.u32(0); if (chunks == 1 || tail == PER) { o.u32(1); o.u32(1); o.u32(chunks == 1 ? tail : PER); o.u32(1); } else { o.u32(2); o.u32(1); o.u32(PER); o.u32(1); o.u32(chunks); o.u32(tail); o.u32(1); } o.end();
    o.begin(T("stsz")); o.u32(0); o.u32(0); o.u32((UINT32)s.size()); for (auto& x : s) o.u32(x.size); o.end();
    o.begin(T("stco")); o.u32(0); o.u32(chunks); size_t co = o.v.size(); for (UINT32 i = 0; i < chunks; i++) o.u32(0); o.end();
    o.end(); o.end(); o.end(); o.end(); o.end();
    u64 pos = o.v.size() + 8; if (pos + bytes > 0xFFFFFFFFull) return false;
    for (size_t i = 0; i < s.size(); i++) { if (i % PER == 0) o.put(co + i / PER * 4, (UINT32)pos); pos += s[i].size; }
    o.u32((UINT32)bytes + 8); o.u32(T("mdat"));
    wstring tmp = to + L".part"; HANDLE h = CreateFileW(tmp.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, 0, nullptr); if (h == INVALID_HANDLE_VALUE) return false;
    DWORD w; bool ok = WriteFile(h, o.v.data(), (DWORD)o.v.size(), &w, nullptr) && w == o.v.size();
    for (size_t i = 0; ok && i < s.size();) {                                                  // neighbours in the source go out in one write
        size_t j = i; u64 n = 0; while (j < s.size() && s[j].off == s[i].off + n && n < (64u << 20)) n += s[j++].size;
        if (j == i) j++;
        ok = !n || (WriteFile(h, d + s[i].off, (DWORD)n, &w, nullptr) && w == n); i = j;
    }
    CloseHandle(h);
    if (ok) ok = MoveFileExW(tmp.c_str(), to.c_str(), MOVEFILE_REPLACE_EXISTING);
    if (!ok) DeleteFileW(tmp.c_str());
    return ok;
}
}
