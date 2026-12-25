// SPDX-License-Identifier: GPL-3.0-only
// Loads the height maps of the 3D wallpapers as half-float textures: height in r + g, blurred height in b, lava in a.
#pragma once
#include <QFile>
#include <QQuickImageProvider>
#include <QFloat16>
#include <QRgbaFloat>
#include <cmath>
#include <vector>
class TerrainProvider : public QQuickImageProvider {
public:
    TerrainProvider() : QQuickImageProvider(QQuickImageProvider::Image, QQmlImageProviderBase::ForceAsynchronousImageLoading) {}
    QImage requestImage(const QString &id, QSize *size, const QSize &) override
    {
        const QString dir = "/usr/share/keraos/wallpapers/scenes/", n = id == "aurora" ? "mountain" : id;
        const QImage h = QImage(dir + n + "-height.png").convertToFormat(QImage::Format_Grayscale16);
        if (h.isNull()) return {};
        const int N = h.width(), M = h.height(), R = 16;
        const QImage lava = QFile::exists(dir + n + "-lava.png") // lava on the volcano, woods on the hills
            ? QImage(dir + n + "-lava.png").convertToFormat(QImage::Format_Grayscale8) : QImage();
        std::vector<float> a(size_t(N) * M), t(a.size());
        for (int y = 0; y < M; ++y) { auto *s = reinterpret_cast<const quint16 *>(h.constScanLine(y)); for (int x = 0; x < N; ++x) a[size_t(y) * N + x] = s[x] / 65535.f * 10 - 2; }
        std::vector<float> b = a;
        for (int k = 0; k < 2; ++k) {
            for (int y = 0; y < M; ++y) { const float *s = &b[size_t(y) * N]; float *o = &t[size_t(y) * N], v = 0; for (int x = -R; x <= R; ++x) v += s[qBound(0, x, N - 1)]; for (int x = 0; x < N; ++x) { o[x] = v / (2 * R + 1); v += s[qMin(x + R + 1, N - 1)] - s[qMax(x - R, 0)]; } }
            std::vector<float> v(N, 0.f);
            for (int y = -R; y <= R; ++y) for (int x = 0; x < N; ++x) v[x] += t[size_t(qBound(0, y, M - 1)) * N + x];
            for (int y = 0; y < M; ++y) for (int x = 0; x < N; ++x) { b[size_t(y) * N + x] = v[x] / (2 * R + 1); v[x] += t[size_t(qMin(y + R + 1, M - 1)) * N + x] - t[size_t(qMax(y - R, 0)) * N + x]; }
        }
        QImage o(N, M, QImage::Format_RGBA16FPx4_Premultiplied);
        for (int y = 0; y < M; ++y) {
            auto *d = reinterpret_cast<QRgbaFloat16 *>(o.scanLine(y)); const uchar *l = lava.isNull() ? nullptr : lava.constScanLine(y);
            for (int x = 0; x < N; ++x) { const float v = a[size_t(y) * N + x], c = std::floor(v * 8) / 8; d[x].r = qfloat16(c); d[x].g = qfloat16(v - c); d[x].b = qfloat16(b[size_t(y) * N + x]); d[x].a = qfloat16(l ? l[x] / 255.f : 0.f); }
        }
        if (size) *size = o.size();
        return o;
    }
};
