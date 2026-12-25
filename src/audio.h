// Listens to what the PC is playing (the output, never the microphone). Nothing is recorded or kept.
#include <mmdeviceapi.h>
#include <audioclient.h>
#include "beat.h"
struct PeakMeter : IUnknown { virtual HRESULT STDMETHODCALLTYPE GetPeakValue(float*) = 0; };           // first method of IAudioMeterInformation
static const IID IID_PeakMeter = {0xC02216F6, 0x8C67, 0x4B5B, {0x9D, 0x00, 0xD0, 0x08, 0xE7, 0x3E, 0x00, 0x64}};
struct Audio {
    Beat beat; ComPtr<IMMDeviceEnumerator> en; ComPtr<IMMDevice> dev; ComPtr<IAudioClient> cl; ComPtr<IAudioCaptureClient> cap; ComPtr<PeakMeter> meter;
    wstring id; int ch = 2; bool isFloat = true, on = false; double used = -100, last = 0, look = 0, heard = 0; vector<float> buf;
    void closeStream() { if (cl) cl->Stop(); cap.Reset(); cl.Reset(); on = false; }
    void close() { closeStream(); meter.Reset(); dev.Reset(); id.clear(); look = 0; }
    static wstring idOf(IMMDevice* d) { LPWSTR s = nullptr; wstring r; if (d && SUCCEEDED(d->GetId(&s)) && s) { r = s; CoTaskMemFree(s); } return r; }
    bool openStream() {
        WAVEFORMATEX* f = nullptr; if (FAILED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, nullptr, (void**)cl.ReleaseAndGetAddressOf())) || FAILED(cl->GetMixFormat(&f)) || !f) { cl.Reset(); return false; }
        ch = f->nChannels; beat.rate = (float)f->nSamplesPerSec; WORD tag = f->wFormatTag; if (tag == WAVE_FORMAT_EXTENSIBLE) tag = (WORD)((WAVEFORMATEXTENSIBLE*)f)->SubFormat.Data1;
        isFloat = tag == 3 && f->wBitsPerSample == 32; bool ok = isFloat || (tag == 1 && f->wBitsPerSample == 16);
        ok = ok && SUCCEEDED(cl->Initialize(AUDCLNT_SHAREMODE_SHARED, AUDCLNT_STREAMFLAGS_LOOPBACK, 2000000, 0, f, nullptr)) && SUCCEEDED(cl->GetService(__uuidof(IAudioCaptureClient), (void**)cap.ReleaseAndGetAddressOf())) && SUCCEEDED(cl->Start());
        CoTaskMemFree(f); if (!ok) closeStream(); on = ok; return ok;
    }
    void update(double t) {                                    // once per drawn frame, only while a music scene is on screen
        used = t; float dt = (float)std::min(0.1, std::max(0.0, t - last)); if (dt < 0.004f) return; last = t;
#ifdef FAKE3
        static double ft = 0; float s[4801]; int n = (int)(dt * 48000); double T = 60 / 124.0; for (int i = 0; i < n; i++) { ft += 1 / 48000.0; double p = fmod(ft, T), h = fmod(ft + T / 2, T); s[i] = (float)(0.6 * sin(6.283 * (50 * p + 9 * (1 - exp(-p * 30)))) * exp(-p * 11) + (rand() / (double)RAND_MAX - 0.5) * exp(-h * 40) * 0.4 + 0.1 * sin(6.283 * 330 * ft) + 0.07 * sin(6.283 * 880 * ft)); } beat.feed(s, n, 1); beat.frame(dt); return;
#endif
        if (t > look) {                                        // follow the default device; the meter costs nothing and says when music starts
            look = t + (on ? 2.0 : 0.4); if (!en) CoCreateInstance(__uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL, __uuidof(IMMDeviceEnumerator), (void**)en.GetAddressOf());
            ComPtr<IMMDevice> d; if (en && SUCCEEDED(en->GetDefaultAudioEndpoint(eRender, eMultimedia, &d))) { wstring n = idOf(d.Get()); if (n != id) { closeStream(); meter.Reset(); dev = d; id = n; dev->Activate(IID_PeakMeter, CLSCTX_ALL, nullptr, (void**)meter.GetAddressOf()); } } else if (dev) close();
            float pk = 0; if (meter) meter->GetPeakValue(&pk); if (pk > 0.0005f) heard = t;
            if (dev && !on && pk > 0.0005f) openStream(); else if (on && t - heard > 12) closeStream();      // 12 s of silence: let go of the audio device
        }
        if (on) {
            UINT32 n = 0; HRESULT hr;
            while (SUCCEEDED(hr = cap->GetNextPacketSize(&n)) && n) {
                BYTE* p = nullptr; DWORD fl = 0; if (FAILED(hr = cap->GetBuffer(&p, &n, &fl, nullptr, nullptr))) break;
                if ((fl & AUDCLNT_BUFFERFLAGS_SILENT) || !p) { buf.assign((size_t)n * ch, 0.f); beat.feed(buf.data(), n, ch); }
                else if (isFloat) beat.feed((const float*)p, n, ch);
                else { buf.resize((size_t)n * ch); for (size_t i = 0; i < buf.size(); i++) buf[i] = ((const short*)p)[i] / 32768.f; beat.feed(buf.data(), n, ch); }
                cap->ReleaseBuffer(n);
            }
            if (FAILED(hr)) close();                           // unplugged or switched: pick the new device up on the next look
        }
        beat.frame(dt);
    }
};
