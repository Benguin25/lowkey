// The Lowkey window. Everything here (Direct2D, thumbnails, previews) exists only while the window is open.
#include <d2d1.h>
#include <d2d1helper.h>
#include <dwrite.h>
#define WM_THUMB (WM_APP + 10)
#define WM_ADDED (WM_APP + 11)
#ifndef WM_DPICHANGED
#define WM_DPICHANGED 0x02E0
#endif
static const UINT TW = 480, TH = 270;                   // thumbnail size
enum { H_NONE, H_CARD, H_REMOVE, H_ADD, H_FOLDER, H_MODE, H_MON, H_TOGGLE, H_PAUSE, H_SHUF, H_SHUFNOW, H_TAB, H_FX, H_SLIDE, H_RESET, H_VIEW, H_STAR, H_POOL, H_UPDATE, H_SEARCH, H_CHIP, H_MORE, H_CLEAR };
static const int SHUF[] = {0, 1, 5, 15, 30, 60}; static const wchar_t* SHUFN[] = {L"Off", L"Startup", L"5 min", L"15 min", L"30 min", L"1 hour"};

struct Card { wstring path, title, kind; vector<UINT32> px; bool dirty = false; int state = 0; Tune tune; Info info; bool seen = false; ComPtr<ID2D1Bitmap> bmp; };  // state 0 loading, 1 ok, -1 failed
static wstring hourName(int h) { return std::to_wstring(h % 12 ? h % 12 : 12) + (h < 12 ? L" AM" : L" PM"); }
struct Hit { D2D1_RECT_F r; int id, i; };

// ------------------------------------------------ thumbnail + hover preview thread
struct Thumbs {
    HANDLE th = nullptr, ev = nullptr; std::atomic<bool> quit{false}; std::atomic<int> hover{-1};
    CRITICAL_SECTION cs; vector<Card>* cards; HWND ui;
    bool grab(Gpu& g, Source& s, ID3D11RenderTargetView* rtv, ID3D11Texture2D* rt, ID3D11Texture2D* st, int i, bool first) {
        s.show(g);
        if (!s.srv) return false;
        Tune tu; EnterCriticalSection(&cs); if (i < (int)cards->size()) tu = (*cards)[i].tune; LeaveCriticalSection(&cs);
        float ta = (float)TW / TH, sa = (float)s.w / s.h, vw = sa > ta ? ta / sa : 1, vh = sa > ta ? 1 : sa / ta;
        blit(g, rtv, (float)TW, (float)TH, (1 - vw) / 2, (1 - vh) / 2, vw, vh, s, tu); s.speed = tu.speed;
        g.ctx->CopyResource(st, rt);
        D3D11_MAPPED_SUBRESOURCE m; if (FAILED(g.ctx->Map(st, 0, D3D11_MAP_READ, 0, &m))) return false;
        EnterCriticalSection(&cs);
        if (i < (int)cards->size()) {
            Card& c = (*cards)[i]; c.px.resize(TW * TH);
            for (UINT y = 0; y < TH; y++) memcpy(&c.px[y * TW], (BYTE*)m.pData + y * m.RowPitch, TW * 4);
            c.dirty = true; if (first) c.state = 1;
        }
        LeaveCriticalSection(&cs);
        g.ctx->Unmap(st, 0); PostMessageW(ui, WM_THUMB, i, 0);
        return true;
    }
    static Source* openFor(Gpu& g, const wstring& p) {
        Source* s;
        if (isShader(p)) { auto sh = new Shader(1920, 1080); sh->t = 21; s = sh; } else if (isImage(p)) s = new Picture; else s = new Video;
        if (!s->open(g, p)) { delete s; return nullptr; }
        if (isVideo(p)) { auto v = (Video*)s; for (int k = 0; k < 45 && v->pts < 10000000; k++) if (!v->read()) break; }   // skip fade-ins
        return s;
    }
    void run() {
        Gpu g; ComPtr<ID3D11Texture2D> rt, st; ComPtr<ID3D11RenderTargetView> rtv;
        if (!initGpu(g)) return;
        D3D11_TEXTURE2D_DESC d = {}; d.Width = TW; d.Height = TH; d.MipLevels = d.ArraySize = 1; d.Format = DXGI_FORMAT_B8G8R8A8_UNORM; d.SampleDesc.Count = 1;
        d.BindFlags = D3D11_BIND_RENDER_TARGET; g.dev->CreateTexture2D(&d, nullptr, &rt); if (!rt) return;
        g.dev->CreateRenderTargetView(rt.Get(), nullptr, &rtv);
        d.BindFlags = 0; d.Usage = D3D11_USAGE_STAGING; d.CPUAccessFlags = D3D11_CPU_ACCESS_READ; g.dev->CreateTexture2D(&d, nullptr, &st); if (!st) return;
        Source* live = nullptr; int liveIdx = -1; double due = 0, shown = 0;
        while (!quit) {
            int hv = hover;
            if (hv != liveIdx) {
                delete live; live = nullptr; liveIdx = -1;
                if (hv >= 0) {
                    WaitForSingleObject(ev, 180);                                      // only preview when the mouse settles
                    if (quit || hover != hv) continue;
                    wstring p; EnterCriticalSection(&cs); if (hv < (int)cards->size() && (*cards)[hv].state >= 0) p = (*cards)[hv].path; LeaveCriticalSection(&cs);
                    if (!p.empty()) live = openFor(g, p);
                    liveIdx = hv; due = now(); shown = 0;
                }
            }
            if (live) {
                double t = now();
                if (due <= t) {
                    if (t - shown > 0.030) { if (!grab(g, *live, rtv.Get(), rt.Get(), st.Get(), liveIdx, true)) { delete live; live = nullptr; continue; } shown = t; }
                    double n = live->next(g); if (n < 0) { delete live; live = nullptr; continue; }
                    due += n; if (due < now() - 0.2) due = now();
                }
                double left = due - now(); if (left > 0.001) WaitForSingleObject(ev, (DWORD)(left * 1000));
                continue;
            }
            int todo = -1; wstring p;
            EnterCriticalSection(&cs);
            for (int pass = 0; pass < 2; pass++) for (size_t i = 0; i < cards->size() && todo < 0; i++) if (!(*cards)[i].state && (pass || (*cards)[i].seen)) { todo = (int)i; p = (*cards)[i].path; }       // what's on screen first
            LeaveCriticalSection(&cs);
            if (todo < 0) { WaitForSingleObject(ev, INFINITE); continue; }
            Source* s = openFor(g, p); bool ok = s && grab(g, *s, rtv.Get(), rt.Get(), st.Get(), todo, true); delete s;
            if (!ok) { EnterCriticalSection(&cs); (*cards)[todo].state = -1; LeaveCriticalSection(&cs); PostMessageW(ui, WM_THUMB, todo, 0); }
        }
        delete live;
    }
    static DWORD WINAPI entry(void* p) { CoInitializeEx(nullptr, COINIT_MULTITHREADED); MFStartup(MF_VERSION, MFSTARTUP_LITE); ((Thumbs*)p)->run(); MFShutdown(); CoUninitialize(); return 0; }
    void start(HWND h, vector<Card>* c) { ui = h; cards = c; quit = false; hover = -1; ev = CreateEventW(nullptr, FALSE, FALSE, nullptr); th = CreateThread(nullptr, 0, entry, this, 0, nullptr); SetThreadPriority(th, THREAD_PRIORITY_BELOW_NORMAL); }
    void stop() { if (!th) return; quit = true; SetEvent(ev); WaitForSingleObject(th, INFINITE); CloseHandle(th); CloseHandle(ev); th = nullptr; }
    void setHover(int i) { if (hover.exchange(i) != i && ev) SetEvent(ev); }
};

static wstring prettyName(const wstring& p) {
    if (p == BUILTIN) return L"Blocky Night";
    wstring s = baseName(p); size_t d = s.find_last_of(L'.'); if (d != wstring::npos) s.resize(d);
    for (size_t i = 1; i + 1 < s.size(); i++) if (s[i] == L'x' && iswdigit(s[i - 1]) && iswdigit(s[i + 1])) {       // drop "1920x1080"
        size_t a = i, b = i + 1; while (a > 0 && iswdigit(s[a - 1])) a--; while (b < s.size() && iswdigit(s[b])) b++;
        if (i - a >= 3 && b - i > 3) { s.erase(a, b - a); break; }
    }
    for (auto& c : s) if (c == L'-' || c == L'_' || c == L'.') c = L' ';
    wstring o; for (wchar_t c : s) if (c != L' ' || (!o.empty() && o.back() != L' ')) o += c;
    while (!o.empty() && o.back() == L' ') o.pop_back();
    if (o.empty()) return baseName(p);
    o[0] = towupper(o[0]); return o;
}
static wstring kindOf(const wstring& p) { return isShader(p) ? L"Live scene" : isVideo(p) ? L"Video" : ext(p) == L".gif" ? L"GIF" : L"Image"; }

// ------------------------------------------------ the window
static ULONGLONG started = GetTickCount64();
struct UI {
    bool updateReady = false;
    HWND h = nullptr; float sc = 1, W = 0, H = 0;
    ComPtr<ID2D1Factory> d2; ComPtr<IDWriteFactory> dw; ComPtr<ID2D1HwndRenderTarget> rt; ComPtr<ID2D1SolidColorBrush> br;
    ComPtr<IDWriteTextFormat> fTitle, fBody, fBold, fSmall;
    vector<Card> cards; Thumbs thumbs; vector<Hit> hits; int hotId = 0, hotI = 0, sel = 0, focus = -1; bool down = false, tracking = false, dropping = false;
    float scroll = 0, scrollTo = 0, maxScroll = 0, tog[4] = {}, fx[3] = {}, gridTop = 0; int tab = 0, drag = -1; Filter flt; bool typing = false, swallow = false; int naming = -1; wstring name; struct Chip { wstring label, tag; int own; }; vector<Chip> chips; int fits = 0; vector<int> view; D2D1_RECT_F track[4] = {}; int cols = 1; float cardH = 1; int adding = 0;
    wstring toast; double toastEnd = 0; double lastTick = 0;

    static D2D1_COLOR_F rgb(UINT c, float a = 1) { return D2D1::ColorF(c, a); }
    enum : UINT { BG = 0x14151C, PANEL = 0x1D1F29, LINE = 0x2E3140, TXT = 0xF1F2F7, DIM = 0xA0A5B8, ACC = 0x5FD6B0, INK = 0x0C1F19 };
    ID2D1SolidColorBrush* b(UINT c, float a = 1) { br->SetColor(rgb(c, a)); return br.Get(); }
    void box(float x, float y, float w, float hh, float r, UINT c, float a = 1) { rt->FillRoundedRectangle(D2D1::RoundedRect(D2D1::RectF(x, y, x + w, y + hh), r, r), b(c, a)); }
    void ring(float x, float y, float w, float hh, float r, UINT c, float t, float a = 1) { rt->DrawRoundedRectangle(D2D1::RoundedRect(D2D1::RectF(x, y, x + w, y + hh), r, r), b(c, a), t); }
    void text(const wstring& s, IDWriteTextFormat* f, float x, float y, float w, float hh, UINT c, int align = 0, float a = 1) {
        f->SetTextAlignment(align == 1 ? DWRITE_TEXT_ALIGNMENT_CENTER : align == 2 ? DWRITE_TEXT_ALIGNMENT_TRAILING : DWRITE_TEXT_ALIGNMENT_LEADING);
        rt->DrawText(s.c_str(), (UINT32)s.size(), f, D2D1::RectF(x, y, x + w, y + hh), b(c, a), D2D1_DRAW_TEXT_OPTIONS_CLIP);
    }
    void line(float x0, float y0, float x1, float y1, UINT c, float t) { rt->DrawLine(D2D1::Point2F(x0, y0), D2D1::Point2F(x1, y1), b(c), t); }
    void picture(ID2D1Bitmap* bm, float x, float y, float w, float hh, float r, float sx, float sy, float sw, float sh, float a = 1) {
        ComPtr<ID2D1BitmapBrush> bb;
        auto m = D2D1::Matrix3x2F::Translation(-sx, -sy) * D2D1::Matrix3x2F::Scale(w / sw, hh / sh) * D2D1::Matrix3x2F::Translation(x, y);
        if (SUCCEEDED(rt->CreateBitmapBrush(bm, D2D1::BitmapBrushProperties(), D2D1::BrushProperties(a, m), &bb))) rt->FillRoundedRectangle(D2D1::RoundedRect(D2D1::RectF(x, y, x + w, y + hh), r, r), bb.Get());
    }
    void hit(float x, float y, float w, float hh, int id, int i = 0) { hits.push_back({D2D1::RectF(x, y, x + w, y + hh), id, i}); }
    bool hot(int id, int i = 0) { return hotId == id && hotI == i; }
    void format(float size, DWRITE_FONT_WEIGHT w, ComPtr<IDWriteTextFormat>& f) {
        dw->CreateTextFormat(L"Segoe UI", nullptr, w, DWRITE_FONT_STYLE_NORMAL, DWRITE_FONT_STRETCH_NORMAL, size, L"en-us", &f);
        if (!f) return;
        f->SetWordWrapping(DWRITE_WORD_WRAPPING_NO_WRAP); f->SetParagraphAlignment(DWRITE_PARAGRAPH_ALIGNMENT_CENTER);
        ComPtr<IDWriteInlineObject> e; DWRITE_TRIMMING t = {DWRITE_TRIMMING_GRANULARITY_CHARACTER, 0, 0};
        if (SUCCEEDED(dw->CreateEllipsisTrimmingSign(f.Get(), &e))) f->SetTrimming(&t, e.Get());
    }
    void star(float cx, float cy, float r, UINT c, bool fill) {
        ComPtr<ID2D1PathGeometry> g; ComPtr<ID2D1GeometrySink> k; d2->CreatePathGeometry(&g); if (!g || FAILED(g->Open(&k))) return;
        for (int i = 0; i < 10; i++) { float a = i * 0.628319f, q = i % 2 ? r * 0.45f : r; auto p = D2D1::Point2F(cx + q * sinf(a), cy - q * cosf(a)); if (!i) k->BeginFigure(p, D2D1_FIGURE_BEGIN_FILLED); else k->AddLine(p); }
        k->EndFigure(D2D1_FIGURE_END_CLOSED); k->Close(); if (fill) rt->FillGeometry(g.Get(), b(c)); else rt->DrawGeometry(g.Get(), b(c), 1.4f);
    }
    void segs(float x, float y, const vector<const wchar_t*>& names, const vector<float>& ws, int on, int id, bool strong, UINT bg) {
        float w = 0; for (float v : ws) w += v; box(x - 3, y, w + 6, 32, 9, bg);
        for (size_t i = 0; i < names.size(); i++) { bool o = on == (int)i; if (o) box(x, y + 3, ws[i], 26, 7, strong ? ACC : 0x3A3F53); else if (hot(id, (int)i)) box(x, y + 3, ws[i], 26, 7, 0xFFFFFF, 0.05f); text(names[i], fSmall.Get(), x, y + 3, ws[i], 26, o ? (strong ? INK : TXT) : DIM, 1); hit(x, y + 3, ws[i], 26, id, (int)i); x += ws[i]; }
    }
    wstring current() { return mode == 1 && sel < (int)screens.size() && screens.size() > 1 ? screens[sel]->path : common; }
    float* knob(Tune& t, int i) { return i == 0 ? &t.speed : i == 1 ? &t.bright : i == 2 ? &t.sat : &t.hue; }
    static void range(int i, float& lo, float& mid, float& hi) { lo = i == 0 ? 0.25f : i == 1 ? 0.3f : i == 2 ? 0 : -180; mid = i == 3 ? 0 : 1; hi = i == 1 ? 1.5f : i == 3 ? 180 : 2; }
    void slide(float x) {
        wstring p = current(); Tune& t = note(p).tune; float lo, mid, hi; range(drag, lo, mid, hi); float f = saturatef((x - track[drag].left) / std::max(1.f, track[drag].right - track[drag].left)); if (fabsf(f - 0.5f) < 0.025f) f = 0.5f;
        *knob(t, drag) = f < 0.5f ? lo + (mid - lo) * f * 2 : mid + (hi - mid) * (f - 0.5f) * 2; applyTune(); redraw();
    }
    static float saturatef(float v) { return std::max(0.f, std::min(1.f, v)); }
    void tuned() { wstring p = current(); saveNote(p); int i = find(p); if (i >= 0) { EnterCriticalSection(&thumbs.cs); cards[i].tune = note(p).tune; if (cards[i].state > 0) cards[i].state = 0; LeaveCriticalSection(&thumbs.cs); if (thumbs.ev) SetEvent(thumbs.ev); } redraw(); }
    bool target() {
        if (rt) return true;
        RECT r; GetClientRect(h, &r); if (r.right < 1 || r.bottom < 1) return false;
        auto p = D2D1::RenderTargetProperties(D2D1_RENDER_TARGET_TYPE_DEFAULT, D2D1::PixelFormat(DXGI_FORMAT_B8G8R8A8_UNORM, D2D1_ALPHA_MODE_IGNORE), 96 * sc, 96 * sc);
        if (FAILED(d2->CreateHwndRenderTarget(p, D2D1::HwndRenderTargetProperties(h, D2D1::SizeU(r.right, r.bottom)), &rt))) return false;
        rt->CreateSolidColorBrush(rgb(0), &br); rt->SetTextAntialiasMode(D2D1_TEXT_ANTIALIAS_MODE_GRAYSCALE);
        for (auto& c : cards) { c.bmp.Reset(); c.dirty = !c.px.empty(); }
        return !!br;
    }
    ID2D1Bitmap* image(int i) {
        if (i < 0) return nullptr;
        EnterCriticalSection(&thumbs.cs); Card& c = cards[i];
        if (c.dirty && !c.px.empty()) {
            if (!c.bmp) rt->CreateBitmap(D2D1::SizeU(TW, TH), nullptr, 0, D2D1::BitmapProperties(D2D1::PixelFormat(DXGI_FORMAT_B8G8R8A8_UNORM, D2D1_ALPHA_MODE_IGNORE)), &c.bmp);
            if (c.bmp) c.bmp->CopyFromMemory(nullptr, c.px.data(), TW * 4);
            c.dirty = false;
        }
        LeaveCriticalSection(&thumbs.cs); return c.bmp.Get();
    }
    int find(const wstring& p) { for (size_t i = 0; i < cards.size(); i++) if (!_wcsicmp(cards[i].path.c_str(), p.c_str())) return (int)i; return -1; }

    void reload() {                                               // re-read the library, keeping thumbnails we already have
        thumbs.stop(); vector<Card> old; old.swap(cards);
        for (auto& p : library()) {
            Card c; c.path = p; c.title = prettyName(p); c.kind = kindOf(p);
            for (auto& o : old) if (o.path == p && o.state) { c = std::move(o); break; }
            c.tune = note(p).tune; c.info = info(p); if (isShader(p)) c.kind = c.info.music ? L"Music" : L"Live scene";
            cards.push_back(std::move(c));
        }
        focus = -1; thumbs.start(h, &cards); redraw();
    }
    float wide(const wstring& s, IDWriteTextFormat* f) { ComPtr<IDWriteTextLayout> l; DWRITE_TEXT_METRICS m = {}; if (SUCCEEDED(dw->CreateTextLayout(s.c_str(), (UINT32)s.size(), f, 2000, 40, &l))) l->GetMetrics(&m); return ceilf(m.widthIncludingTrailingWhitespace); }
    vector<wstring> allTags() { std::map<wstring, int> n; for (auto& c : cards) for (auto& t : c.info.tags) n[t]++; vector<std::pair<int, wstring>> v; for (auto& i : n) v.push_back({-i.second, i.first}); std::sort(v.begin(), v.end()); vector<wstring> o; for (auto& i : v) o.push_back(i.second); return o; }       // most used first
    void refilter() { focus = -1; scroll = scrollTo = 0; redraw(); }
    bool chipOn(const Chip& c) { return c.own >= 0 ? flt.own[c.own] : flt.has(c.tag); }
    void flipChip(int i) { if (i < 0 || i >= (int)chips.size()) return; if (chips[i].own >= 0) flt.own[chips[i].own] = !flt.own[chips[i].own]; else flt.flip(chips[i].tag); refilter(); }
    int countWith(const Chip& c) { Filter f = flt; if (c.own >= 0) f.own[c.own] = true; else if (!f.has(c.tag)) f.tags.push_back(c.tag); int n = 0; for (auto& k : cards) n += f.match(k.info, note(k.path)); return n; }
    void setTag(int i, const wstring& t) { auto v = cards[i].info.tags; auto a = std::find(v.begin(), v.end(), t); if (a == v.end()) v.push_back(t); else v.erase(a); saveTags(cards[i].path, v); cards[i].info = info(cards[i].path); bag.clear(); redraw(); }
    void endNaming(bool keep) { int i = naming; naming = -1; if (keep && i >= 0 && i < (int)cards.size()) for (auto& t : splitTags(name)) if (std::find(cards[i].info.tags.begin(), cards[i].info.tags.end(), t) == cards[i].info.tags.end()) { setTag(i, t); say(L"Tagged " + cards[i].title + L" \u201C" + tagName(t) + L"\u201D."); } name.clear(); redraw(); }
    void paintSearch(float x, float y, float w) {
        bool nm = naming >= 0 && naming < (int)cards.size(), on = typing || nm; wstring lead = nm ? L"New tag: " : L"", v = nm ? name : flt.find; box(x, y, w, 32, 9, on || hot(H_SEARCH) ? 0x272A37 : PANEL); if (on) ring(x + .5f, y + .5f, w - 1, 31, 9, ACC, 1.2f);
        rt->DrawEllipse(D2D1::Ellipse(D2D1::Point2F(x + 16, y + 14.5f), 4.6f, 4.6f), b(on ? ACC : DIM), 1.5f); line(x + 19.5f, y + 18, x + 23, y + 21.5f, on ? ACC : DIM, 1.5f);
        float tx = x + 32, tw = w - 42 - (v.empty() || nm ? 0 : 20); hit(x, y, w, 32, H_SEARCH);
        if (v.empty() && !on) text(L"Search or just start typing", fSmall.Get(), tx, y, tw, 31, DIM);
        else { if (nm) { text(lead, fSmall.Get(), tx, y, 60, 31, ACC); tx += 54; tw -= 54; } float full = wide(v, fSmall.Get()), off = std::max(0.f, full + 3 - tw); rt->PushAxisAlignedClip(D2D1::RectF(tx, y, tx + tw, y + 32), D2D1_ANTIALIAS_MODE_ALIASED); text(v, fSmall.Get(), tx - off, y, full + 8, 31, TXT); if (on) line(tx - off + full + 1.5f, y + 8, tx - off + full + 1.5f, y + 24, ACC, 1.3f); rt->PopAxisAlignedClip(); }
        if (!v.empty() && !nm) { float cx = x + w - 16, cy = y + 16; UINT c = hot(H_CLEAR, 1) ? TXT : DIM; line(cx - 4, cy - 4, cx + 4, cy + 4, c, 1.5f); line(cx + 4, cy - 4, cx - 4, cy + 4, c, 1.5f); hit(cx - 12, y, 26, 32, H_CLEAR, 1); }
    }
    void paintChips(float x, float y, float end) {
        static const wchar_t* O[] = {L"Favourites", L"Day list", L"Night list"}; chips.clear(); for (int i = 0; i < 3; i++) chips.push_back({O[i], L"", i}); for (auto& t : allTags()) chips.push_back({tagName(t), t, -1});
        if (flt.any()) { float w = 58; end -= w; bool o = hot(H_CLEAR, 0); text(L"Clear all", fSmall.Get(), end, y, w, 32, o ? TXT : ACC, 2); hit(end, y, w, 32, H_CLEAR, 0); end -= 10; }
        vector<float> ws; float sum = 0; for (auto& c : chips) { ws.push_back(wide(c.label, fSmall.Get()) + 22); sum += ws.back() + 6; }
        fits = 0; float room = sum - 6 <= end - x ? end : end - 84; for (float at = x; fits < (int)chips.size() && at + ws[fits] <= room; fits++) at += ws[fits] + 6;
        int hidden = 0; for (int i = 0; i < (int)chips.size(); i++) {
            bool on = chipOn(chips[i]); if (i >= fits) { hidden += on; continue; } bool none = !on && !countWith(chips[i]);
            box(x, y + 2, ws[i], 28, 14, on ? ACC : hot(H_CHIP, i) ? 0x333748 : PANEL); text(chips[i].label, fSmall.Get(), x, y + 2, ws[i], 27, on ? INK : none ? 0x5F647A : TXT, 1); hit(x, y + 2, ws[i], 28, H_CHIP, i); x += ws[i] + 6;
        }
        if (fits < (int)chips.size()) { wstring s = hidden ? L"More (" + std::to_wstring(hidden) + L")" : L"More"; float w = wide(s, fSmall.Get()) + 34; box(x, y + 2, w, 28, 14, hidden ? ACC : hot(H_MORE) ? 0x333748 : PANEL); text(s, fSmall.Get(), x + 11, y + 2, w - 28, 27, hidden ? INK : TXT); UINT c = hidden ? INK : DIM; line(x + w - 19, y + 14, x + w - 15, y + 18, c, 1.5f); line(x + w - 15, y + 18, x + w - 11, y + 14, c, 1.5f); hit(x, y + 2, w, 28, H_MORE); }
    }
    void moreMenu() { HMENU m = CreatePopupMenu(); for (int i = fits; i < (int)chips.size(); i++) AppendMenuW(m, MF_STRING | (chipOn(chips[i]) ? MF_CHECKED : 0), i + 1, chips[i].label.c_str()); POINT p; GetCursorPos(&p); int id = TrackPopupMenu(m, TPM_RETURNCMD, p.x, p.y, 0, h, nullptr); DestroyMenu(m); if (id) flipChip(id - 1); }
    void redraw() { if (h) InvalidateRect(h, nullptr, FALSE); }
    void say(const wstring& s) { toast = s; toastEnd = now() + 5; if (h) SetTimer(h, 2, 5100, nullptr); redraw(); }

    // ---- drawing
    void toggleRow(float x, float y, float w, int id, int i, float k, bool on, const wchar_t* t, const wchar_t* sub) {
        if (hot(id, i)) box(x - 10, y, w + 20, 46, 8, 0xFFFFFF, 0.05f);
        text(t, fBody.Get(), x, y + 4, w - 52, 20, TXT); text(sub, fSmall.Get(), x, y + 23, w - 52, 17, DIM);
        float tx = x + w - 40, ty = y + 13;
        box(tx, ty, 40, 20, 10, 0x4A4E62); if (k > 0) box(tx, ty, 40, 20, 10, ACC, k);
        rt->FillEllipse(D2D1::Ellipse(D2D1::Point2F(tx + 10 + 20 * k, ty + 10), 7, 7), b(on ? INK : 0xE8EAF2));
        hit(x - 10, y, w + 20, 46, id, i);
    }
    void button(float x, float y, float w, int id, const wchar_t* t, bool primary) {
        bool o = hot(id); if (primary) box(x, y, w, 34, 8, o ? 0x7FE6C4 : ACC); else { box(x, y, w, 34, 8, o ? 0x333748 : 0x272A37); }
        text(t, fBold.Get(), x, y, w, 34, primary ? INK : TXT, 1); hit(x, y, w, 34, id);
    }
    void paintMonitors(float x, float y, float w, float hh) {
        box(x, y, w, hh, 14, PANEL); int n = (int)screens.size(); float top = y + 16;
        text(n > 1 ? L"Your monitors" : L"Your monitor", fTitle.Get(), x + 20, top, 180, 30, TXT);
        if (n > 1) {
            static const wchar_t* names[] = {L"Same on all", L"One each", L"Stretch"}; float bw = 92, sx = x + w - 20 - bw * 3;
            box(sx - 3, top - 1, bw * 3 + 6, 32, 9, BG);
            for (int i = 0; i < 3; i++) {
                bool on = mode == i; if (on) box(sx + bw * i, top + 2, bw, 26, 7, 0x3A3F53); else if (hot(H_MODE, i)) box(sx + bw * i, top + 2, bw, 26, 7, 0xFFFFFF, 0.05f);
                text(names[i], fSmall.Get(), sx + bw * i, top + 2, bw, 26, on ? TXT : DIM, 1); hit(sx + bw * i, top + 2, bw, 26, H_MODE, i);
            }
        }
        if (!n) return;
        float ax = x + 24, ay = y + 62, aw = w - 48, ah = hh - 62 - 44, dwid = (float)(desk.right - desk.left), dh = (float)(desk.bottom - desk.top);
        float s = std::min(aw / dwid, ah / dh), ox = ax + (aw - dwid * s) / 2, oy = ay + (ah - dh * s) / 2;
        for (int i = 0; i < n; i++) {
            const RECT& r = screens[i]->rc; float mx = ox + (r.left - desk.left) * s + 3, my = oy + (r.top - desk.top) * s + 3, mw = (r.right - r.left) * s - 6, mh = (r.bottom - r.top) * s - 6;
            box(mx, my, mw, mh, 6, BG); ID2D1Bitmap* bm = image(find(screens[i]->path));
            if (bm) {
                bool st = screens[i]->span; float tw = st ? dwid : (float)(r.right - r.left), thh = st ? dh : (float)(r.bottom - r.top), ta = tw / thh, sa = (float)TW / TH;
                float vw = TW * (sa > ta ? ta / sa : 1), vh = TH * (sa > ta ? 1 : sa / ta), fx = st ? (r.left - desk.left) / tw : 0, fy = st ? (r.top - desk.top) / thh : 0;
                picture(bm, mx, my, mw, mh, 6, (TW - vw) / 2 + vw * fx, (TH - vh) / 2 + vh * fy, vw * (r.right - r.left) / tw, vh * (r.bottom - r.top) / thh, paused ? 0.45f : 1);
            }
            bool on = mode == 1 && n > 1 && sel == i;
            if (on) ring(mx - 1, my - 1, mw + 2, mh + 2, 7, ACC, 2.5f); else ring(mx, my, mw, mh, 6, hot(H_MON, i) ? 0x8A90A8 : 0x3A3E50, 1);
            if (n > 1) { box(mx + 8, my + 8, 22, 22, 6, 0x000000, 0.6f); text(std::to_wstring(i + 1), fBold.Get(), mx + 8, my + 8, 22, 21, 0xFFFFFF, 1); hit(mx, my, mw, mh, H_MON, i); }
        }
        wstring cap = n < 2 ? L"Pick a wallpaper below." : mode == 0 ? L"Pick a wallpaper below and every monitor shows it." : mode == 1 ? L"Choosing for monitor " + std::to_wstring(sel + 1) + L". Click another monitor to switch." : L"Pick a wallpaper below and it spreads across all your monitors.";
        text(cap, fSmall.Get(), x + 20, y + hh - 36, w - 40, 20, DIM, 1);
    }
    void paintSettings(float x, float y, float w, float hh) {
        box(x, y, w, hh, 14, PANEL); float ix = x + 20, iw = w - 40;
        int playing = 0; for (auto s : screens) if (!holdAll && !s->covered) playing++;
        text(paused ? L"Paused" : playing ? L"Playing" : L"Asleep", fTitle.Get(), ix, y + 12, iw - 50, 26, TXT);
        text(paused ? L"Showing a still frame" : playing == (int)screens.size() ? L"On every monitor" : playing ? L"Covered monitors are asleep" : L"Nothing visible, using no power", fSmall.Get(), ix, y + 37, iw - 50, 18, DIM);
        float cx = x + w - 38, cy = y + 34; rt->FillEllipse(D2D1::Ellipse(D2D1::Point2F(cx, cy), 18, 18), b(hot(H_PAUSE) ? 0x7FE6C4 : ACC));
        if (paused) { ComPtr<ID2D1PathGeometry> g; ComPtr<ID2D1GeometrySink> k; d2->CreatePathGeometry(&g); if (g && SUCCEEDED(g->Open(&k))) { k->BeginFigure(D2D1::Point2F(cx - 5, cy - 7), D2D1_FIGURE_BEGIN_FILLED); k->AddLine(D2D1::Point2F(cx + 8, cy)); k->AddLine(D2D1::Point2F(cx - 5, cy + 7)); k->EndFigure(D2D1_FIGURE_END_CLOSED); k->Close(); rt->FillGeometry(g.Get(), b(INK)); } }
        else { box(cx - 6, cy - 7, 4, 14, 1, INK); box(cx + 2, cy - 7, 4, 14, 1, INK); }
        hit(cx - 20, cy - 20, 40, 40, H_PAUSE);
        line(ix, y + 66, x + w - 20, y + 66, LINE, 1);
        segs(ix + 3, y + 74, {L"General", L"Effects", L"Adjust"}, {(iw - 6) / 3, (iw - 6) / 3, (iw - 6) / 3}, tab, H_TAB, false, BG);
        float ty = y + 112;
        if (tab == 0) {
            toggleRow(ix, ty, iw, H_TOGGLE, 0, tog[0], pauseCovered, L"Sleep when covered", L"Stops behind your windows");
            toggleRow(ix, ty + 47, iw, H_TOGGLE, 1, tog[1], pauseGames, L"Sleep during games", L"Any fullscreen app stops them all");
            toggleRow(ix, ty + 94, iw, H_TOGGLE, 2, tog[2], limit30, L"Limit to 30 fps", L"Half the work for 60 fps wallpapers");
            toggleRow(ix, ty + 141, iw, H_TOGGLE, 3, tog[3], autoOn, L"Start with Windows", L"Opens quietly in the tray");
        } else if (tab == 1) {
            toggleRow(ix, ty, iw, H_FX, 0, fx[0], reactAudio, L"React to music", L"Hears your PC's sound, never the mic");
            toggleRow(ix, ty + 47, iw, H_FX, 1, fx[1], reactMouse, L"React to the mouse", L"Scenes lean and move with it");
            toggleRow(ix, ty + 94, iw, H_FX, 2, fx[2], fades, L"Smooth fades", L"Blend from one wallpaper to the next");
        } else {
            wstring p = current(); Tune t = note(p).tune; text(prettyName(p), fBold.Get(), ix, ty + 1, iw - 60, 24, TXT); bool plain = t == Tune();
            text(L"Reset", fSmall.Get(), ix + iw - 50, ty + 1, 50, 24, plain ? 0x5A5F75 : hot(H_RESET) ? TXT : ACC, 2); if (!plain) hit(ix + iw - 50, ty + 1, 50, 24, H_RESET);
            static const wchar_t* nm[] = {L"Speed", L"Brightness", L"Colour", L"Tint"}; bool still = isImage(p) && ext(p) != L".gif";
            for (int i = 0; i < 4; i++) {
                float sy = ty + 32 + i * 39, lo, mid, hi, v = *knob(t, i); range(i, lo, mid, hi); float f = v < mid ? (v - lo) / (mid - lo) / 2 : 0.5f + (v - mid) / (hi - mid) / 2, a = i == 0 && still ? 0.35f : 1; wchar_t s[24]; if (i == 0) swprintf(s, 24, L"%.2fx", v); else if (i == 3) swprintf(s, 24, L"%+.0f\u00B0", v); else swprintf(s, 24, L"%.0f%%", v * 100);
                text(nm[i], fSmall.Get(), ix, sy, 120, 18, DIM, 0, a); text(s, fSmall.Get(), ix + iw - 70, sy, 70, 18, TXT, 2, a);
                track[i] = D2D1::RectF(ix + 7, sy + 19, ix + iw - 7, sy + 33); float kx = track[i].left + (track[i].right - track[i].left) * f, cx2 = (track[i].left + track[i].right) / 2; box(ix, sy + 24, iw, 4, 2, 0x4A4E62, a); box(std::min(kx, cx2), sy + 24, fabsf(kx - cx2), 4, 2, ACC, a);
                rt->FillEllipse(D2D1::Ellipse(D2D1::Point2F(kx, sy + 26), drag == i || hot(H_SLIDE, i) ? 8.f : 7.f, drag == i || hot(H_SLIDE, i) ? 8.f : 7.f), b(0xE8EAF2, a)); if (a == 1) hit(ix, sy + 14, iw, 24, H_SLIDE, i);
            }
        }
    }
    void paint() {
        PAINTSTRUCT ps; BeginPaint(h, &ps);
        if (target()) {
            rt->BeginDraw(); rt->SetTransform(D2D1::Matrix3x2F::Identity()); rt->Clear(rgb(BG)); hits.clear();
            D2D1_SIZE_F z = rt->GetSize(); W = z.width; H = z.height; const float P = 24, SW = 300, TOPH = 312;
            float y = P + TOPH + 16, yc = y + 43, y2 = yc + 41; gridTop = y2 + 45;
            view.clear(); for (int i = 0; i < (int)cards.size(); i++) if (flt.match(cards[i].info, note(cards[i].path))) view.push_back(i);
            // library grid first, so the header can sit on top of scrolled cards
            float gw = W - P * 2, gap = 16; cols = std::max(2, (int)((gw + gap) / (218 + gap))); float cw = (gw - gap * (cols - 1)) / cols, ih = cw * 9 / 16; cardH = ih + 52;
            int total = (int)view.size() + (flt.any() ? 0 : 1), rows = (total + cols - 1) / cols; maxScroll = std::max(0.0f, rows * cardH + 8 - (H - gridTop)); scrollTo = std::min(scrollTo, maxScroll); scroll = std::min(scroll, maxScroll);
            rt->PushAxisAlignedClip(D2D1::RectF(0, gridTop - 4, W, H), D2D1_ANTIALIAS_MODE_ALIASED);
            if (!total) { bool lone = flt.name() == L"Favourites", day = flt.name() == L"Day", night = flt.name() == L"Night"; text(lone ? L"No favourites yet. Hover a wallpaper and click its star." : day || night ? (day ? L"Nothing on the day list yet. Right-click a wallpaper to add it." : L"Nothing on the night list yet. Right-click a wallpaper to add it.") : L"Nothing matches " + flt.name() + L".", fBody.Get(), P, gridTop + 30, gw, 30, DIM, 1); }
            for (int at = 0; at < total; at++) {
                float x = P + (at % cols) * (cw + gap), cy = gridTop + (at / cols) * cardH - scroll; if (cy > H || cy + cardH < gridTop - 4) continue;
                float vis0 = std::max(cy, gridTop - 4);
                if (at == (int)view.size()) {
                    bool o = hot(H_ADD, 1); box(x, cy, cw, ih, 10, o ? 0x262936 : PANEL); ring(x + .5f, cy + .5f, cw - 1, ih - 1, 10, o ? ACC : LINE, 1);
                    float mx = x + cw / 2, my = cy + ih / 2 - 14; line(mx - 9, my, mx + 9, my, ACC, 2); line(mx, my - 9, mx, my + 9, ACC, 2);
                    text(adding ? L"Adding..." : L"Add or drop files here", fSmall.Get(), x, my + 18, cw, 20, DIM, 1); hit(x, vis0, cw, cy + ih - vis0, H_ADD, 1); continue;
                }
                int i = view[at]; const Note& nt = note(cards[i].path); Card& c = cards[i]; bool o = hot(H_CARD, i) || hot(H_REMOVE, i) || hot(H_STAR, i), cur = (mode == 1 && screens.size() > 1) ? sel < (int)screens.size() && !_wcsicmp(screens[sel]->path.c_str(), c.path.c_str()) : !_wcsicmp(common.c_str(), c.path.c_str());
                c.seen = true; ID2D1Bitmap* bm = image(i); box(x, cy, cw, ih, 10, PANEL);
                if (bm) picture(bm, x, cy, cw, ih, 10, 0, 0, (float)TW, (float)TH);
                else text(c.state < 0 ? L"Windows can't play this file" : L"Loading...", fSmall.Get(), x + 8, cy, cw - 16, ih, DIM, 1);
                if (cur) ring(x - 1.5f, cy - 1.5f, cw + 3, ih + 3, 11.5f, ACC, 3); else if (o || focus == at) ring(x, cy, cw, ih, 10, 0xFFFFFF, focus == at ? 2.f : 1.5f, 0.7f);
                hit(x, vis0, cw, cy + cardH - 8 - vis0, H_CARD, i);
                if (cur) { box(x + cw - 32, cy + ih - 32, 22, 22, 11, ACC); line(x + cw - 26, cy + ih - 21, x + cw - 22.5f, cy + ih - 17, INK, 2); line(x + cw - 22.5f, cy + ih - 17, x + cw - 16, cy + ih - 25, INK, 2); }
                if (o && c.path != BUILTIN) { float rx = x + cw - 34, ry = cy + 8; box(rx, ry, 26, 26, 8, 0x000000, hot(H_REMOVE, i) ? 0.9f : 0.6f); line(rx + 9, ry + 9, rx + 17, ry + 17, 0xFFFFFF, 1.6f); line(rx + 17, ry + 9, rx + 9, ry + 17, 0xFFFFFF, 1.6f); if (ry >= gridTop - 4) hit(rx, ry, 26, 26, H_REMOVE, i); }
                if (o || nt.fav) { float rx = x + 8, ry = cy + 8; box(rx, ry, 26, 26, 8, 0x000000, hot(H_STAR, i) ? 0.9f : 0.6f); star(rx + 13, ry + 13.5f, 7.5f, nt.fav ? 0xFFC857 : 0xFFFFFF, nt.fav); if (ry >= gridTop - 4) hit(rx, ry, 26, 26, H_STAR, i); }
                if (!flt.own[1] && !flt.own[2] && (nt.day || nt.night)) { wstring s = nt.day && nt.night ? L"Day + Night" : nt.day ? L"Day" : L"Night"; float tw = nt.day && nt.night ? 80.f : 46.f; box(x + 8, cy + ih - 28, tw, 20, 6, 0x000000, 0.6f); text(s, fSmall.Get(), x + 8, cy + ih - 29, tw, 20, 0xFFFFFF, 1); }
                text(c.title, fBody.Get(), x + 2, cy + ih + 6, cw - 80, 22, TXT); text(c.kind, fSmall.Get(), x + cw - 78, cy + ih + 6, 76, 22, DIM, 2);
            }
            rt->PopAxisAlignedClip();
            if (maxScroll > 0) { float tr = H - gridTop - 8, bh = std::max(30.0f, tr * (H - gridTop) / (H - gridTop + maxScroll)); box(W - 9, gridTop + (tr - bh) * scroll / maxScroll, 4, bh, 2, 0x5A5F75); }
            paintMonitors(P, P, W - P * 3 - SW + 6, TOPH); paintSettings(W - P - SW, P, SW, TOPH);
            segs(P + 3, y + 1, {L"All", L"Live scenes", L"Music", L"Videos", L"Images"}, {46, 86, 58, 62, 62}, flt.type, H_VIEW, false, PANEL); paintSearch(P, yc, 214); paintChips(P + 226, yc, W - P);
            button(W - P - 140, y, 140, H_ADD, L"Add wallpaper", true); button(W - P - 140 - 122, y, 112, H_FOLDER, L"Open folder", false); if (updateReady) button(W - P - 262 - 136, y, 126, H_UPDATE, L"Install update", false);
            {
                text(L"Shuffle", fSmall.Get(), P + 2, y2, 50, 32, hot(H_SHUFNOW) ? ACC : DIM); hit(P, y2, 52, 32, H_SHUFNOW); int on = 0; for (int i = 0; i < 6; i++) if (shuffle == SHUF[i]) on = i;
                segs(P + 57, y2, vector<const wchar_t*>(SHUFN, SHUFN + 6), {48, 56, 48, 52, 52, 54}, on, H_SHUF, on > 0, PANEL);
                float px = P + 57 + 310 + 14; text(L"from", fSmall.Get(), px, y2, 32, 32, DIM); px += 36; wstring poolName = poolFilter.name(); const wchar_t* pn = pool == 0 ? L"Everything" : pool == 1 ? L"Favourites" : pool == 3 ? L"Music scenes" : pool == 4 ? poolName.c_str() : L"Day and night lists"; float pw = pool == 4 ? std::min(230.f, wide(poolName, fSmall.Get()) + 38) : pool == 2 ? 146.f : pool == 3 ? 118.f : 108.f;
                box(px, y2, pw, 32, 9, hot(H_POOL) ? 0x333748 : PANEL); text(pn, fSmall.Get(), px + 12, y2, pw - 34, 32, TXT); line(px + pw - 19, y2 + 14, px + pw - 15, y2 + 18, DIM, 1.5f); line(px + pw - 15, y2 + 18, px + pw - 11, y2 + 14, DIM, 1.5f); hit(px, y2, pw, 32, H_POOL); px += pw + 14;
                if (pool == 2 && W - P - px > 150) text(isNight() ? L"Night until " + hourName(dayFrom) : L"Day until " + hourName(nightFrom), fSmall.Get(), px, y2, W - P - px, 32, DIM);
                else if (flt.any() && W - P - px > 90) text(std::to_wstring(view.size()) + L" of " + std::to_wstring(cards.size()) + L" shown", fSmall.Get(), px, y2, W - P - px, 32, DIM, 2);
            }
            if (dropping) ring(6, 6, W - 12, H - 12, 12, ACC, 2);
            if (now() < toastEnd) { float tw = std::min(W - 48, 560.0f); box((W - tw) / 2, H - 62, tw, 42, 10, 0x343849); text(toast, fBody.Get(), (W - tw) / 2 + 16, H - 62, tw - 32, 42, TXT, 1); }
            if (rt->EndDraw() == (HRESULT)D2DERR_RECREATE_TARGET) { for (auto& c : cards) c.bmp.Reset(); br.Reset(); rt.Reset(); redraw(); }
        }
        EndPaint(h, &ps);
    }
    bool flag(int i) { return i == 0 ? pauseCovered : i == 1 ? pauseGames : i == 2 ? limit30.load() : autoOn; }
    void animate() { lastTick = now(); SetTimer(h, 1, 15, nullptr); }
    void tick() {
        double t = now(); float k = 1 - expf(-(float)(t - lastTick) * 18); lastTick = t; bool busy = false;
        for (int i = 0; i < 4; i++) { float g = flag(i) ? 1.f : 0.f; tog[i] += (g - tog[i]) * k; if (fabsf(g - tog[i]) < 0.01f) tog[i] = g; else busy = true; }
        for (int i = 0; i < 3; i++) { float g = (i == 0 ? reactAudio : i == 1 ? reactMouse : fades) ? 1.f : 0.f; fx[i] += (g - fx[i]) * k; if (fabsf(g - fx[i]) < 0.01f) fx[i] = g; else busy = true; }
        scroll += (scrollTo - scroll) * k; if (fabsf(scrollTo - scroll) < 0.4f) scroll = scrollTo; else busy = true;
        if (!busy) KillTimer(h, 1);
        redraw();
    }
    // ---- input
    void hover(float x, float y) {
        int id = H_NONE, i = 0; for (auto& q : hits) if (x >= q.r.left && x < q.r.right && y >= q.r.top && y < q.r.bottom) { id = q.id; i = q.i; }
        if (id == hotId && i == hotI) return;
        hotId = id; hotI = i; thumbs.setHover(id == H_CARD || id == H_REMOVE || id == H_STAR ? i : -1); redraw();
    }
    void apply(int i) {
        if (i < 0 || i >= (int)cards.size()) return;
        if (cards[i].state < 0) { say(L"Windows can't play that file. An H.264 MP4 should work."); return; }
        choose(mode == 1 && screens.size() > 1 ? sel : -1, cards[i].path); if (paused) { paused = false; checkVisibility(); } redraw();
    }
    void remove(int i) {
        wstring p = cards[i].path, q = L"Move \"" + cards[i].title + L"\" to the Recycle Bin?";
        if (MessageBoxW(h, q.c_str(), L"Remove wallpaper", MB_OKCANCEL | MB_ICONQUESTION) != IDOK) return;
        thumbs.stop(); dropWallpaper(p);                                                     // let go of the file first
        wstring from = p; from.push_back(0); SHFILEOPSTRUCTW op = {}; op.hwnd = h; op.wFunc = FO_DELETE; op.pFrom = from.c_str(); op.fFlags = FOF_ALLOWUNDO | FOF_NOCONFIRMATION | FOF_SILENT;
        if (SHFileOperationW(&op)) say(L"Couldn't remove that file. Another app may be using it.");
        reload();
    }
    void toggleNote(int i, int what) { Note& n = note(cards[i].path); bool& v = what == 0 ? n.fav : what == 1 ? n.day : n.night; v = !v; saveNote(cards[i].path); bag.clear(); redraw(); }
    void cardMenu(int i) {
        const Note& n = note(cards[i].path); HMENU m = CreatePopupMenu(); AppendMenuW(m, MF_STRING, 1, L"Use this wallpaper"); AppendMenuW(m, MF_SEPARATOR, 0, nullptr);
        AppendMenuW(m, MF_STRING | (n.fav ? MF_CHECKED : 0), 2, L"Favourite"); AppendMenuW(m, MF_STRING | (n.day ? MF_CHECKED : 0), 3, L"On the day list"); AppendMenuW(m, MF_STRING | (n.night ? MF_CHECKED : 0), 4, L"On the night list");
        HMENU g = CreatePopupMenu(); auto tags = allTags(); for (size_t k = 0; k < tags.size(); k++) AppendMenuW(g, MF_STRING | (std::find(cards[i].info.tags.begin(), cards[i].info.tags.end(), tags[k]) != cards[i].info.tags.end() ? MF_CHECKED : 0), 100 + k, tagName(tags[k]).c_str()); if (!tags.empty()) AppendMenuW(g, MF_SEPARATOR, 0, nullptr); AppendMenuW(g, MF_STRING, 99, L"New tag..."); AppendMenuW(m, MF_POPUP, (UINT_PTR)g, L"Tags");
        if (cards[i].path != BUILTIN) { AppendMenuW(m, MF_SEPARATOR, 0, nullptr); AppendMenuW(m, MF_STRING, 5, L"Remove..."); }
        POINT p; GetCursorPos(&p); int id = TrackPopupMenu(m, TPM_RETURNCMD, p.x, p.y, 0, h, nullptr); DestroyMenu(m); if (id == 1) apply(i); else if (id >= 2 && id <= 4) toggleNote(i, id - 2); else if (id == 5) remove(i); else if (id == 99) { typing = false; naming = i; name.clear(); redraw(); } else if (id >= 100) setTag(i, tags[id - 100]);
    }
    void poolMenu() {
        HMENU m = CreatePopupMenu(), d = CreatePopupMenu(), n = CreatePopupMenu(); const wchar_t* t[] = {L"Everything", L"Favourites", L"Music scenes", L"Day and night lists"}; const int v[] = {0, 1, 3, 2}; for (int i = 0; i < 4; i++) AppendMenuW(m, MF_STRING | (pool == v[i] ? MF_CHECKED : 0), v[i] + 1, t[i]);
        for (int k = 5; k <= 11; k++) AppendMenuW(d, MF_STRING | (dayFrom == k ? MF_CHECKED : 0), 100 + k, hourName(k).c_str()); for (int k = 16; k <= 23; k++) AppendMenuW(n, MF_STRING | (nightFrom == k ? MF_CHECKED : 0), 200 + k, hourName(k).c_str());
        wstring now = L"Only what's showing: " + flt.name(), kept = poolFilter.name(); if (pool == 4) AppendMenuW(m, MF_STRING | MF_CHECKED, 5, kept.c_str()); if (flt.any() && !view.empty() && (pool != 4 || kept != flt.name())) AppendMenuW(m, MF_STRING, 6, now.c_str()); else if (!flt.any()) AppendMenuW(m, MF_STRING | MF_GRAYED, 0, L"Any filter: pick some first, then choose it here");
        AppendMenuW(m, MF_SEPARATOR, 0, nullptr); AppendMenuW(m, MF_POPUP, (UINT_PTR)d, L"Day starts at"); AppendMenuW(m, MF_POPUP, (UINT_PTR)n, L"Night starts at");
        POINT p; GetCursorPos(&p); int id = TrackPopupMenu(m, TPM_RETURNCMD, p.x, p.y, 0, h, nullptr); DestroyMenu(m);
        if (id >= 200) { nightFrom = id - 200; putS(L"lowkey", L"nightFrom", std::to_wstring(nightFrom).c_str()); bag.clear(); } else if (id >= 100) { dayFrom = id - 100; putS(L"lowkey", L"dayFrom", std::to_wstring(dayFrom).c_str()); bag.clear(); }
        else if (id) { if (id == 6) { poolFilter = flt; putS(L"lowkey", L"shuffleFilter", (L"\"" + flt.pack() + L"\"").c_str()); id = 5; } setPool(id - 1); bool any = false; for (auto& c : cards) if (pool && inPool(c.path)) any = true; if (pool && !any) say(pool == 1 ? L"No favourites yet, so shuffle uses everything until you star some." : pool == 3 ? L"No music scenes found, so shuffle uses everything." : pool == 4 ? L"Nothing matches that filter, so shuffle uses everything for now." : isNight() ? L"The night list is empty, so shuffle uses everything for now. Right-click to add." : L"The day list is empty, so shuffle uses everything for now. Right-click to add."); else if (!shuffle) say(L"Now pick how often to shuffle."); }
        redraw();
    }
    void click(int id, int i) {
        focus = -1; if (id != H_SEARCH) { typing = false; if (naming >= 0) endNaming(false); }
        switch (id) {
        case H_CARD: apply(i); break;
        case H_REMOVE: remove(i); break;
        case H_ADD: { auto f = browse(h); if (!f.empty()) addFiles(f); break; }
        case H_FOLDER: ShellExecuteW(nullptr, L"open", (dir + L"wallpapers").c_str(), nullptr, nullptr, SW_SHOW); break;
        case H_MODE: setMode(i); break;
        case H_MON: if (mode != 1) setMode(1); sel = i; break;
        case H_SHUF: setShuffle(SHUF[i]); say(!i ? L"Shuffle is off." : i == 1 ? L"You'll get a random wallpaper each time Lowkey starts." : std::wstring(L"New wallpaper every ") + (SHUF[i] == 60 ? L"hour" : std::to_wstring(SHUF[i]) + L" minutes") + L", and each time Lowkey starts."); break;
        case H_SHUFNOW: shuffleNow(); break;
        case H_TAB: tab = i; break;
        case H_VIEW: flt.type = i; refilter(); break;
        case H_SEARCH: if (naming < 0) typing = true; break;
        case H_CHIP: flipChip(i); break;
        case H_MORE: moreMenu(); break;
        case H_CLEAR: if (i) flt.find.clear(); else flt = Filter(); refilter(); break;
        case H_STAR: toggleNote(i, 0); break;
        case H_POOL: poolMenu(); break;
        case H_RESET: note(current()).tune = Tune(); applyTune(); tuned(); break;
        case H_UPDATE: ShellExecuteW(nullptr, L"open", (dir + L"Lowkey update.exe").c_str(), nullptr, dir.c_str(), SW_SHOW); return;
        case H_FX: if (i == 0) { reactAudio = !reactAudio; putB(L"music", reactAudio); } else if (i == 1) { reactMouse = !reactMouse; putB(L"mouse", reactMouse); reloadWallpapers(); } else { fades = !fades; putB(L"fades", fades); } animate(); break;
        case H_PAUSE: paused = !paused; checkVisibility(); break;
        case H_TOGGLE:
            if (i == 0) { pauseCovered = !pauseCovered; putB(L"sleepCovered", pauseCovered); } else if (i == 1) { pauseGames = !pauseGames; putB(L"sleepGames", pauseGames); }
            else if (i == 2) { limit30 = !limit30; putB(L"limit30", limit30); } else { setAutostart(!autoOn); autoOn = autostart(); }
            checkVisibility(); animate(); break;
        }
        redraw();
    }
    void key(WPARAM k) {
        int n = (int)view.size();
        if (k == VK_ESCAPE) { if (naming >= 0) endNaming(false); else if (typing || flt.any()) { bool t = typing; typing = false; if (t && flt.find.empty()) redraw(); else { if (t) flt.find.clear(); else flt = Filter(); refilter(); } } else DestroyWindow(h); return; }
        if (k == VK_BACK && GetKeyState(VK_CONTROL) < 0) { swallow = true; wstring& v = naming >= 0 ? name : flt.find; bool had = !v.empty(); v.clear(); if (had && naming < 0) refilter(); else redraw(); return; }
        if (naming >= 0) { if (k == VK_RETURN) endNaming(true); return; }
        if (typing) { if (k == VK_RETURN) { typing = false; focus = n ? 0 : -1; redraw(); return; } if (k != VK_DOWN && k != VK_UP) return; typing = false; }
        if (k == VK_SPACE) { swallow = true; click(H_PAUSE, 0); return; }
        if (k == VK_RETURN) { if (focus >= 0 && focus < n) apply(view[focus]); return; }
        if (k == VK_DELETE) { if (focus >= 0 && focus < n && cards[view[focus]].path != BUILTIN) remove(view[focus]); return; }
        if (k == 'F' && GetKeyState(VK_CONTROL) >= 0 && focus >= 0 && focus < n) { swallow = true; toggleNote(view[focus], 0); return; }
        if (!n) return;
        int d = k == VK_RIGHT ? 1 : k == VK_LEFT ? -1 : k == VK_DOWN ? cols : k == VK_UP ? -cols : 0; if (!d) return;
        focus = focus < 0 ? 0 : std::max(0, std::min(n - 1, focus + d));
        float top = (focus / cols) * cardH, v = H - gridTop; if (top < scrollTo) scrollTo = top; if (top + cardH > scrollTo + v) scrollTo = top + cardH - v; scrollTo = std::max(0.f, std::min(scrollTo, maxScroll)); animate();
    }
    void typed(wchar_t c) {                                       // typing anywhere searches
        if (swallow) { swallow = false; return; }
        if (c == 6) { if (naming < 0) typing = true; redraw(); return; }                      // Ctrl+F
        wstring& v = naming >= 0 ? name : flt.find; wstring was = v;
        if (c == 8) { if (!v.empty()) v.pop_back(); } 
        else if (c == 22) { if (OpenClipboard(h)) { if (HANDLE d = GetClipboardData(CF_UNICODETEXT)) if (auto t = (const wchar_t*)GlobalLock(d)) { for (; *t && v.size() < 48; t++) if (*t >= L' ' && *t != L'|' && *t != L'"') v += *t; GlobalUnlock(d); } CloseClipboard(); } }       // Ctrl+V
        else if (c >= L' ' && c != L'|' && c != L'"' && v.size() < 48) v += c; else return;
        if (naming < 0) { if (v != was) { typing = true; refilter(); } } else redraw();
    }
    static LRESULT CALLBACK proc(HWND h, UINT m, WPARAM w, LPARAM l);
    void open();
};
static UI* ui;
LRESULT CALLBACK UI::proc(HWND h, UINT m, WPARAM w, LPARAM l) {
    UI* u = ui; if (!u || (u->h && u->h != h)) return DefWindowProcW(h, m, w, l);
    switch (m) {
    case WM_ERASEBKGND: return 1;
    case WM_PAINT: u->paint(); return 0;
    case WM_SIZE: if (u->rt) u->rt->Resize(D2D1::SizeU(LOWORD(l), HIWORD(l))); if (w == SIZE_MINIMIZED) u->thumbs.setHover(-1); u->redraw(); return 0;
    case WM_DPICHANGED: { u->sc = LOWORD(w) / 96.f; u->rt.Reset(); u->br.Reset(); for (auto& c : u->cards) c.bmp.Reset(); auto r = (RECT*)l; SetWindowPos(h, nullptr, r->left, r->top, r->right - r->left, r->bottom - r->top, SWP_NOZORDER | SWP_NOACTIVATE); return 0; }
    case WM_GETMINMAXINFO: ((MINMAXINFO*)l)->ptMinTrackSize = {(LONG)(860 * u->sc), (LONG)(640 * u->sc)}; return 0;
    case WM_TIMER: if (w == 1) u->tick(); else { KillTimer(h, 2); u->redraw(); } return 0;
    case WM_MOUSEMOVE: if (!u->tracking) { TRACKMOUSEEVENT t = {sizeof t, TME_LEAVE, h, 0}; TrackMouseEvent(&t); u->tracking = true; } if (u->drag >= 0) u->slide(GET_X_LPARAM(l) / u->sc); else u->hover(GET_X_LPARAM(l) / u->sc, GET_Y_LPARAM(l) / u->sc); return 0;
    case WM_MOUSELEAVE: u->tracking = false; u->hover(-1, -1); return 0;
    case WM_SETCURSOR: if (LOWORD(l) == HTCLIENT) { SetCursor(LoadCursorW(nullptr, (LPCWSTR)(u->hotId == H_SEARCH ? IDC_IBEAM : u->hotId ? IDC_HAND : IDC_ARROW))); return TRUE; } break;
    case WM_LBUTTONDOWN: u->hover(GET_X_LPARAM(l) / u->sc, GET_Y_LPARAM(l) / u->sc); if (u->hotId == H_SLIDE) { u->drag = u->hotI; SetCapture(h); u->slide(GET_X_LPARAM(l) / u->sc); } else u->down = true; return 0;
    case WM_CAPTURECHANGED: if (u->drag >= 0) { u->drag = -1; u->tuned(); } return 0;
    case WM_RBUTTONUP: u->hover(GET_X_LPARAM(l) / u->sc, GET_Y_LPARAM(l) / u->sc); if (u->hotId == H_CARD || u->hotId == H_STAR || u->hotId == H_REMOVE) u->cardMenu(u->hotI); return 0;
    case WM_LBUTTONUP: if (u->drag >= 0) { ReleaseCapture(); return 0; } if (u->down) { u->down = false; u->hover(GET_X_LPARAM(l) / u->sc, GET_Y_LPARAM(l) / u->sc); u->click(u->hotId, u->hotI); } return 0;
    case WM_MOUSEWHEEL: u->scrollTo = std::max(0.f, std::min(u->maxScroll, u->scrollTo - GET_WHEEL_DELTA_WPARAM(w) * 0.9f)); u->animate(); return 0;
    case WM_KEYDOWN: u->swallow = false; u->key(w); return 0;
    case WM_CHAR: u->typed((wchar_t)w); return 0;
    case WM_DROPFILES: { vector<wstring> f; UINT n = DragQueryFileW((HDROP)w, 0xFFFFFFFF, nullptr, 0); for (UINT i = 0; i < n; i++) { wchar_t b[2048]; if (DragQueryFileW((HDROP)w, i, b, 2048)) f.push_back(b); } DragFinish((HDROP)w); addFiles(f); return 0; }
    case WM_THUMB: u->redraw(); return 0;
    case WM_DESTROY: u->thumbs.stop(); DeleteCriticalSection(&u->thumbs.cs); ui = nullptr; delete u; SetProcessWorkingSetSize(GetCurrentProcess(), (SIZE_T)-1, (SIZE_T)-1); return 0;
    }
    return DefWindowProcW(h, m, w, l);
}
void UI::open() {
    InitializeCriticalSection(&thumbs.cs);
    D2D1CreateFactory(D2D1_FACTORY_TYPE_SINGLE_THREADED, __uuidof(ID2D1Factory), nullptr, (void**)d2.GetAddressOf());
    DWriteCreateFactory(DWRITE_FACTORY_TYPE_SHARED, __uuidof(IDWriteFactory), (IUnknown**)dw.GetAddressOf());
    if (d2 && dw) { format(17, DWRITE_FONT_WEIGHT_SEMI_BOLD, fTitle); format(14, DWRITE_FONT_WEIGHT_NORMAL, fBody); format(13.5f, DWRITE_FONT_WEIGHT_SEMI_BOLD, fBold); format(12.5f, DWRITE_FONT_WEIGHT_NORMAL, fSmall); }
    if (!d2 || !fTitle || !fBody || !fBold || !fSmall) { DeleteCriticalSection(&thumbs.cs); ui = nullptr; delete this; return; }
    POINT p; GetCursorPos(&p); MONITORINFO mi = {sizeof mi}; HMONITOR mon = MonitorFromPoint(p, MONITOR_DEFAULTTOPRIMARY); GetMonitorInfoW(mon, &mi);
    HINSTANCE inst = GetModuleHandleW(nullptr); WNDCLASSW c = {}; c.hInstance = inst; c.lpfnWndProc = proc; c.lpszClassName = L"LowkeyUI"; c.hIcon = LoadIconW(inst, MAKEINTRESOURCEW(1)); c.hbrBackground = CreateSolidBrush(RGB(0x14, 0x15, 0x1C)); RegisterClassW(&c);
    HWND nw = CreateWindowExW(0, L"LowkeyUI", APP, WS_OVERLAPPEDWINDOW, mi.rcWork.left, mi.rcWork.top, 400, 300, nullptr, nullptr, inst, nullptr);
    sc = GetDpiForWindow(nw) / 96.f; int ww = std::min<int>((int)(1060 * sc), mi.rcWork.right - mi.rcWork.left), wh = std::min<int>((int)(920 * sc), mi.rcWork.bottom - mi.rcWork.top);
    BOOL dark = TRUE; DwmSetWindowAttribute(nw, 20, &dark, sizeof dark); COLORREF cap = RGB(0x14, 0x15, 0x1C); DwmSetWindowAttribute(nw, 35, &cap, sizeof cap);
    h = nw; autoOn = autostart(); for (int i = 0; i < 4; i++) tog[i] = flag(i) ? 1.f : 0.f;
    fx[0] = reactAudio; fx[1] = reactMouse; fx[2] = fades; updateReady = GetFileAttributesW((dir + L"Lowkey update.exe").c_str()) != INVALID_FILE_ATTRIBUTES && GetTickCount64() - started > 6000;
    SetWindowPos(h, nullptr, (mi.rcWork.left + mi.rcWork.right - ww) / 2, (mi.rcWork.top + mi.rcWork.bottom - wh) / 2, ww, wh, SWP_NOZORDER);
    reload(); DragAcceptFiles(h, TRUE); ShowWindow(h, SW_SHOW); SetForegroundWindow(h);
}
static void showUI() { if (ui) { if (IsIconic(ui->h)) ShowWindow(ui->h, SW_RESTORE); SetForegroundWindow(ui->h); return; } ui = new UI; ui->open(); }
