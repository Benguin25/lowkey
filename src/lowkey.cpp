// Lowkey - a tiny moving-wallpaper engine for Windows 10/11.
// UI thread: tray icon, desktop windows, "is anything visible?" checks.
// Render thread: decodes each wallpaper once on the GPU, draws it to every monitor using it,
// and sleeps completely when nothing is visible.
#define NOMINMAX
#define _WIN32_WINNT 0x0A00
#include <windows.h>
#include <windowsx.h>
#include <shellapi.h>
#include <shlobj.h>
#include <commdlg.h>
#include <dwmapi.h>
#include <wtsapi32.h>
#include <d3d11.h>
#include <d3d10.h>
#include <d3dcompiler.h>
#include <mfapi.h>
#include <mfidl.h>
#include <mfreadwrite.h>
#include <mferror.h>
#include <wincodec.h>
#include <wrl/client.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string>
#include <vector>
#include <map>
#include <atomic>
#include <algorithm>
using Microsoft::WRL::ComPtr;
using std::wstring;
using std::vector;

#ifndef CREATE_WAITABLE_TIMER_HIGH_RESOLUTION
#define CREATE_WAITABLE_TIMER_HIGH_RESOLUTION 2
#endif
#define WM_TRAY    (WM_APP + 1)
#define WM_FAILED  (WM_APP + 2)
#define WM_REBUILD (WM_APP + 3)
static const wchar_t *APP = L"Lowkey", *BUILTIN = L"builtin", *RUNKEY = L"Software\\Microsoft\\Windows\\CurrentVersion\\Run";

static double now() {
    static LARGE_INTEGER f; LARGE_INTEGER t;
    if (!f.QuadPart) QueryPerformanceFrequency(&f);
    QueryPerformanceCounter(&t);
    return (double)t.QuadPart / f.QuadPart;
}
static wstring ext(const wstring& p) {
    size_t d = p.find_last_of(L"./\\");
    if (d == wstring::npos || p[d] != L'.') return L"";
    wstring e = p.substr(d); for (auto& c : e) c = towlower(c); return e;
}
static bool oneOf(const wstring& e, const wchar_t* list) { return !e.empty() && wcsstr(list, (e + L" ").c_str()); }
static bool isVideo(const wstring& p) { return oneOf(ext(p), L".mp4 .m4v .mov .wmv .avi .mkv .webm "); }
static bool isImage(const wstring& p) { return oneOf(ext(p), L".gif .png .jpg .jpeg .bmp "); }
static bool isShader(const wstring& p) { return p == BUILTIN || ext(p) == L".hlsl"; }
static wstring baseName(const wstring& p) {
    if (p == BUILTIN) return L"Blocky Night (built in)";
    size_t s = p.find_last_of(L"\\/"); return s == wstring::npos ? p : p.substr(s + 1);
}

#include "mp4fix.h"
#include "audio.h"

// ---------------------------------------------------------------- GPU sources
struct Gpu {
    ComPtr<ID3D11Device> dev; ComPtr<ID3D11DeviceContext> ctx; ComPtr<IMFDXGIDeviceManager> mgr;
    ComPtr<ID3D11VertexShader> vs; ComPtr<ID3D11PixelShader> ps, psYuv; ComPtr<ID3D11Buffer> cb;
    ComPtr<ID3D11SamplerState> linear, point; ComPtr<ID3D11RasterizerState> rs;
    HMODULE compiler = nullptr;
    HRESULT compile(const char* src, size_t n, const char* entry, const char* target, ID3DBlob** out) {
        if (!compiler) compiler = LoadLibraryW(L"d3dcompiler_47.dll");
        auto fn = compiler ? (pD3DCompile)(void*)GetProcAddress(compiler, "D3DCompile") : nullptr;
        if (!fn) return E_FAIL;
        ComPtr<ID3DBlob> err;
        return fn(src, n, nullptr, nullptr, nullptr, entry, target, 0, 0, out, &err);
    }
    ComPtr<ID3D11BlendState> fade;
    void constants(const float* v, int n) { float c[48] = {}; memcpy(c, v, n * 4); ctx->UpdateSubresource(cb.Get(), 0, nullptr, c, 0, 0); }
};

struct Tune { float speed = 1, bright = 1, sat = 1, hue = 0; bool operator==(const Tune& o) const { return speed == o.speed && bright == o.bright && sat == o.sat && hue == o.hue; } };
struct Source {
    ComPtr<ID3D11ShaderResourceView> srv, chroma; UINT w = 0, h = 0;   // chroma: only for NV12 frames. what the screens sample from
    bool pixelated = false, running = false; double due = 0, shown = 0, speed = 1; int screen = -1;     // screen: the one monitor this copy belongs to, or -1 = shared
    virtual ~Source() {}
    virtual struct Shader* asShader() { return nullptr; }
    virtual bool open(Gpu& g, const wstring& path) = 0;
    virtual void show(Gpu& g) = 0;             // put the pending frame in srv
    virtual double next(Gpu& g) = 0;           // prepare the following frame; seconds until it, <0 = never
};

struct Video : Source {
    ComPtr<IMFSourceReader> rd; ComPtr<IMFSample> pending; ComPtr<ID3D11Texture2D> tex, texC; bool nv12 = false;
    LONGLONG pts = 0, frameDur = 333333; LONG stride = 0; UINT dispW = 0, dispH = 0, th = 0;
    bool make(Gpu& g, const wstring& path, bool hw, bool yuv = false) {
        rd.Reset(); nv12 = yuv; ComPtr<IMFAttributes> a;
        MFCreateAttributes(&a, 4);
        if (hw) {
            a->SetUnknown(MF_SOURCE_READER_D3D_MANAGER, g.mgr.Get());
            a->SetUINT32(MF_READWRITE_ENABLE_HARDWARE_TRANSFORMS, TRUE);
            a->SetUINT32(MF_SOURCE_READER_ENABLE_ADVANCED_VIDEO_PROCESSING, TRUE);
        } else if (!yuv) a->SetUINT32(MF_SOURCE_READER_ENABLE_VIDEO_PROCESSING, TRUE);
        if (FAILED(MFCreateSourceReaderFromURL(path.c_str(), a.Get(), &rd))) return false;
        rd->SetStreamSelection(MF_SOURCE_READER_ALL_STREAMS, FALSE);   // audio is never even decoded
        if (FAILED(rd->SetStreamSelection(MF_SOURCE_READER_FIRST_VIDEO_STREAM, TRUE))) return false;
        ComPtr<IMFMediaType> t; MFCreateMediaType(&t);
        t->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Video); t->SetGUID(MF_MT_SUBTYPE, yuv ? MFVideoFormat_NV12 : MFVideoFormat_RGB32);
        if (FAILED(rd->SetCurrentMediaType(MF_SOURCE_READER_FIRST_VIDEO_STREAM, nullptr, t.Get()))) return false;
        readType();
        return w && h && read();
    }
    void readType() {
        ComPtr<IMFMediaType> t;
        if (FAILED(rd->GetCurrentMediaType(MF_SOURCE_READER_FIRST_VIDEO_STREAM, &t))) return;
        UINT64 v = 0;
        if (SUCCEEDED(t->GetUINT64(MF_MT_FRAME_SIZE, &v))) { w = (UINT)(v >> 32); h = (UINT)v; }
        if (SUCCEEDED(t->GetUINT64(MF_MT_FRAME_RATE, &v)) && (v >> 32) && (UINT)v) frameDur = 10000000LL * (UINT)v / (v >> 32);
        dispW = w; dispH = h;
        MFVideoArea ar;
        if (SUCCEEDED(t->GetBlob(MF_MT_MINIMUM_DISPLAY_APERTURE, (UINT8*)&ar, sizeof ar, nullptr)) && ar.Area.cx > 0 && ar.Area.cy > 0) {
            dispW = std::min<UINT>(w, ar.Area.cx); dispH = std::min<UINT>(h, ar.Area.cy);
        }
        UINT32 s = 0; stride = SUCCEEDED(t->GetUINT32(MF_MT_DEFAULT_STRIDE, &s)) ? (LONG)s : (LONG)w * (nv12 ? 1 : 4);
        th = h; w = dispW; h = dispH;
    }
    bool read() {                                       // decode one frame, wrapping at the end of the file
        pending.Reset(); int wraps = 0;
        for (int guard = 0; guard < 2000; guard++) {
            DWORD fl = 0; LONGLONG ts = 0;
            if (FAILED(rd->ReadSample(MF_SOURCE_READER_FIRST_VIDEO_STREAM, 0, nullptr, &fl, &ts, &pending))) return false;
            if (fl & MF_SOURCE_READERF_ERROR) return false;
            if (fl & MF_SOURCE_READERF_CURRENTMEDIATYPECHANGED) readType();
            if (pending) { pts = ts; return true; }
            if (fl & MF_SOURCE_READERF_ENDOFSTREAM) {
                if (++wraps > 1) return false;
                PROPVARIANT p; PropVariantInit(&p); p.vt = VT_I8; p.hVal.QuadPart = 0;
                if (FAILED(rd->SetCurrentPosition(GUID_NULL, p))) return false;
            }
        }
        return false;
    }
    bool open(Gpu& g, const wstring& path) override {
        static SRWLOCK one = SRWLOCK_INIT;                 // files put straight into the folder get repaired the first time they're opened
        if (mp4::fragmented(path)) { AcquireSRWLockExclusive(&one); if (mp4::fragmented(path)) { wstring t = path + L".fixed"; SetFileAttributesW(path.c_str(), FILE_ATTRIBUTE_NORMAL); if (mp4::rewrite(path, t) && !MoveFileExW(t.c_str(), path.c_str(), MOVEFILE_REPLACE_EXISTING)) DeleteFileW(t.c_str()); } ReleaseSRWLockExclusive(&one); }
        return openVideo(g, path);
    }
    bool openVideo(Gpu& g, const wstring& path) { return (g.mgr && make(g, path, true)) || make(g, path, false) || make(g, path, false, true); }
    bool ensure(Gpu& g, UINT tw, UINT thh, DXGI_FORMAT f) { return plane(g, tex, srv, tw, thh, f); }
    static bool plane(Gpu& g, ComPtr<ID3D11Texture2D>& tex, ComPtr<ID3D11ShaderResourceView>& srv, UINT tw, UINT thh, DXGI_FORMAT f) {
        D3D11_TEXTURE2D_DESC d = {};
        if (tex) { tex->GetDesc(&d); if (d.Width == tw && d.Height == thh && d.Format == f) return true; }
        d = {}; d.Width = tw; d.Height = thh; d.MipLevels = d.ArraySize = 1; d.Format = f; d.SampleDesc.Count = 1;
        d.BindFlags = D3D11_BIND_SHADER_RESOURCE; tex.Reset(); srv.Reset();
        return SUCCEEDED(g.dev->CreateTexture2D(&d, nullptr, &tex)) && SUCCEEDED(g.dev->CreateShaderResourceView(tex.Get(), nullptr, &srv));
    }
    void show(Gpu& g) override {
        if (!pending) return;
        ComPtr<IMFMediaBuffer> b; ComPtr<IMFDXGIBuffer> dx; ComPtr<ID3D11Texture2D> t;
        pending->GetBufferByIndex(0, &b);
        if (b && SUCCEEDED(b.As(&dx)) && SUCCEEDED(dx->GetResource(IID_PPV_ARGS(&t)))) {   // frame already on the GPU
            UINT sub = 0; dx->GetSubresourceIndex(&sub);
            D3D11_TEXTURE2D_DESC d; t->GetDesc(&d);
            UINT cw = std::min(w, d.Width), ch = std::min(h, d.Height);
            D3D11_BOX box = {0, 0, 0, cw, ch, 1};
            if (ensure(g, cw, ch, d.Format)) g.ctx->CopySubresourceRegion(tex.Get(), 0, 0, 0, 0, t.Get(), sub, &box);
        } else {                                                                          // software decode fallback
            b.Reset(); if (FAILED(pending->ConvertToContiguousBuffer(&b))) return;
            BYTE* p = nullptr; DWORD len = 0;
            if (FAILED(b->Lock(&p, nullptr, &len))) return;
            UINT as = (UINT)labs(stride);
            if (nv12) {
                UINT cw = (w + 1) / 2, ch = (h + 1) / 2;
                if (stride > 0 && as >= w && (UINT64)as * th * 3 / 2 <= len && plane(g, tex, srv, w, h, DXGI_FORMAT_R8_UNORM) && plane(g, texC, chroma, cw, ch, DXGI_FORMAT_R8G8_UNORM)) {
                    g.ctx->UpdateSubresource(tex.Get(), 0, nullptr, p, as, 0);
                    g.ctx->UpdateSubresource(texC.Get(), 0, nullptr, p + (size_t)as * th, as, 0);
                }
            } else if (as >= w * 4 && (UINT64)as * th <= len && ensure(g, w, h, DXGI_FORMAT_B8G8R8X8_UNORM)) {
                if (stride >= 0) g.ctx->UpdateSubresource(tex.Get(), 0, nullptr, p, as, 0);
                else {
                    vector<BYTE> flip((size_t)as * h);
                    for (UINT y = 0; y < h; y++) memcpy(&flip[(size_t)y * as], p + (size_t)(th - 1 - y) * as, as);
                    g.ctx->UpdateSubresource(tex.Get(), 0, nullptr, flip.data(), as, 0);
                }
            }
            b->Unlock();
        }
        pending.Reset();
    }
    double next(Gpu&) override {
        LONGLONG prev = pts;
        if (!read()) return -1;
        LONGLONG d = pts - prev;
        if (d <= 0 || d > 20000000) d = frameDur;
        return d / 1e7 / speed;
    }
};

struct Picture : Source {                                // stills and animated GIFs
    ComPtr<IWICImagingFactory> wic; ComPtr<IWICBitmapDecoder> dec; ComPtr<ID3D11Texture2D> tex;
    vector<UINT32> canvas, saved, buf; UINT count = 0, idx = 0, delay = 0; int disposal = 0; RECT last = {};
    static UINT meta(IWICMetadataQueryReader* q, const wchar_t* k, UINT def) {
        PROPVARIANT v; PropVariantInit(&v); UINT r = def;
        if (q && SUCCEEDED(q->GetMetadataByName(k, &v))) { if (v.vt == VT_UI2) r = v.uiVal; else if (v.vt == VT_UI1) r = v.bVal; }
        PropVariantClear(&v); return r;
    }
    bool compose(UINT i) {
        ComPtr<IWICBitmapFrameDecode> f; ComPtr<IWICMetadataQueryReader> q; ComPtr<IWICFormatConverter> c;
        if (FAILED(dec->GetFrame(i, &f))) return false;
        UINT fw = 0, fh = 0; f->GetSize(&fw, &fh); f->GetMetadataQueryReader(&q);
        if (i == 0) std::fill(canvas.begin(), canvas.end(), 0xFF000000u);
        else if (disposal == 2) { for (LONG y = last.top; y < last.bottom; y++) std::fill(&canvas[(size_t)y * w] + last.left, &canvas[(size_t)y * w] + last.right, 0xFF000000u); }
        else if (disposal == 3 && !saved.empty()) canvas = saved;
        UINT x0 = count > 1 ? meta(q.Get(), L"/imgdesc/Left", 0) : 0, y0 = count > 1 ? meta(q.Get(), L"/imgdesc/Top", 0) : 0;
        disposal = (int)meta(q.Get(), L"/grctlext/Disposal", 0); delay = meta(q.Get(), L"/grctlext/Delay", 10);
        if (delay < 2) delay = 10;
        if (disposal == 3) saved = canvas;
        if (FAILED(wic->CreateFormatConverter(&c)) || FAILED(c->Initialize(f.Get(), GUID_WICPixelFormat32bppBGRA, WICBitmapDitherTypeNone, nullptr, 0, WICBitmapPaletteTypeCustom))) return false;
        buf.resize((size_t)fw * fh);
        if (FAILED(c->CopyPixels(nullptr, fw * 4, (UINT)buf.size() * 4, (BYTE*)buf.data()))) return false;
        UINT x1 = std::min(w, x0 + fw), y1 = std::min(h, y0 + fh);
        for (UINT y = y0; y < y1; y++) for (UINT x = x0; x < x1; x++) {
            UINT32 px = buf[(size_t)(y - y0) * fw + x - x0];
            if ((px >> 24) >= 128) canvas[(size_t)y * w + x] = px;
        }
        last = {(LONG)std::min(x0, w), (LONG)std::min(y0, h), (LONG)x1, (LONG)std::max(y1, std::min(y0, h))};
        return true;
    }
    bool open(Gpu& g, const wstring& path) override {
        if (FAILED(CoCreateInstance(CLSID_WICImagingFactory, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&wic)))) return false;
        if (FAILED(wic->CreateDecoderFromFilename(path.c_str(), nullptr, GENERIC_READ, WICDecodeMetadataCacheOnDemand, &dec))) return false;
        dec->GetFrameCount(&count); if (!count) return false;
        if (ext(path) != L".gif") count = 1;
        ComPtr<IWICBitmapFrameDecode> f; if (FAILED(dec->GetFrame(0, &f))) return false;
        f->GetSize(&w, &h);
        ComPtr<IWICMetadataQueryReader> q;
        if (count > 1 && SUCCEEDED(dec->GetMetadataQueryReader(&q))) { w = meta(q.Get(), L"/logscrdesc/Width", w); h = meta(q.Get(), L"/logscrdesc/Height", h); }
        if (!w || !h || w > 16384 || h > 16384) return false;
        canvas.resize((size_t)w * h);
        D3D11_TEXTURE2D_DESC d = {}; d.Width = w; d.Height = h; d.MipLevels = d.ArraySize = 1; d.Format = DXGI_FORMAT_B8G8R8X8_UNORM;
        d.SampleDesc.Count = 1; d.BindFlags = D3D11_BIND_SHADER_RESOURCE;
        return SUCCEEDED(g.dev->CreateTexture2D(&d, nullptr, &tex)) && SUCCEEDED(g.dev->CreateShaderResourceView(tex.Get(), nullptr, &srv)) && compose(0);
    }
    void show(Gpu& g) override {
        if (canvas.empty()) return;
        g.ctx->UpdateSubresource(tex.Get(), 0, nullptr, canvas.data(), w * 4, 0);
        if (count == 1) { vector<UINT32>().swap(canvas); vector<UINT32>().swap(buf); dec.Reset(); }   // still: the GPU has it, free ours
    }
    double next(Gpu&) override {
        if (count == 1) return -1;
        double d = delay / 100.0; idx = (idx + 1) % count;
        return compose(idx) ? d / speed : -1;
    }
};

struct Shader : Source {
    ComPtr<ID3D11PixelShader> ps; ComPtr<ID3D11RenderTargetView> rtv; double t = 0, step = 1 / 30.0; UINT screenW, screenH;
    Shader(UINT W, UINT H) : screenW(W), screenH(H) {}
    Shader* asShader() override { return this; }
    static double hint(const std::string& s, const char* k, double def) { size_t p = s.find(k); return p == std::string::npos ? def : atof(s.c_str() + p + strlen(k)); }
    // Taskbar: smooth scenes shrink to the free area, chunky pixel scenes slide up by whole pixels so they stay crisp.
    // Either way the scene carries on behind the bar, which is see-through on Windows 11.
    RECT bar = {};                                         // screen pixels taken on each side
    void frame(float& fw, float& fh, float& ox, float& oy) const {
        float kx = (float)w / screenW, ky = (float)h / screenH; fw = (float)w; fh = (float)h; ox = oy = 0;
        if (pixelated) { oy = -ceilf(bar.bottom * ky - 0.01f); return; }
        ox = floorf(bar.left * kx); oy = floorf(bar.top * ky); fw -= ox + floorf(bar.right * kx); fh -= oy + floorf(bar.bottom * ky);
    }
    float mouse[3] = {}; const Beat* beat = nullptr; bool wantsMouse = false, wantsAudio = false;
    static std::string text(const wstring& path) {
        std::string body;
        if (path == BUILTIN) {
            HRSRC r = FindResourceW(nullptr, MAKEINTRESOURCEW(2), (LPCWSTR)RT_RCDATA);
            if (r) body.assign((const char*)LockResource(LoadResource(nullptr, r)), SizeofResource(nullptr, r));
            return body;
        }
        HANDLE f = CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr, OPEN_EXISTING, 0, nullptr);
        if (f == INVALID_HANDLE_VALUE) return body;
        DWORD n = GetFileSize(f, nullptr), got = 0;
        if (n < (1u << 20)) { body.resize(n); ReadFile(f, &body[0], n, &got, nullptr); body.resize(got); }
        CloseHandle(f);
        if (body.compare(0, 3, "\xEF\xBB\xBF") == 0) body.erase(0, 3);
        return body;
    }
    static std::string code(const std::string& b) { std::string o; for (size_t i = 0; i < b.size(); i++) { if (b[i] == '/' && i + 1 < b.size() && b[i + 1] == '/') { while (i < b.size() && b[i] != '\n') i++; } if (i < b.size()) o += b[i]; } return o; }      // without comments, which may only talk about a feature
    static bool usesAudio(const std::string& b) { return b.find("iPulse") != std::string::npos || b.find("iBand") != std::string::npos || b.find("iBeat") != std::string::npos || b.find("iAudio") != std::string::npos; }
    static bool usesMouse(const std::string& b) { return b.find("iMouse") != std::string::npos || b.find("iLean") != std::string::npos; }
    bool open(Gpu& g, const wstring& path) override {
        std::string body = text(path); if (body.empty()) return false;
        { std::string c = code(body); wantsMouse = usesMouse(c); wantsAudio = usesAudio(c); }
        double scale = std::min(16.0, std::max(1.0, hint(body, "// scale:", 1)));
        step = 1 / std::min(240.0, std::max(1.0, hint(body, "// fps:", 30)));
        pixelated = scale >= 3;
        std::string src =
            "cbuffer C : register(b0) { float2 iResolution; float iTime; float iBeat; float4 iMouse; float4 iAudio; float4 iSpec[8]; float2 iOrigin; };\n"
            "float iPulse() { return lerp(pow(saturate(1 - frac(iBeat)), 2.5), iAudio.x, iAudio.w); }\n"                                  // 1 on the beat, falling to 0
            "float iBand(float i) { i = clamp(floor(i), 0, 31); float r = i - 4 * floor(i / 4); float4 v = iSpec[(int)(i / 4)]; return r < 0.5 ? v.x : r < 1.5 ? v.y : r < 2.5 ? v.z : v.w; }\n"   // spectrum, bass to treble
            "float2 iLean() { return (iMouse.xy / iResolution * 2 - 1) * float2(1, -1) * iMouse.z; }\n#line 1\n" + body +
                          "\nfloat4 ps(float4 p : SV_Position) : SV_Target { return mainImage(p.xy - iOrigin); }\n";
        ComPtr<ID3DBlob> b;
        if (FAILED(g.compile(src.data(), src.size(), "ps", "ps_4_0", &b)) || FAILED(g.dev->CreatePixelShader(b->GetBufferPointer(), b->GetBufferSize(), nullptr, &ps))) return false;
        w = std::max(1u, (UINT)(screenW / scale)); h = std::max(1u, (UINT)(screenH / scale));
        D3D11_TEXTURE2D_DESC d = {}; d.Width = w; d.Height = h; d.MipLevels = d.ArraySize = 1; d.Format = DXGI_FORMAT_B8G8R8A8_UNORM;
        d.SampleDesc.Count = 1; d.BindFlags = D3D11_BIND_SHADER_RESOURCE | D3D11_BIND_RENDER_TARGET;
        ComPtr<ID3D11Texture2D> tex;
        return SUCCEEDED(g.dev->CreateTexture2D(&d, nullptr, &tex)) && SUCCEEDED(g.dev->CreateShaderResourceView(tex.Get(), nullptr, &srv)) &&
               SUCCEEDED(g.dev->CreateRenderTargetView(tex.Get(), nullptr, &rtv));
    }
    void show(Gpu& g) override {
        ID3D11ShaderResourceView* none = nullptr; g.ctx->PSSetShaderResources(0, 1, &none);
        float fw, fh, ox, oy; frame(fw, fh, ox, oy); float c[48] = {fw, fh, (float)t, (float)fmod(t * 128 / 60, 4096.0), mouse[0] - ox, mouse[1] - oy, mouse[2], 0}; c[44] = ox; c[45] = oy;
        if (beat) { c[3] = (float)fmod(beat->count, 4096.0); c[8] = beat->punch; c[9] = beat->mid; c[10] = beat->high; c[11] = beat->live; memcpy(c + 12, beat->spec, sizeof beat->spec); }
        g.constants(c, 48);
        D3D11_VIEWPORT vp = {0, 0, (float)w, (float)h, 0, 1}; g.ctx->RSSetViewports(1, &vp);
        g.ctx->OMSetRenderTargets(1, rtv.GetAddressOf(), nullptr);
        g.ctx->PSSetShader(ps.Get(), nullptr, 0); g.ctx->Draw(3, 0);
    }
    double next(Gpu&) override { t = fmod(t + step * speed, 3600.0); return step; }
};

// ---------------------------------------------------------------- shared state
struct Screen {
    HWND hwnd = nullptr; RECT rc = {}, work = {}; wstring name, path; bool span = false; Tune tune;
    std::atomic<bool> covered{false}, drawn{false};
    // render thread only
    int src = -1; wstring rpath; bool rspan = false; Tune rtune; ComPtr<ID3D11Texture2D> fromTex; ComPtr<ID3D11ShaderResourceView> fromSrv; double fadeAt = 0; float mx = 0, my = 0, mz = 0; ComPtr<IDXGISwapChain> sc; ComPtr<ID3D11RenderTargetView> rtv;
};
static vector<Screen*> screens;            // only changed while the render thread is stopped
static RECT desk;                          // union of all monitors
static std::atomic<bool> quitRender{false}, holdAll{false}, limit30{false}, reactAudio{true}, reactMouse{true}, fades{true}, retune{false};
static HANDLE wake, renderThread;
static std::atomic<bool> reassign{false}; static CRITICAL_SECTION pathLock;   // guards Screen::path / span
static HWND mainWnd;

static const char QUAD[] =
    "cbuffer C : register(b0) { float4 uv; float4 k; float4 adj; }; Texture2D t : register(t0); Texture2D tc : register(t1); SamplerState s : register(s0);"
    "struct V { float4 p : SV_Position; float2 c : TEXCOORD0; };"
    "V vs(uint i : SV_VertexID) { V o; float2 q = float2((i << 1) & 2, i & 2); o.p = float4(q.x * 2 - 1, 1 - q.y * 2, 0, 1); o.c = uv.xy + q * uv.zw; return o; }"
    "float4 grade(float3 c) { c = lerp(dot(c, float3(0.299, 0.587, 0.114)), c, adj.y); float3 r = 0.57735 * float3(c.b - c.g, c.r - c.b, c.g - c.r); c = c * adj.z + r * adj.w + (c.r + c.g + c.b) / 3 * (1 - adj.z); return float4(saturate(c * adj.x), 1); }"
    "float4 ps(V v) : SV_Target { return grade(t.Sample(s, v.c).rgb); }"
    "float4 psYuv(V v) : SV_Target { float y = (t.Sample(s, v.c).r - 0.0627) * 1.1644; float2 c = tc.Sample(s, v.c).rg - 0.502;"
    " return grade(saturate(float3(y + k.x * c.y, y - k.y * c.x - k.z * c.y, y + k.w * c.x))); }";

static bool initGpu(Gpu& g) {
    UINT fl = D3D11_CREATE_DEVICE_BGRA_SUPPORT; HRESULT hr = E_FAIL;
    for (UINT extra : {(UINT)D3D11_CREATE_DEVICE_VIDEO_SUPPORT, 0u})
        if (SUCCEEDED(hr = D3D11CreateDevice(nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, fl | extra, nullptr, 0, D3D11_SDK_VERSION, &g.dev, nullptr, &g.ctx))) break;
    if (FAILED(hr) && FAILED(D3D11CreateDevice(nullptr, D3D_DRIVER_TYPE_WARP, nullptr, fl, nullptr, 0, D3D11_SDK_VERSION, &g.dev, nullptr, &g.ctx))) return false;
    ComPtr<ID3D10Multithread> mt; if (SUCCEEDED(g.dev.As(&mt))) mt->SetMultithreadProtected(TRUE);
    ComPtr<IDXGIDevice> xd; if (SUCCEEDED(g.dev.As(&xd))) xd->SetGPUThreadPriority(-3);     // games go first
    UINT tok; if (SUCCEEDED(MFCreateDXGIDeviceManager(&tok, &g.mgr)) && FAILED(g.mgr->ResetDevice(g.dev.Get(), tok))) g.mgr.Reset();
    ComPtr<ID3DBlob> v, p;
    if (FAILED(g.compile(QUAD, sizeof QUAD - 1, "vs", "vs_4_0", &v)) || FAILED(g.compile(QUAD, sizeof QUAD - 1, "ps", "ps_4_0", &p))) return false;
    g.dev->CreateVertexShader(v->GetBufferPointer(), v->GetBufferSize(), nullptr, &g.vs);
    g.dev->CreatePixelShader(p->GetBufferPointer(), p->GetBufferSize(), nullptr, &g.ps);
    ComPtr<ID3DBlob> y; if (SUCCEEDED(g.compile(QUAD, sizeof QUAD - 1, "psYuv", "ps_4_0", &y))) g.dev->CreatePixelShader(y->GetBufferPointer(), y->GetBufferSize(), nullptr, &g.psYuv);
    D3D11_BLEND_DESC bl = {}; bl.RenderTarget[0] = {TRUE, D3D11_BLEND_BLEND_FACTOR, D3D11_BLEND_INV_BLEND_FACTOR, D3D11_BLEND_OP_ADD, D3D11_BLEND_ONE, D3D11_BLEND_ZERO, D3D11_BLEND_OP_ADD, D3D11_COLOR_WRITE_ENABLE_ALL}; g.dev->CreateBlendState(&bl, &g.fade);
    D3D11_BUFFER_DESC bd = {192, D3D11_USAGE_DEFAULT, D3D11_BIND_CONSTANT_BUFFER, 0, 0, 0}; g.dev->CreateBuffer(&bd, nullptr, &g.cb);
    D3D11_SAMPLER_DESC sd = {}; sd.AddressU = sd.AddressV = sd.AddressW = D3D11_TEXTURE_ADDRESS_CLAMP; sd.MaxLOD = D3D11_FLOAT32_MAX; sd.ComparisonFunc = D3D11_COMPARISON_NEVER; sd.MaxAnisotropy = 1;
    sd.Filter = D3D11_FILTER_MIN_MAG_LINEAR_MIP_POINT; g.dev->CreateSamplerState(&sd, &g.linear);
    sd.Filter = D3D11_FILTER_MIN_MAG_MIP_POINT; g.dev->CreateSamplerState(&sd, &g.point);
    D3D11_RASTERIZER_DESC rd = {}; rd.FillMode = D3D11_FILL_SOLID; rd.CullMode = D3D11_CULL_NONE; rd.DepthClipEnable = TRUE; g.dev->CreateRasterizerState(&rd, &g.rs);
    g.ctx->IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST);
    g.ctx->VSSetShader(g.vs.Get(), nullptr, 0); g.ctx->RSSetState(g.rs.Get());
    g.ctx->VSSetConstantBuffers(0, 1, g.cb.GetAddressOf()); g.ctx->PSSetConstantBuffers(0, 1, g.cb.GetAddressOf());
    return g.vs && g.ps && g.cb;
}
static void blit(Gpu& g, ID3D11RenderTargetView* rtv, float W, float H, float x, float y, float w, float h, Source& src, const Tune& tu = Tune()) {
    bool hd = src.h >= 720;                                         // BT.709 for HD, BT.601 for SD
    float c[12] = {x, y, w, h, hd ? 1.7927f : 1.5960f, hd ? 0.2132f : 0.3918f, hd ? 0.5329f : 0.8130f, hd ? 2.1124f : 2.0172f, tu.bright, tu.sat, cosf(tu.hue * 0.0174533f), sinf(tu.hue * 0.0174533f)};
    g.constants(c, 12);
    D3D11_VIEWPORT vp = {0, 0, W, H, 0, 1}; g.ctx->RSSetViewports(1, &vp);
    g.ctx->OMSetRenderTargets(1, &rtv, nullptr);
    g.ctx->PSSetShader(src.chroma ? g.psYuv.Get() : g.ps.Get(), nullptr, 0);
    ID3D11ShaderResourceView* in[2] = {src.srv.Get(), src.chroma.Get()}; g.ctx->PSSetShaderResources(0, 2, in);
    g.ctx->PSSetSamplers(0, 1, src.pixelated ? g.point.GetAddressOf() : g.linear.GetAddressOf());
    g.ctx->Draw(3, 0);
    ID3D11ShaderResourceView* none[2] = {}; g.ctx->PSSetShaderResources(0, 2, none);
}
static void place(Gpu& g, ID3D11RenderTargetView* rtv, Screen& s, Source& src) {
    float W = (float)(s.rc.right - s.rc.left), H = (float)(s.rc.bottom - s.rc.top);
    RECT t = s.rspan ? desk : s.rc;                                  // the area the picture has to cover
    float tw = (float)(t.right - t.left), th = (float)(t.bottom - t.top), ta = tw / th, sa = (float)src.w / src.h;
    float vw = sa > ta ? ta / sa : 1, vh = sa > ta ? 1 : sa / ta;   // crop to fill, centred
    blit(g, rtv, W, H, (1 - vw) / 2 + vw * (s.rc.left - t.left) / tw, (1 - vh) / 2 + vh * (s.rc.top - t.top) / th, vw * W / tw, vh * H / th, src, s.rtune);
}
static const double FADE = 0.9;
static HRESULT draw(Gpu& g, Screen& s, Source& src, double t) {
    if (!src.srv) return S_OK;
    place(g, s.rtv.Get(), s, src);
    if (s.fromSrv) {                                                 // lay the old wallpaper's last frame on top, thinning out
        float a = (float)((t - s.fadeAt) / FADE); a = a * a * (3 - 2 * a);
        if (t - s.fadeAt >= FADE) { s.fromSrv.Reset(); s.fromTex.Reset(); }
        else {
            struct Still : Source { bool open(Gpu&, const wstring&) override { return true; } void show(Gpu&) override {} double next(Gpu&) override { return -1; } } f;
            f.srv = s.fromSrv; f.w = s.rc.right - s.rc.left; f.h = s.rc.bottom - s.rc.top; float k[4] = {1 - a, 1 - a, 1 - a, 1 - a};
            g.ctx->OMSetBlendState(g.fade.Get(), k, 0xFFFFFFFF); blit(g, s.rtv.Get(), (float)f.w, (float)f.h, 0, 0, 1, 1, f); g.ctx->OMSetBlendState(nullptr, nullptr, 0xFFFFFFFF);
        }
    }
    s.drawn = true;
    return s.sc->Present(0, 0);
}
static void keepFrame(Gpu& g, Screen& s, Source& old) {              // remember what's on screen so the next wallpaper can fade in over it
    if (!old.srv) return;
    D3D11_TEXTURE2D_DESC d = {}; d.Width = s.rc.right - s.rc.left; d.Height = s.rc.bottom - s.rc.top; d.MipLevels = d.ArraySize = 1; d.Format = DXGI_FORMAT_B8G8R8A8_UNORM; d.SampleDesc.Count = 1; d.BindFlags = D3D11_BIND_SHADER_RESOURCE | D3D11_BIND_RENDER_TARGET;
    ComPtr<ID3D11Texture2D> t; ComPtr<ID3D11ShaderResourceView> v; ComPtr<ID3D11RenderTargetView> r;
    if (FAILED(g.dev->CreateTexture2D(&d, nullptr, &t)) || FAILED(g.dev->CreateShaderResourceView(t.Get(), nullptr, &v)) || FAILED(g.dev->CreateRenderTargetView(t.Get(), nullptr, &r))) return;
    place(g, r.Get(), s, old); g.ctx->OMSetRenderTargets(0, nullptr, nullptr); s.fromTex = t; s.fromSrv = v;
}
static RECT barOf(const Screen& s, bool span) {                       // how much of each edge the taskbar covers
    auto one = [](const Screen& s) { RECT b = {s.work.left - s.rc.left, s.work.top - s.rc.top, s.rc.right - s.work.right, s.rc.bottom - s.work.bottom}; for (LONG* v : {&b.left, &b.top, &b.right, &b.bottom}) if (*v < 0 || *v > 300) *v = 0; return b; };
    if (!span) return one(s);
    RECT b = {}; for (auto o : screens) if (o->rc.bottom == desk.bottom) b.bottom = std::max(b.bottom, one(*o).bottom); return b;
}
static wstring stamp(const wstring& p) { WIN32_FILE_ATTRIBUTE_DATA a; if (p == BUILTIN || !GetFileAttributesExW(p.c_str(), GetFileExInfoStandard, &a)) return L""; return L"|" + std::to_wstring(a.ftLastWriteTime.dwLowDateTime); }
static void renderLoop() {
    Gpu g; Audio audio; vector<Source*> src; vector<wstring> key; bool lost = false;
    if (!initGpu(g)) { PostMessageW(mainWnd, WM_FAILED, (WPARAM)-1, 0); return; }
    ComPtr<IDXGIDevice> xd; ComPtr<IDXGIAdapter> ad; ComPtr<IDXGIFactory> fac;
    g.dev.As(&xd); xd->GetAdapter(&ad); ad->GetParent(IID_PPV_ARGS(&fac));
    for (size_t i = 0; i < screens.size(); i++) {
        Screen& s = *screens[i]; s.src = -1;
        DXGI_SWAP_CHAIN_DESC d = {}; d.BufferDesc.Width = s.rc.right - s.rc.left; d.BufferDesc.Height = s.rc.bottom - s.rc.top;
        d.BufferDesc.Format = DXGI_FORMAT_B8G8R8A8_UNORM; d.SampleDesc.Count = 1; d.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
        d.BufferCount = 1; d.OutputWindow = s.hwnd; d.Windowed = TRUE; d.SwapEffect = DXGI_SWAP_EFFECT_DISCARD;   // blt model: required by layered desktop windows
        ComPtr<ID3D11Texture2D> bb;
        if (FAILED(fac->CreateSwapChain(g.dev.Get(), &d, &s.sc)) || FAILED(s.sc->GetBuffer(0, IID_PPV_ARGS(&bb))) || FAILED(g.dev->CreateRenderTargetView(bb.Get(), nullptr, &s.rtv))) continue;
        fac->MakeWindowAssociation(s.hwnd, DXGI_MWA_NO_WINDOW_CHANGES | DXGI_MWA_NO_ALT_ENTER);
    }
    // Match sources to monitors. Anything already playing carries on untouched.
    auto assign = [&]() {
        vector<Source*> was(screens.size()); vector<bool> wasSpan(screens.size());
        for (size_t i = 0; i < screens.size(); i++) { was[i] = screens[i]->src >= 0 ? src[screens[i]->src] : nullptr; wasSpan[i] = screens[i]->rspan; }
        vector<wstring> want; vector<bool> span; vector<Tune> tune; EnterCriticalSection(&pathLock); for (auto s : screens) { want.push_back(s->path); span.push_back(s->span); tune.push_back(s->tune); } LeaveCriticalSection(&pathLock);
        vector<Source*> old, now2; vector<wstring> oldKey; old.swap(src); oldKey.swap(key); now2 = old;
        for (size_t i = 0; i < screens.size(); i++) {
            Screen& s = *screens[i]; const wstring& p = want[i]; int own = -1; s.src = -1;
            if (isShader(p) && !span[i] && reactMouse && screens.size() > 1 && Shader::usesMouse(Shader::code(Shader::text(p)))) own = (int)i;        // the cursor is on one monitor, so each gets its own copy
            wstring k = p + stamp(p) + (isShader(p) && span[i] ? L"|span" : L"") + (own >= 0 ? L"|m" + std::to_wstring(own) : L"");
            RECT bar = barOf(s, span[i]); if (isShader(p)) k += L"|" + std::to_wstring(bar.left) + L"," + std::to_wstring(bar.top) + L"," + std::to_wstring(bar.right) + L"," + std::to_wstring(bar.bottom);
            for (size_t j = 0; j < key.size(); j++) if (key[j] == k) s.src = (int)j;        // same wallpaper: share one decoder
            if (s.src < 0) {
                Source* n = nullptr;
                for (size_t j = 0; j < now2.size(); j++) if (now2[j] && oldKey[j] == k) { n = now2[j]; now2[j] = nullptr; }
                if (!n) {
                    if (isShader(p)) {
                        UINT W = 0, H = 0;
                        if (span[i]) { W = desk.right - desk.left; H = desk.bottom - desk.top; }
                        else for (auto o : screens) if (own < 0 || o == &s) { W = std::max<UINT>(W, o->rc.right - o->rc.left); H = std::max<UINT>(H, o->rc.bottom - o->rc.top); }
                        auto sh = new Shader(W, H); sh->bar = bar; n = sh;
                    } else if (isImage(p)) n = new Picture; else n = new Video;
                    if (!n->open(g, p)) { delete n; n = nullptr; PostMessageW(mainWnd, WM_FAILED, i, 0); } else n->screen = own;
                }
                key.push_back(k); src.push_back(n); s.src = (int)src.size() - 1;
            }
            Source* n = src[s.src]; if (n) n->speed = tune[i].speed;
            if (n != was[i] || wasSpan[i] != span[i]) { if (fades && n && was[i] && s.drawn && !s.covered && !holdAll && s.rtv) { keepFrame(g, s, *was[i]); s.fadeAt = 0; } s.drawn = false; }
            else if (!(s.rtune == tune[i])) s.drawn = false;
            s.rpath = p; s.rspan = span[i]; s.rtune = tune[i];
        }
        for (auto o : now2) delete o;
        if (g.compiler) { FreeLibrary(g.compiler); g.compiler = nullptr; }
        double t = now(); for (auto s : screens) if (s->fromSrv && s->fadeAt == 0) s->fadeAt = t;             // the clock starts once everything has loaded
    };
    assign();
    HANDLE timer = CreateWaitableTimerExW(nullptr, nullptr, CREATE_WAITABLE_TIMER_HIGH_RESOLUTION, TIMER_ALL_ACCESS);
    if (!timer) timer = CreateWaitableTimerExW(nullptr, nullptr, 0, TIMER_ALL_ACCESS);
    while (!quitRender && !lost) {
        if (reassign.exchange(false)) assign();
        if (retune.exchange(false)) {
            EnterCriticalSection(&pathLock); for (auto s : screens) if (s->path == s->rpath && !(s->rtune == s->tune)) { s->rtune = s->tune; s->drawn = false; if (s->src >= 0 && src[s->src]) src[s->src]->speed = s->tune.speed; } LeaveCriticalSection(&pathLock);
        }
        double soonest = 1e300; bool hold = holdAll;
        auto wanted = [&](Screen* s) { return s->sc && s->rtv && (!s->drawn || (!hold && !s->covered)); };
        for (size_t j = 0; j < src.size() && !lost; j++) {
            Source* c = src[j]; if (!c) continue;
            bool active = false, fresh = false, fading = false;
            for (auto s : screens) if (s->src == (int)j && wanted(s)) { active = true; if (!s->drawn) fresh = true; if (s->fromSrv) fading = true; }
            if (!active) { c->running = false; for (auto s : screens) if (s->src == (int)j) { s->fromSrv.Reset(); s->fromTex.Reset(); } continue; }
            double t = now(); bool step = false;
            if (!c->running) { c->running = true; c->due = t; }
            if (fresh && c->due > t) c->due = t;
            if (c->due <= t + 0.0005) {
                bool skip = limit30 && !fresh && t - c->shown < 0.030;
                if (!skip) {
                    if (auto sh = c->asShader()) {
                        sh->beat = nullptr; if (sh->wantsAudio && reactAudio && !hold) { audio.update(t); sh->beat = &audio.beat; }
                        if (sh->wantsMouse) {
                            POINT p; bool have = reactMouse && GetCursorPos(&p); Screen& s = *screens[sh->screen >= 0 ? sh->screen : 0]; RECT r = s.rspan ? desk : s.rc; if (screens.size() > 1 && sh->screen < 0 && !s.rspan) have = false;
                            bool in = have && PtInRect(&r, p); float k = 1 - expf(-(float)std::min(0.1, t - c->shown) * 9), x = in ? (p.x - r.left) * (float)c->w / (r.right - r.left) : s.mx, y = in ? (p.y - r.top) * (float)c->h / (r.bottom - r.top) : s.my;
                            if (in && s.mz < 0.02f) { s.mx = x; s.my = y; } s.mx += (x - s.mx) * k; s.my += (y - s.my) * k; s.mz += ((in ? 1.f : 0.f) - s.mz) * k * 0.6f; sh->mouse[0] = s.mx; sh->mouse[1] = s.my; sh->mouse[2] = s.mz;
                        }
                    }
                    c->show(g); c->shown = t; step = true;
                }
                if (step) for (auto s : screens) if (s->src == (int)j && wanted(s)) { HRESULT hr = draw(g, *s, *c, t); if (hr == DXGI_ERROR_DEVICE_REMOVED || hr == DXGI_ERROR_DEVICE_RESET) lost = true; }
                double d = c->next(g);
                c->due = d < 0 ? 1e300 : c->due + d;
                if (c->due < now() - 0.2) c->due = now();      // fell behind: carry on from here, don't race
            }
            if (fading) {                                       // between the wallpaper's own frames, keep the fade itself smooth
                double nextFade = t + 0.015; if (!step) for (auto s : screens) if (s->src == (int)j && s->fromSrv && wanted(s)) draw(g, *s, *c, t);
                soonest = std::min(soonest, nextFade);
            }
            soonest = std::min(soonest, c->due);
        }
        if (now() - audio.used > 3 && audio.dev) audio.close();
        if (soonest > 1e299) { audio.close(); WaitForSingleObject(wake, INFINITE); continue; }   // nothing to do: zero CPU, zero GPU
        double left = soonest - now(); if (left <= 0.0005) continue;
        LARGE_INTEGER li; li.QuadPart = -(LONGLONG)(left * 1e7);
        SetWaitableTimer(timer, &li, 0, nullptr, nullptr, FALSE);
        HANDLE hs[2] = {wake, timer}; WaitForMultipleObjects(2, hs, FALSE, 1000);
    }
    audio.close(); audio.en.Reset();
    CloseHandle(timer);
    for (auto s : screens) { s->fromSrv.Reset(); s->fromTex.Reset(); s->rtv.Reset(); s->sc.Reset(); s->src = -1; }
    for (auto c : src) delete c;
    g.ctx->ClearState(); g.ctx->Flush();
    if (lost) PostMessageW(mainWnd, WM_REBUILD, 0, 0);
}
static DWORD WINAPI renderMain(void*) {
    CoInitializeEx(nullptr, COINIT_MULTITHREADED); MFStartup(MF_VERSION, MFSTARTUP_LITE);
    renderLoop();
    MFShutdown(); CoUninitialize(); return 0;
}

// ---------------------------------------------------------------- settings
static wstring dir, ini, common; static int mode; static bool autoOn, paused, pauseCovered = true, pauseGames = true;
static bool locked, displayOff;
static int shuffle; static ULONGLONG shuffleAt; static vector<wstring> bag, unplayable;   // shuffle: 0 off, 1 at startup, otherwise minutes
static wstring getS(const wchar_t* sec, const wchar_t* k, const wchar_t* def) { wchar_t b[2048]; GetPrivateProfileStringW(sec, k, def, b, 2048, ini.c_str()); return b; }
static void putS(const wchar_t* sec, const wchar_t* k, const wchar_t* v) { WritePrivateProfileStringW(sec, k, v, ini.c_str()); }
static void putB(const wchar_t* k, bool v) { putS(L"lowkey", k, v ? L"1" : L"0"); }
static bool getB(const wchar_t* k, bool d) { return getS(L"lowkey", k, d ? L"1" : L"0") == L"1"; }

// ---------------------------------------------------------------- desktop windows
static HWND progman, defView, workerW; static bool raised;
static void findDesktop() {
    defView = workerW = nullptr; progman = FindWindowW(L"Progman", nullptr);
    if (!progman) return;
    DWORD_PTR r; SendMessageTimeoutW(progman, 0x052C, 0xD, 1, SMTO_NORMAL, 1000, &r);      // ask Explorer to split icons from wallpaper
    raised = GetWindowLongPtrW(progman, GWL_EXSTYLE) & WS_EX_NOREDIRECTIONBITMAP;
    if (raised) {                                                                          // Windows 11 24H2 and later
        defView = FindWindowExW(progman, nullptr, L"SHELLDLL_DefView", nullptr);
        workerW = FindWindowExW(progman, nullptr, L"WorkerW", nullptr);
    } else EnumWindows([](HWND h, LPARAM) -> BOOL {
        if (HWND d = FindWindowExW(h, nullptr, L"SHELLDLL_DefView", nullptr)) { defView = d; workerW = FindWindowExW(nullptr, h, L"WorkerW", nullptr); }
        return TRUE;
    }, 0);
}
static void uiRefresh();
static void checkVisibility() {
    // Start with each monitor's work area and cut out every opaque window; nothing left = nothing to see.
    struct Ctx { HWND fg; bool game; vector<HRGN> left; HRGN tmp; } c{GetForegroundWindow(), false, {}, CreateRectRgn(0, 0, 0, 0)};
    for (auto s : screens) c.left.push_back(CreateRectRgnIndirect(&s->work));
    EnumWindows([](HWND h, LPARAM lp) -> BOOL {
        Ctx& c = *(Ctx*)lp;
        if (!IsWindowVisible(h) || IsIconic(h)) return TRUE;
        LONG_PTR ex = GetWindowLongPtrW(h, GWL_EXSTYLE), st = GetWindowLongPtrW(h, GWL_STYLE);
        if (ex & (WS_EX_TOOLWINDOW | WS_EX_TRANSPARENT | WS_EX_NOACTIVATE)) return TRUE;       // overlays
        RECT b; if (FAILED(DwmGetWindowAttribute(h, DWMWA_EXTENDED_FRAME_BOUNDS, &b, sizeof b)) && !GetWindowRect(h, &b)) return TRUE;
        if (b.right - b.left < 100 || b.bottom - b.top < 100) return TRUE;
        DWORD cloak = 0; DwmGetWindowAttribute(h, DWMWA_CLOAKED, &cloak, sizeof cloak); if (cloak) return TRUE;
        wchar_t cls[64] = {}; GetClassNameW(h, cls, 64);
        if (!wcscmp(cls, L"Progman") || !wcscmp(cls, L"WorkerW") || !wcscmp(cls, L"LowkeyWall")) return TRUE;
        BYTE al = 255; DWORD lf = 0; if ((ex & WS_EX_LAYERED) && GetLayeredWindowAttributes(h, nullptr, &al, &lf) && ((lf & LWA_COLORKEY) || ((lf & LWA_ALPHA) && al < 255))) return TRUE;
        SetRectRgn(c.tmp, b.left - 5, b.top - 5, b.right + 5, b.bottom + 5);                    // ignore slivers between snapped windows
        for (size_t i = 0; i < screens.size(); i++) {
            CombineRgn(c.left[i], c.left[i], c.tmp, RGN_DIFF); const RECT& m = screens[i]->rc;
            if (h == c.fg && !(st & WS_THICKFRAME) && (st & WS_CAPTION) != WS_CAPTION && b.left <= m.left && b.top <= m.top && b.right >= m.right && b.bottom >= m.bottom) c.game = true;
        }
        return TRUE;
    }, (LPARAM)&c);
    bool changed = false;
    for (size_t i = 0; i < screens.size(); i++) {
        RECT q; bool v = pauseCovered && GetRgnBox(c.left[i], &q) == NULLREGION; DeleteObject(c.left[i]);
        if (screens[i]->covered.exchange(v) != v) changed = true;
    }
    DeleteObject(c.tmp);
    bool hold = paused || locked || displayOff || (pauseGames && c.game);
    if (holdAll.exchange(hold) != hold) changed = true;
    if (changed) { SetEvent(wake); uiRefresh(); }
}
static void stopRender() {
    if (!renderThread) return;
    quitRender = true; SetEvent(wake);
    // keep answering cross-thread window messages while the render thread shuts down
    while (MsgWaitForMultipleObjects(1, &renderThread, FALSE, INFINITE, QS_SENDMESSAGE) == WAIT_OBJECT_0 + 1) { MSG m; PeekMessageW(&m, nullptr, 0, 0, PM_NOREMOVE | (QS_SENDMESSAGE << 16)); }
    CloseHandle(renderThread); renderThread = nullptr;
}
static void teardown() { stopRender(); for (auto s : screens) { if (IsWindow(s->hwnd)) DestroyWindow(s->hwnd); delete s; } screens.clear(); }
static void startRender() { checkVisibility(); quitRender = false; ResetEvent(wake); renderThread = CreateThread(nullptr, 0, renderMain, nullptr, 0, nullptr); }
struct Note { bool fav = false, day = false, night = false; Tune tune; };        // what the user said about one wallpaper
static std::map<wstring, Note> notes; static int dayFrom = 7, nightFrom = 19, pool;           // pool: shuffle from 0 everything, 1 favourites, 2 day/night lists, 3 music scenes, 4 a saved filter
static wstring noteKey(const wstring& p) { wstring k = p == BUILTIN ? p : p.substr(p.find_last_of(L"\\/") + 1); for (auto& c : k) { c = towlower(c); if (c == L'=' || c == L'[' || c == L']' || c == L';') c = L'_'; } return k; }
static Note& note(const wstring& p) {
    wstring k = noteKey(p); auto i = notes.find(k); if (i != notes.end()) return i->second;
    Note n; int f = 0, d = 0, g = 0; float a, b, c, h; if (swscanf(getS(L"library", k.c_str(), L"").c_str(), L"%d,%d,%d,%f,%f,%f,%f", &f, &d, &g, &a, &b, &c, &h) == 7) { n.fav = f; n.day = d; n.night = g; auto cl = [](float v, float lo, float hi) { return v >= lo && v <= hi ? v : 1.f; }; n.tune.speed = cl(a, 0.25f, 2); n.tune.bright = cl(b, 0.2f, 1.5f); n.tune.sat = cl(c, 0, 2); n.tune.hue = h >= -180 && h <= 180 ? h : 0; }
    return notes[k] = n;
}
static void saveNote(const wstring& p) { Note& n = note(p); wchar_t b[128]; swprintf(b, 128, L"%d,%d,%d,%.2f,%.2f,%.2f,%.0f", n.fav, n.day, n.night, n.tune.speed, n.tune.bright, n.tune.sat, n.tune.hue); bool plain = !n.fav && !n.day && !n.night && n.tune == Tune(); putS(L"library", noteKey(p).c_str(), plain ? nullptr : b); }
static bool isNight() { SYSTEMTIME t; GetLocalTime(&t); return dayFrom < nightFrom ? t.wHour < dayFrom || t.wHour >= nightFrom : t.wHour >= nightFrom && t.wHour < dayFrom; }
static void applyTune() { EnterCriticalSection(&pathLock); for (auto s : screens) s->tune = note(s->path).tune; LeaveCriticalSection(&pathLock); retune = true; SetEvent(wake); }
static void assignPaths() {
    for (auto s : screens) {
        wstring own = mode == 1 ? getS(L"monitors", s->name.c_str(), L"") : L"";
        s->path = own.empty() ? common : own; s->span = mode == 2 && screens.size() > 1; s->tune = note(s->path).tune;
    }
}
static void uiRefresh();
static void reloadWallpapers() { EnterCriticalSection(&pathLock); assignPaths(); LeaveCriticalSection(&pathLock); if (renderThread) { reassign = true; SetEvent(wake); } uiRefresh(); }
static void rebuild() {
    KillTimer(mainWnd, 2);
    teardown();
    EnumDisplayMonitors(nullptr, nullptr, [](HMONITOR m, HDC, LPRECT, LPARAM) -> BOOL {
        MONITORINFOEXW i; i.cbSize = sizeof i; if (!GetMonitorInfoW(m, &i)) return TRUE;
        auto s = new Screen; s->rc = i.rcMonitor; s->work = i.rcWork; s->name = i.szDevice; screens.push_back(s); return TRUE;
    }, 0);
#ifdef FAKE3        // test builds: pretend one display is three
    if (screens.size() == 1) { RECT f = screens[0]->rc; int w = f.right / 3; for (int i = 0; i < 3; i++) { Screen* q = i ? new Screen : screens[0]; if (i) screens.push_back(q); q->rc = q->work = {i * w, 0, (i + 1) * w, w * 9 / 16}; q->name = L"D" + std::to_wstring(i); } }
#endif
    std::sort(screens.begin(), screens.end(), [](Screen* a, Screen* b) { return a->rc.left != b->rc.left ? a->rc.left < b->rc.left : a->rc.top < b->rc.top; });
    if (screens.empty()) return;
    desk = screens[0]->rc; for (auto s : screens) { RECT u; UnionRect(&u, &desk, &s->rc); desk = u; }
    assignPaths(); findDesktop();
    HWND parent = !raised && workerW ? workerW : progman;
    for (auto s : screens) {
        RECT r = s->rc; if (parent) MapWindowPoints(nullptr, parent, (POINT*)&r, 2);
        s->hwnd = CreateWindowExW(WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW | (raised ? WS_EX_LAYERED : 0), L"LowkeyWall", L"", (parent ? WS_CHILD : WS_POPUP) | WS_DISABLED,
                                  r.left, r.top, r.right - r.left, r.bottom - r.top, parent, nullptr, GetModuleHandleW(nullptr), nullptr);
        if (raised) SetLayeredWindowAttributes(s->hwnd, 0, 255, LWA_ALPHA);
        bool besideIcons = parent && parent == progman && defView;
        SetWindowPos(s->hwnd, besideIcons ? defView : parent ? HWND_TOP : HWND_BOTTOM, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_SHOWWINDOW);
    }
    if (raised && workerW) SetWindowPos(workerW, HWND_BOTTOM, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
    startRender(); uiRefresh();
}

// ---------------------------------------------------------------- tray
static NOTIFYICONDATAW nid;
static void balloon(const wchar_t* title, const wstring& text) {
    nid.uFlags = NIF_INFO; lstrcpynW(nid.szInfoTitle, title, 64); lstrcpynW(nid.szInfo, text.c_str(), 256); nid.dwInfoFlags = NIIF_NONE;
    Shell_NotifyIconW(NIM_MODIFY, &nid);
}
static void addTray() {
    nid.cbSize = sizeof nid; nid.hWnd = mainWnd; nid.uID = 1; nid.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP; nid.uCallbackMessage = WM_TRAY;
    nid.hIcon = (HICON)LoadImageW(GetModuleHandleW(nullptr), MAKEINTRESOURCEW(1), IMAGE_ICON, GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON), LR_SHARED);
    lstrcpynW(nid.szTip, APP, 128); Shell_NotifyIconW(NIM_ADD, &nid);
}
static wstring exePath() { wchar_t b[2048]; GetModuleFileNameW(nullptr, b, 2048); return b; }
static bool autostart() { return RegGetValueW(HKEY_CURRENT_USER, RUNKEY, APP, RRF_RT_REG_SZ, nullptr, nullptr, nullptr) == ERROR_SUCCESS; }
static void setAutostart(bool on) {
    if (on) { wstring v = L"\"" + exePath() + L"\" --quiet"; RegSetKeyValueW(HKEY_CURRENT_USER, RUNKEY, APP, REG_SZ, v.c_str(), (DWORD)(v.size() + 1) * 2); }
    else RegDeleteKeyValueW(HKEY_CURRENT_USER, RUNKEY, APP);
}
static vector<wstring> library() {
    vector<wstring> v{BUILTIN}; WIN32_FIND_DATAW f; HANDLE h = FindFirstFileW((dir + L"wallpapers\\*").c_str(), &f);
    if (h != INVALID_HANDLE_VALUE) {
        do { wstring p = dir + L"wallpapers\\" + f.cFileName; if (!(f.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) && (isVideo(p) || isImage(p) || isShader(p)) && v.size() < 900) v.push_back(p); } while (FindNextFileW(h, &f));
        FindClose(h);
    }
    return v;
}
static vector<wstring> browse(HWND owner) {
    vector<wchar_t> b(32768); OPENFILENAMEW o = {}; o.lStructSize = sizeof o; o.hwndOwner = owner; o.lpstrFile = b.data(); o.nMaxFile = (DWORD)b.size();
    o.lpstrFilter = L"Wallpapers\0*.mp4;*.m4v;*.mov;*.wmv;*.avi;*.mkv;*.webm;*.gif;*.png;*.jpg;*.jpeg;*.bmp;*.hlsl\0";
    o.Flags = OFN_FILEMUSTEXIST | OFN_NOCHANGEDIR | OFN_HIDEREADONLY | OFN_EXPLORER | OFN_ALLOWMULTISELECT; o.lpstrTitle = L"Add wallpapers";
    vector<wstring> v; if (!GetOpenFileNameW(&o)) return v;
    wstring d = b.data(); const wchar_t* p = b.data() + d.size() + 1;
    if (!*p) v.push_back(d); else for (; *p; p += wcslen(p) + 1) v.push_back(d + L"\\" + p);
    return v;
}
static void armShuffle();
static void choose(int mon, const wstring& p) {        // mon -1 = the shared wallpaper
    if (mon < 0) { common = p; putS(L"lowkey", L"wallpaper", p.c_str()); }
    else if (mon < (int)screens.size()) putS(L"monitors", screens[mon]->name.c_str(), p.c_str());
    armShuffle(); reloadWallpapers();
}
static void setMode(int m) { if (m == mode) return; mode = m; putS(L"lowkey", L"mode", std::to_wstring(m).c_str()); reloadWallpapers(); }
static void dropWallpaper(const wstring& p) {           // stop using a file that is about to be deleted
    stopRender();
    if (!_wcsicmp(common.c_str(), p.c_str())) { common = BUILTIN; putS(L"lowkey", L"wallpaper", BUILTIN); }
    for (auto s : screens) if (!_wcsicmp(getS(L"monitors", s->name.c_str(), L"").c_str(), p.c_str())) putS(L"monitors", s->name.c_str(), nullptr);
    assignPaths(); if (!screens.empty()) startRender();
}
static void addFiles(const vector<wstring>& files);
static void armShuffle() { shuffleAt = shuffle > 1 ? GetTickCount64() + shuffle * 60000ull : 0; }
static bool isMusic(const wstring& p) {       // does this scene follow the music? remembered per version of the file
    if (!isShader(p)) return false; static std::map<wstring, bool> known; wstring k = p + stamp(p); auto i = known.find(k); return i != known.end() ? i->second : known[k] = Shader::usesAudio(Shader::code(Shader::text(p)));
}
// ---- filters: type + favourite/day/night + tags + search words, all of which must fit
static wstring prettyName(const wstring& p);
static wstring lower(wstring s) { CharLowerBuffW(&s[0], (DWORD)s.size()); return s; }
static vector<wstring> splitTags(const wstring& s) {
    vector<wstring> v; wstring w; for (wchar_t c : lower(s) + L",") if (c == L',') { while (!w.empty() && w.back() == L' ') w.pop_back(); if (!w.empty() && w != L"-" && std::find(v.begin(), v.end(), w) == v.end()) v.push_back(w); w.clear(); } else if (c >= L' ' && c != L'|' && c != L'"' && (c != L' ' || !w.empty())) w += c; return v;
}
static wstring joinTags(const vector<wstring>& v) { wstring o; for (auto& t : v) o += (o.empty() ? L"" : L",") + t; return o; }
struct Info { bool scene = false, music = false, video = false, image = false; vector<wstring> tags; wstring words; };       // what the filters know about one wallpaper
static wstring tagFile() { return dir + L"wallpapers\\tags.ini"; }
static Info info(const wstring& p) {
    static std::map<wstring, std::pair<wstring, wstring>> known;                                                                // a scene's own description and "// tags:", per version of the file
    Info n; n.scene = isShader(p); n.music = isMusic(p); n.video = isVideo(p) || ext(p) == L".gif"; n.image = isImage(p) && !n.video; wstring about, tags;
    if (n.scene) {
        wstring k = p + stamp(p); auto i = known.find(k);
        if (i == known.end()) {
            std::string b = Shader::text(p), a = b.substr(0, b.find('\n')), t; size_t at = b.find("// tags:"); if (at != std::string::npos && at < 2000) t = b.substr(at + 8, b.find('\n', at) - at - 8);
            if (Shader::usesMouse(Shader::code(b))) t += ",mouse"; auto w = [](const std::string& s) { wstring o; for (char c : s) if ((unsigned char)c >= 32) o += (wchar_t)(unsigned char)c; return o; }; i = known.insert({k, {w(a), w(t)}}).first;
        }
        about = i->second.first; tags = i->second.second;
    }
    wchar_t b[1024]; GetPrivateProfileStringW(L"tags", noteKey(p).c_str(), L"", b, 1024, tagFile().c_str()); if (*b) tags = b;       // tags the user edited win
    n.tags = splitTags(tags); n.words = L" " + lower(prettyName(p) + L" " + about + L" " + joinTags(n.tags)) + (n.scene ? L" live scene" : n.video ? L" video" : L" image picture photo still") + (n.music ? L" music" : L"") + (ext(p) == L".gif" ? L" gif" : L"");
    if (std::find(n.tags.begin(), n.tags.end(), L"blocky") != n.tags.end()) n.words += L" minecraft mc";
    for (auto& c : n.words) if (c == L',' || c == L'-' || c == L'/' || c == L'.' || c == L'(') c = L' '; return n;
}
static void saveTags(const wstring& p, const vector<wstring>& v) {
    wstring f = tagFile(); if (GetFileAttributesW(f.c_str()) == INVALID_FILE_ATTRIBUTES) { HANDLE h = CreateFileW(f.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_NEW, 0, nullptr); if (h != INVALID_HANDLE_VALUE) { DWORD n; WriteFile(h, L"\uFEFF[tags]\r\n", 18, &n, nullptr); CloseHandle(h); } }     // a BOM makes Windows keep it Unicode
    WritePrivateProfileStringW(L"tags", noteKey(p).c_str(), v.empty() ? L"-" : joinTags(v).c_str(), f.c_str());
}
static wstring tagName(wstring t) { if (t == L"mouse") return L"Reacts to mouse"; if (!t.empty()) CharUpperBuffW(&t[0], 1); return t; }
struct Filter {
    int type = 0; bool own[3] = {}; vector<wstring> tags; wstring find;         // type: 0 all, 1 live scenes, 2 music, 3 videos, 4 images. own: favourite, day, night
    bool any() const { return type || own[0] || own[1] || own[2] || !tags.empty() || !find.empty(); }
    bool has(const wstring& t) const { return std::find(tags.begin(), tags.end(), t) != tags.end(); }
    void flip(const wstring& t) { auto i = std::find(tags.begin(), tags.end(), t); if (i == tags.end()) tags.push_back(t); else tags.erase(i); }
    bool match(const Info& n, const Note& o) const {
        if ((type == 1 && !n.scene) || (type == 2 && !n.music) || (type == 3 && !n.video) || (type == 4 && !n.image) || (own[0] && !o.fav) || (own[1] && !o.day) || (own[2] && !o.night)) return false;
        for (auto& t : tags) if (std::find(n.tags.begin(), n.tags.end(), t) == n.tags.end()) return false;
        wstring w; for (wchar_t c : lower(find) + L" ") if (c == L' ' || c == L'-') { if (!w.empty() && n.words.find(L" " + w) == wstring::npos) return false; w.clear(); } else w += c; return true;
    }
    wstring name() const {
        static const wchar_t *T[] = {L"", L"Live scenes", L"Music", L"Videos", L"Images"}, *O[] = {L"Favourites", L"Day", L"Night"}; wstring o; auto add = [&](const wstring& s) { o += (o.empty() ? L"" : L" + ") + s; };
        if (type) add(T[type]); for (int i = 0; i < 3; i++) if (own[i]) add(O[i]); for (auto& t : tags) add(tagName(t)); if (!find.empty()) add(L"\u201C" + find + L"\u201D"); return o;
    }
    wstring pack() const { return std::to_wstring(type) + L"|" + std::to_wstring(own[0] + own[1] * 2 + own[2] * 4) + L"|" + joinTags(tags) + L"|" + find; }
    void unpack(const wstring& s) { vector<wstring> v(1); for (wchar_t c : s) if (c == L'|') v.push_back(L""); else v.back() += c; *this = Filter(); if (v.size() != 4) return; type = std::max(0, std::min(4, _wtoi(v[0].c_str()))); int o = _wtoi(v[1].c_str()); for (int i = 0; i < 3; i++) own[i] = o >> i & 1; tags = splitTags(v[2]); find = v[3]; }
};
static Filter poolFilter;                       // shuffle from 4: a filter the user picked
static bool inPool(const wstring& p) { if (!pool) return true; if (pool == 4) return poolFilter.match(info(p), note(p)); if (pool == 3) return isMusic(p); const Note& n = note(p); return pool == 1 ? n.fav : isNight() ? n.night : n.day; }
static vector<wstring> poolFiles() { vector<wstring> a = library(), v; for (auto& p : a) if (inPool(p)) v.push_back(p); return v.empty() ? a : v; }
static wstring draw1(const vector<wstring>& avoid) {     // deal from a shuffled deck, so everything shows once before anything repeats
    auto in = [](const vector<wstring>& v, const wstring& p) { for (auto& x : v) if (!_wcsicmp(x.c_str(), p.c_str())) return true; return false; };
    for (int pass = 0; pass < 2; pass++) {
        for (size_t i = bag.size(); i-- > 0;) if (!in(avoid, bag[i]) && !in(unplayable, bag[i]) && (bag[i] == BUILTIN || GetFileAttributesW(bag[i].c_str()) != INVALID_FILE_ATTRIBUTES)) { wstring p = bag[i]; bag.erase(bag.begin() + i); return p; }
        bag = poolFiles(); for (size_t i = bag.size(); i > 1; i--) std::swap(bag[i - 1], bag[rand() % i]);
    }
    return L"";
}
static void shuffleNow() {
    vector<wstring> avoid;
    if (mode == 1 && screens.size() > 1) {
        for (auto s : screens) avoid.push_back(s->path);
        for (auto s : screens) { wstring p = draw1(avoid); if (p.empty()) p = draw1({s->path}); if (!p.empty()) { avoid.push_back(p); putS(L"monitors", s->name.c_str(), p.c_str()); } }
    } else { wstring p = draw1({common}); if (!p.empty()) { common = p; putS(L"lowkey", L"wallpaper", p.c_str()); } }
    armShuffle(); reloadWallpapers();
}
static void setPool(int p) { pool = p; putS(L"lowkey", L"shuffleFrom", std::to_wstring(p).c_str()); bag.clear(); }
static void setShuffle(int m) { shuffle = m; putS(L"lowkey", L"shuffle", std::to_wstring(m).c_str()); armShuffle(); if (m > 1) shuffleNow(); }
#include "ui.h"
static void uiRefresh() { if (ui) ui->redraw(); }
struct AddTask { vector<wstring> in, out; int bad = 0; };
static void addFiles(const vector<wstring>& files) {    // copy into the library on a worker thread, so big videos don't freeze anything
    auto j = new AddTask; j->in = files; if (ui) { ui->adding++; ui->redraw(); }
    HANDLE t = CreateThread(nullptr, 0, [](void* a) -> DWORD {
        auto j = (AddTask*)a; wstring lib = dir + L"wallpapers\\";
        for (auto& f : j->in) {
            if (!isVideo(f) && !isImage(f) && !isShader(f)) { j->bad++; continue; }
            if (f.size() > lib.size() && !_wcsnicmp(f.c_str(), lib.c_str(), lib.size())) { j->out.push_back(f); continue; }   // already in the library
            WIN32_FILE_ATTRIBUTE_DATA A, B; wstring n = baseName(f), to = lib + n; if (!GetFileAttributesExW(f.c_str(), GetFileExInfoStandard, &A)) { j->bad++; continue; }
            bool same = false;
            for (int k = 2; GetFileAttributesExW(to.c_str(), GetFileExInfoStandard, &B); k++) {
                if (A.nFileSizeLow == B.nFileSizeLow && A.nFileSizeHigh == B.nFileSizeHigh && !CompareFileTime(&A.ftLastWriteTime, &B.ftLastWriteTime)) { same = true; break; }
                size_t d = n.find_last_of(L'.'); to = lib + n.substr(0, d) + L" (" + std::to_wstring(k) + L")" + n.substr(d);
            }
            if (same || (mp4::fragmented(f) ? mp4::rewrite(f, to) : false) || CopyFileW(f.c_str(), to.c_str(), TRUE)) j->out.push_back(to); else j->bad++;
        }
        PostMessageW(mainWnd, WM_ADDED, 0, (LPARAM)j); return 0;
    }, j, 0, nullptr);
    if (t) CloseHandle(t); else delete j;
}
static void menu() {
    HMENU m = CreatePopupMenu(); AppendMenuW(m, MF_STRING, 1, L"Open Lowkey"); SetMenuDefaultItem(m, 1, FALSE);
    AppendMenuW(m, MF_STRING, 2, L"Shuffle now"); AppendMenuW(m, MF_STRING, 3, paused ? L"Resume" : L"Pause");
    AppendMenuW(m, MF_SEPARATOR, 0, nullptr); AppendMenuW(m, MF_STRING, 4, L"Quit");
    POINT p; GetCursorPos(&p); SetForegroundWindow(mainWnd);
    int id = TrackPopupMenu(m, TPM_RETURNCMD | TPM_RIGHTBUTTON, p.x, p.y, 0, mainWnd, nullptr); DestroyMenu(m);
    if (id == 1) showUI();
    else if (id == 2) shuffleNow();
    else if (id == 3) { paused = !paused; checkVisibility(); }
    else if (id == 4) DestroyWindow(mainWnd);
}
static LRESULT CALLBACK wallProc(HWND h, UINT m, WPARAM w, LPARAM l) {
    if (m == WM_ERASEBKGND) return 1;
    if (m == WM_PAINT) { ValidateRect(h, nullptr); return 0; }
    return DefWindowProcW(h, m, w, l);
}
static void CALLBACK winEvent(HWINEVENTHOOK, DWORD, HWND, LONG, LONG, DWORD, DWORD) { SetTimer(mainWnd, 3, 60, nullptr); }
static LRESULT CALLBACK mainProc(HWND h, UINT m, WPARAM w, LPARAM l) {
    static UINT taskbar = RegisterWindowMessageW(L"TaskbarCreated");
    static const GUID displayState = {0x6fe69556, 0x704a, 0x47a0, {0x8f, 0x24, 0xc2, 0x8d, 0x93, 0x6f, 0xda, 0x47}};
    if (m == taskbar) { addTray(); SetTimer(h, 2, 1500, nullptr); return 0; }                 // Explorer restarted
    switch (m) {
    case WM_CREATE: RegisterPowerSettingNotification(h, &displayState, DEVICE_NOTIFY_WINDOW_HANDLE); WTSRegisterSessionNotification(h, NOTIFY_FOR_THIS_SESSION); return 0;
    case WM_TRAY: if (l == WM_RBUTTONUP) menu(); else if (l == WM_LBUTTONUP) showUI(); return 0;
    case WM_DISPLAYCHANGE: SetTimer(h, 2, 800, nullptr); return 0;
    case WM_SETTINGCHANGE:                                    // taskbar moved, resized or set to auto-hide
        if (w == SPI_SETWORKAREA) { bool moved = false; for (auto s : screens) { MONITORINFO i = {sizeof i}; if (GetMonitorInfoW(MonitorFromRect(&s->rc, MONITOR_DEFAULTTONEAREST), &i) && !EqualRect(&i.rcWork, &s->work)) moved = true; } if (moved) SetTimer(h, 2, 800, nullptr); }
        return 0;
    case WM_REBUILD: SetTimer(h, 2, 1500, nullptr); return 0;
    case WM_TIMER:
        if (w == 2) rebuild();
        else if (w == 5) { KillTimer(h, 5); DeleteFileW((dir + L"Lowkey update.exe").c_str()); DeleteFileW((dir + L"Drift update.exe").c_str()); SetTimer(h, 6, 5000, nullptr); }
        else if (w == 6) {                          // an update put next to the app installs itself, once it has finished copying
            static ULONGLONG seen; static bool ran; WIN32_FILE_ATTRIBUTE_DATA a, me; wstring f = dir + L"Lowkey update.exe"; if (!GetFileAttributesExW(f.c_str(), GetFileExInfoStandard, &a)) { seen = 0; return 0; }
            ULONGLONG k = ((ULONGLONG)a.ftLastWriteTime.dwHighDateTime << 32 | a.ftLastWriteTime.dwLowDateTime) + a.nFileSizeLow + 1; if (k != seen) { seen = k; return 0; }
            if (GetFileAttributesExW(exePath().c_str(), GetFileExInfoStandard, &me) && me.nFileSizeLow == a.nFileSizeLow && !CompareFileTime(&me.ftLastWriteTime, &a.ftLastWriteTime)) { DeleteFileW(f.c_str()); return 0; }       // it's the one we just installed
            if (!ran) { ran = true; ShellExecuteW(nullptr, L"open", f.c_str(), ui ? nullptr : L"--quiet", dir.c_str(), SW_SHOW); }
        }
        else {
            if (w == 3) KillTimer(h, 3);
            bool gone = false; for (auto s : screens) if (!IsWindow(s->hwnd)) gone = true;
            static bool wasNight = isNight(); if (w == 1 && isNight() != wasNight) { wasNight = !wasNight; if (pool == 2) { bag.clear(); if (shuffle && !paused) shuffleAt = 1; } }     // day list <-> night list
            if (w == 1 && shuffleAt && GetTickCount64() >= shuffleAt && !holdAll) shuffleNow();      // waits while paused, locked or gaming
            if (gone) { if (FindWindowW(L"Progman", nullptr)) rebuild(); } else checkVisibility();
        }
        return 0;
    case WM_FAILED:
        if ((int)w >= 0 && w < screens.size() && shuffle) { unplayable.push_back(screens[w]->path); shuffleNow(); return 0; }       // skip files that won't play
        if ((int)w < 0) balloon(L"Lowkey couldn't start the graphics device", L"Updating your GPU driver usually fixes this.");
        else if (w < screens.size() && ui) ui->say(L"Can't play " + prettyName(screens[w]->path) + (isShader(screens[w]->path) ? L". It has a shader error." : L". Try an H.264 MP4."));
        else if (w < screens.size()) balloon(L"Can't play this wallpaper", baseName(screens[w]->path) + (isShader(screens[w]->path) ? L" has a shader error." : L" isn't in a format Windows can decode. Try an H.264 MP4."));
        return 0;
    case WM_COPYDATA: { auto c = (COPYDATASTRUCT*)l; if (c->dwData == 1 && c->cbData >= 2 && c->cbData < 4096) addFiles({wstring((wchar_t*)c->lpData, c->cbData / 2)}); else if (c->dwData == 2) PostMessageW(h, WM_TRAY, 0, WM_LBUTTONUP); return TRUE; }
    case WM_ADDED: {
        auto j = (AddTask*)l; if (ui) { if (ui->adding) ui->adding--; if (!j->out.empty()) ui->flt = Filter(); ui->reload(); }
        if (j->out.size() == 1) choose(mode == 1 && ui && screens.size() > 1 ? ui->sel : -1, j->out[0]);      // one file: use it right away
        if (j->bad && ui) ui->say(j->bad == 1 ? L"One file couldn't be added. Lowkey takes videos, GIFs, images and .hlsl scenes." : L"Some files couldn't be added. Lowkey takes videos, GIFs, images and .hlsl scenes.");
        delete j; return 0;
    }
    case WM_WTSSESSION_CHANGE: if (w == WTS_SESSION_LOCK) locked = true; else if (w == WTS_SESSION_UNLOCK) locked = false; checkVisibility(); return 0;
    case WM_POWERBROADCAST: if (w == PBT_POWERSETTINGCHANGE) { auto p = (POWERBROADCAST_SETTING*)l; if (IsEqualGUID(p->PowerSetting, displayState)) { displayOff = p->Data[0] == 0; checkVisibility(); } } return TRUE;
    case WM_ENDSESSION: if (w) stopRender(); return 0;
    case WM_DESTROY:
        if (ui) DestroyWindow(ui->h);
        Shell_NotifyIconW(NIM_DELETE, &nid); teardown();
        if (!raised) SystemParametersInfoW(SPI_SETDESKWALLPAPER, 0, nullptr, 0);              // repaint the normal wallpaper
        PostQuitMessage(0); return 0;
    }
    return DefWindowProcW(h, m, w, l);
}
static void fixPins(const wstring& home) {                 // a taskbar pin made for Drift.exe should open Lowkey.exe
    wchar_t ad[MAX_PATH]; if (!GetEnvironmentVariableW(L"APPDATA", ad, MAX_PATH)) return;
    CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    wstring dir = wstring(ad) + L"\\Microsoft\\Internet Explorer\\Quick Launch\\User Pinned\\TaskBar\\", was = home + L"Drift.exe", to = home + L"Lowkey.exe"; WIN32_FIND_DATAW f; HANDLE h = FindFirstFileW((dir + L"*.lnk").c_str(), &f);
    if (h != INVALID_HANDLE_VALUE) {
        do {
            ComPtr<IShellLinkW> l; ComPtr<IPersistFile> p; wchar_t at[1024] = {}; wstring lnk = dir + f.cFileName;
            if (FAILED(CoCreateInstance(CLSID_ShellLink, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&l))) || FAILED(l.As(&p)) || FAILED(p->Load(lnk.c_str(), STGM_READWRITE)) || FAILED(l->GetPath(at, 1024, nullptr, SLGP_RAWPATH)) || _wcsicmp(at, was.c_str())) continue;
            l->SetPath(to.c_str()); l->SetWorkingDirectory(home.c_str()); l->SetIconLocation(to.c_str(), 0); l->SetDescription(L"Lowkey");
            if (SUCCEEDED(p->Save(lnk.c_str(), TRUE))) SHChangeNotify(SHCNE_UPDATEITEM, SHCNF_PATHW | SHCNF_FLUSH, lnk.c_str(), nullptr);
        } while (FindNextFileW(h, &f));
        FindClose(h);
    }
    CoUninitialize();
}
static void fromDrift(const wstring& home) {               // the app used to be called Drift: bring its settings and startup entry along
    wstring was = home + L"drift.ini", to = home + L"lowkey.ini"; HANDLE f = CreateFileW(was.c_str(), GENERIC_READ, 0, nullptr, OPEN_EXISTING, 0, nullptr);
    if (f != INVALID_HANDLE_VALUE) {
        DWORD n = GetFileSize(f, nullptr), got = 0; wstring t(n / 2, L'\0'); bool ok = n < (1u << 22) && ReadFile(f, &t[0], n / 2 * 2, &got, nullptr) && got == n / 2 * 2; CloseHandle(f);
        size_t p = t.find(L"[drift]"); if (p != wstring::npos) t.replace(p, 7, L"[lowkey]");
        if (ok) { HANDLE o = CreateFileW(to.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_NEW, 0, nullptr); if (o != INVALID_HANDLE_VALUE) { DWORD w; ok = WriteFile(o, t.data(), (DWORD)t.size() * 2, &w, nullptr) && w == t.size() * 2; CloseHandle(o); if (ok) DeleteFileW(was.c_str()); else DeleteFileW(to.c_str()); } }
    }
    if (RegGetValueW(HKEY_CURRENT_USER, RUNKEY, L"Drift", RRF_RT_REG_SZ, nullptr, nullptr, nullptr) == ERROR_SUCCESS) {
        wstring v = L"\"" + home + L"Lowkey.exe\" --quiet"; if (RegSetKeyValueW(HKEY_CURRENT_USER, RUNKEY, APP, REG_SZ, v.c_str(), (DWORD)(v.size() + 1) * 2) == ERROR_SUCCESS) RegDeleteKeyValueW(HKEY_CURRENT_USER, RUNKEY, L"Drift");
    }
    DeleteFileW((home + L"Drift.exe").c_str());
}
int WINAPI wWinMain(HINSTANCE inst, HINSTANCE, PWSTR, int) {
    wstring me = exePath(), home = me.substr(0, me.find_last_of(L'\\') + 1), self = me.substr(home.size());
    if (!_wcsicmp(self.c_str(), L"Lowkey update.exe") || !_wcsicmp(self.c_str(), L"Drift update.exe")) {       // we are an update: ask the running app to quit, take its place, start it
        auto running = [] { HWND o = FindWindowW(L"LowkeyMain", nullptr); return o ? o : FindWindowW(L"DriftMain", nullptr); };
        for (int i = 0; i < 100; i++) { HWND o = running(); if (!o) break; if (i % 20 == 0) PostMessageW(o, WM_CLOSE, 0, 0); Sleep(100); }
        for (int i = 0; i < 50; i++) {
            if (CopyFileW(me.c_str(), (home + L"Lowkey.exe").c_str(), FALSE)) {
                WIN32_FIND_DATAW f; wstring from = home + L"update\\"; HANDLE h = FindFirstFileW((from + L"*").c_str(), &f);            // new and improved scenes that need this version
                if (h != INVALID_HANDLE_VALUE) { do { if (!(f.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY)) MoveFileExW((from + f.cFileName).c_str(), (home + L"wallpapers\\" + f.cFileName).c_str(), MOVEFILE_REPLACE_EXISTING | MOVEFILE_COPY_ALLOWED); } while (FindNextFileW(h, &f)); FindClose(h); RemoveDirectoryW(from.c_str()); }
                fromDrift(home); fixPins(home); ShellExecuteW(nullptr, L"open", (home + L"Lowkey.exe").c_str(), wcsstr(GetCommandLineW(), L"--quiet") ? L"--quiet" : nullptr, home.c_str(), SW_SHOW); return 0;
            }
            Sleep(200);
        }
        MessageBoxW(nullptr, L"Couldn't replace Lowkey.exe. Quit Lowkey from its tray icon and run this again.", L"Lowkey update", MB_OK | MB_ICONWARNING); return 1;
    }
    int argc = 0; LPWSTR* argv = CommandLineToArgvW(GetCommandLineW(), &argc); wstring arg;
    bool quiet = argc > 1 && !wcscmp(argv[1], L"--quiet");
    if (argc > 1 && !quiet) { wchar_t full[2048]; if (GetFullPathNameW(argv[1], 2048, full, nullptr)) arg = full; }
    CreateMutexW(nullptr, TRUE, L"Local\\LowkeyWallpaper");
    if (GetLastError() == ERROR_ALREADY_EXISTS) {                                             // already running: hand the file over
        HWND o = FindWindowW(L"LowkeyMain", nullptr);
        if (o && !quiet) { DWORD pid; GetWindowThreadProcessId(o, &pid); AllowSetForegroundWindow(pid); COPYDATASTRUCT c = {arg.empty() ? 2ull : 1ull, (DWORD)arg.size() * 2, (void*)arg.data()}; SendMessageW(o, WM_COPYDATA, 0, (LPARAM)&c); }
        return 0;
    }
    SetPriorityClass(GetCurrentProcess(), BELOW_NORMAL_PRIORITY_CLASS);
    CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    dir = exePath(); dir.resize(dir.find_last_of(L'\\') + 1); ini = dir + L"lowkey.ini";
    CreateDirectoryW((dir + L"wallpapers").c_str(), nullptr);
    bool first = GetFileAttributesW(ini.c_str()) == INVALID_FILE_ATTRIBUTES;
    if (first) { HANDLE f = CreateFileW(ini.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_NEW, 0, nullptr); if (f != INVALID_HANDLE_VALUE) { DWORD n; WriteFile(f, "\xFF\xFE", 2, &n, nullptr); CloseHandle(f); } }
    common = getS(L"lowkey", L"wallpaper", BUILTIN); if (common != BUILTIN && GetFileAttributesW(common.c_str()) == INVALID_FILE_ATTRIBUTES) common = BUILTIN; mode = std::max(0, std::min(2, _wtoi(getS(L"lowkey", L"mode", L"0").c_str()))); limit30 = getB(L"limit30", false); reactAudio = getB(L"music", true); reactMouse = getB(L"mouse", true); fades = getB(L"fades", true); pool = std::max(0, std::min(4, _wtoi(getS(L"lowkey", L"shuffleFrom", L"0").c_str()))); poolFilter.unpack(getS(L"lowkey", L"shuffleFilter", L"")); if (pool == 4 && !poolFilter.any()) pool = 0;
    dayFrom = std::max(0, std::min(23, _wtoi(getS(L"lowkey", L"dayFrom", L"7").c_str()))); nightFrom = std::max(0, std::min(23, _wtoi(getS(L"lowkey", L"nightFrom", L"19").c_str()))); pauseCovered = getB(L"sleepCovered", true); pauseGames = getB(L"sleepGames", true);
    InitializeCriticalSection(&pathLock);
    wake = CreateEventW(nullptr, FALSE, FALSE, nullptr);
    WNDCLASSW c = {}; c.hInstance = inst; c.lpfnWndProc = wallProc; c.lpszClassName = L"LowkeyWall"; c.hCursor = LoadCursorW(nullptr, (LPCWSTR)IDC_ARROW); RegisterClassW(&c);
    c.lpfnWndProc = mainProc; c.lpszClassName = L"LowkeyMain"; RegisterClassW(&c);
    mainWnd = CreateWindowExW(WS_EX_TOOLWINDOW, L"LowkeyMain", APP, WS_POPUP, 0, 0, 0, 0, nullptr, nullptr, inst, nullptr);
    addTray(); rebuild();
    srand((unsigned)(GetTickCount64() ^ GetCurrentProcessId())); shuffle = _wtoi(getS(L"lowkey", L"shuffle", L"0").c_str()); if (shuffle < 0 || shuffle > 1440) shuffle = 0;
    if (shuffle && arg.empty()) shuffleNow();
    if (!arg.empty()) addFiles({arg});
    if (!quiet) showUI();
    if (first) balloon(L"Lowkey is running", L"It lives here in the tray. Click to open it again.");
    SetTimer(mainWnd, 1, 1000, nullptr); SetTimer(mainWnd, 5, 4000, nullptr);
    SetWinEventHook(EVENT_SYSTEM_FOREGROUND, EVENT_SYSTEM_FOREGROUND, nullptr, winEvent, 0, 0, WINEVENT_OUTOFCONTEXT);
    SetWinEventHook(EVENT_SYSTEM_MINIMIZESTART, EVENT_SYSTEM_MINIMIZEEND, nullptr, winEvent, 0, 0, WINEVENT_OUTOFCONTEXT);
    MSG m; while (GetMessageW(&m, nullptr, 0, 0) > 0) { TranslateMessage(&m); DispatchMessageW(&m); }
    return 0;
}
