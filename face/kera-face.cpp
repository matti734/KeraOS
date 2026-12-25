// SPDX-License-Identifier: GPL-3.0-only
// kera-face: face unlock with an infrared camera. Started by kera-auth only; pictures never leave its memory.
//   kera-face camera                  {"camera": "/dev/video2", "name": "..."}, exit code 3 without an infrared camera
//   kera-face enroll                  one line of JSON per step, then {"faces": [[128 numbers], ...]}
//   kera-face verify < faces.json     exit code 0: it's you, 1: someone else, 2: nobody there, 3: no camera
//   kera-face compare a.pgm b.pgm...  distance of every picture to the first (for tests; grants nothing)
#include <cmath>
#include <cstdio>
#include <cstring>
#include <dirent.h>
#include <dlib/dnn.h>
#include <dlib/image_processing.h>
#include <dlib/image_processing/frontal_face_detector.h>
#include <fcntl.h>
#include <fstream>
#include <iostream>
#include <linux/usb/video.h>
#include <linux/uvcvideo.h>
#include <linux/videodev2.h>
#include <map>
#include <poll.h>
#include <sstream>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>
using namespace dlib;
using Gray = array2d<unsigned char>;
using Face = matrix<float, 0, 1>;
#ifndef MODELS
#define MODELS "/usr/share/keraos/face/"
#endif
static constexpr double SAME = 0.40; // dlib calls 0.6 the same person; sign-in is stricter

// The network that turns a face into 128 numbers (dlib_face_recognition_resnet_model_v1, CC0)
template <template <int, template <typename> class, int, typename> class block, int N, template <typename> class BN, typename SUBNET> using residual = add_prev1<block<N, BN, 1, tag1<SUBNET>>>;
template <template <int, template <typename> class, int, typename> class block, int N, template <typename> class BN, typename SUBNET> using residual_down = add_prev2<avg_pool<2, 2, 2, 2, skip1<tag2<block<N, BN, 2, tag1<SUBNET>>>>>>;
template <int N, template <typename> class BN, int stride, typename SUBNET> using block = BN<con<N, 3, 3, 1, 1, relu<BN<con<N, 3, 3, stride, stride, SUBNET>>>>>;
template <int N, typename SUBNET> using ares = relu<residual<block, N, affine, SUBNET>>;
template <int N, typename SUBNET> using ares_down = relu<residual_down<block, N, affine, SUBNET>>;
template <typename S> using a0 = ares_down<256, S>;
template <typename S> using a1 = ares<256, ares<256, ares_down<256, S>>>;
template <typename S> using a2 = ares<128, ares<128, ares_down<128, S>>>;
template <typename S> using a3 = ares<64, ares<64, ares<64, ares_down<64, S>>>>;
template <typename S> using a4 = ares<32, ares<32, ares<32, S>>>;
using Net = loss_metric<fc_no_bias<128, avg_pool_everything<a0<a1<a2<a3<a4<max_pool<3, 3, 2, 2, relu<affine<con<32, 7, 7, 2, 2, input_rgb_image_sized<150>>>>>>>>>>>>>;

struct Engine {
    frontal_face_detector find = get_frontal_face_detector(); shape_predictor marks; Net net;
    Engine() { deserialize(MODELS "shape_predictor_5_face_landmarks.dat") >> marks; deserialize(MODELS "dlib_face_recognition_resnet_model_v1.dat") >> net; }
    // the biggest face in the picture, and how it is turned: < 0 left, > 0 right
    bool face(Gray &g, rectangle &r, full_object_detection &s, double &turn)
    {
        // spread the grey levels: infrared pictures are often dark
        unsigned long h[256] = {}, n = 0; for (long y = 0; y < g.nr(); ++y) for (long x = 0; x < g.nc(); ++x) ++h[g[y][x]], ++n;
        unsigned long c = 0; int lo = 0, hi = 255; while (lo < 255 && (c += h[lo]) < n / 100) ++lo; c = 0; while (hi > 0 && (c += h[hi]) < n / 200) --hi;
        if (hi - lo < 24) return false;
        Gray e(g.nr(), g.nc()); for (long y = 0; y < g.nr(); ++y) for (long x = 0; x < g.nc(); ++x) e[y][x] = std::clamp((g[y][x] - lo) * 255 / (hi - lo), 0, 255);
        const auto f = find(e, 0.1); if (f.empty()) return false;
        r = *std::max_element(f.begin(), f.end(), [](auto &a, auto &b) { return a.area() < b.area(); }); g.swap(e);
        s = marks(g, r); // corners of both eyes, and the nose
        const double l = (s.part(2).x() + s.part(3).x()) / 2.0, q = (s.part(0).x() + s.part(1).x()) / 2.0, w = std::abs(q - l); turn = w > 1 ? (s.part(4).x() - (l + q) / 2) / w : 0;
        return true;
    }
    Face numbers(const Gray &g, const full_object_detection &s)
    {
        matrix<rgb_pixel> chip; array2d<rgb_pixel> c(g.nr(), g.nc()); for (long y = 0; y < g.nr(); ++y) for (long x = 0; x < g.nc(); ++x) c[y][x] = rgb_pixel(g[y][x], g[y][x], g[y][x]);
        extract_image_chip(c, get_face_chip_details(s, 150, 0.25), chip); return net(chip);
    }
};

struct Camera {
    int fd = -1; std::string path, name; v4l2_pix_format pix{}; struct Buf { void *p; size_t n; }; std::vector<Buf> bufs;
    ~Camera() { if (fd >= 0) { int t = V4L2_BUF_TYPE_VIDEO_CAPTURE; ioctl(fd, VIDIOC_STREAMOFF, &t); for (auto &b : bufs) munmap(b.p, b.n); close(fd); } }
    static bool grey(__u32 f) { return f == V4L2_PIX_FMT_GREY || f == V4L2_PIX_FMT_Y10 || f == V4L2_PIX_FMT_Y12 || f == V4L2_PIX_FMT_Y16; }
    static std::string text(const std::string &f) { std::ifstream i(f); std::string s; std::getline(i, s); return s; }
    // An infrared camera only offers grey pictures, or says what it is.
    bool open()
    {
        std::vector<std::string> v; if (DIR *d = opendir("/dev")) { while (auto *e = readdir(d)) if (!strncmp(e->d_name, "video", 5)) v.push_back(e->d_name); closedir(d); } std::sort(v.begin(), v.end());
        for (const auto &n : v) {
            const int f = ::open(("/dev/" + n).c_str(), O_RDWR | O_NONBLOCK | O_CLOEXEC); if (f < 0) continue;
            v4l2_capability c{}; bool ok = ioctl(f, VIDIOC_QUERYCAP, &c) == 0 && (c.device_caps & V4L2_CAP_VIDEO_CAPTURE) && (c.device_caps & V4L2_CAP_STREAMING); __u32 want = 0; bool all = true, yuyv = false;
            for (__u32 i = 0; ok; ++i) { v4l2_fmtdesc d{}; d.index = i; d.type = V4L2_BUF_TYPE_VIDEO_CAPTURE; if (ioctl(f, VIDIOC_ENUM_FMT, &d)) break; if (grey(d.pixelformat)) { if (!want) want = d.pixelformat; } else { all = false; if (d.pixelformat == V4L2_PIX_FMT_YUYV) yuyv = true; } }
            const std::string s = "/sys/class/video4linux/" + n + "/", label = text(s + "device/interface") + " " + text(s + "name"); std::string up = " " + label + " "; for (char &ch : up) ch = isalnum(ch) ? toupper(ch) : ' ';
            const bool says = up.find(" IR ") != std::string::npos || up.find("INFRARED") != std::string::npos; if (says && !want && yuyv) want = V4L2_PIX_FMT_YUYV;
            if (ok && want && (all || says)) { fd = f; path = "/dev/" + n; name = text(s + "name"); pix.pixelformat = want; return true; }
            close(f);
        }
        return false;
    }
    // Windows Hello cameras light the face only when asked: Microsoft's standard control 6 with "light every other frame".
    void light()
    {
        static const unsigned char guid[16] = {0xDC, 0x95, 0x3F, 0x0F, 0x32, 0x26, 0x4E, 0x4C, 0x92, 0xC9, 0xA0, 0x47, 0x82, 0xF4, 0x3B, 0xC8};
        const std::string s = "/sys/class/video4linux/" + path.substr(5) + "/device/"; const int iface = strtol(text(s + "bInterfaceNumber").c_str(), nullptr, 16);
        std::ifstream i(s + "../descriptors", std::ios::binary); std::string d((std::istreambuf_iterator<char>(i)), {});
        for (size_t p = 0; p + 2 < d.size() && d[p]; p += (unsigned char)d[p]) {
            if ((unsigned char)d[p] < 24 || (unsigned char)d[p + 1] != 0x24 || d[p + 2] != 6 || p + 20 > d.size() || memcmp(&d[p + 4], guid, 16)) continue;
            unsigned char len[2] = {}, buf[64] = {}; uvc_xu_control_query q{}; q.unit = d[p + 3]; q.selector = 6; q.query = UVC_GET_LEN; q.size = 2; q.data = len; if (ioctl(fd, UVCIOC_CTRL_QUERY, &q)) continue;
            const int n = len[0] | len[1] << 8; if (n < 3 || n > 64) continue; q.size = n; q.data = buf; q.query = UVC_GET_CUR; if (ioctl(fd, UVCIOC_CTRL_QUERY, &q)) continue;
            if (!buf[0]) { buf[0] = 1; buf[1] = iface; } buf[2] = 2; q.query = UVC_SET_CUR; ioctl(fd, UVCIOC_CTRL_QUERY, &q); return;
        }
    }
    bool start()
    {
        v4l2_format f{}; f.type = V4L2_BUF_TYPE_VIDEO_CAPTURE; if (ioctl(fd, VIDIOC_G_FMT, &f)) return false; const __u32 want = pix.pixelformat; f.fmt.pix.pixelformat = want; f.fmt.pix.width = 640; f.fmt.pix.height = 360;
        if (ioctl(fd, VIDIOC_S_FMT, &f) || f.fmt.pix.pixelformat != want) return false; pix = f.fmt.pix;
        v4l2_requestbuffers r{}; r.count = 4; r.type = f.type; r.memory = V4L2_MEMORY_MMAP; if (ioctl(fd, VIDIOC_REQBUFS, &r)) return false;
        for (__u32 i = 0; i < r.count; ++i) { v4l2_buffer b{}; b.type = f.type; b.memory = r.memory; b.index = i; if (ioctl(fd, VIDIOC_QUERYBUF, &b)) return false; void *p = mmap(nullptr, b.length, PROT_READ | PROT_WRITE, MAP_SHARED, fd, b.m.offset); if (p == MAP_FAILED) return false; bufs.push_back({p, b.length}); if (ioctl(fd, VIDIOC_QBUF, &b)) return false; }
        light(); int t = f.type; if (ioctl(fd, VIDIOC_STREAMON, &t)) return false; light(); return true;
    }
    bool frame(Gray &g)
    {
        pollfd p{fd, POLLIN, 0}; if (poll(&p, 1, 1500) <= 0) return false; v4l2_buffer b{}; b.type = V4L2_BUF_TYPE_VIDEO_CAPTURE; b.memory = V4L2_MEMORY_MMAP; if (ioctl(fd, VIDIOC_DQBUF, &b)) return false;
        const int W = pix.width, H = pix.height, st = pix.bytesperline ? pix.bytesperline : pix.pixelformat == V4L2_PIX_FMT_GREY ? W : W * 2; const auto *q = static_cast<unsigned char *>(bufs[b.index].p); const size_t have = std::min<size_t>(b.bytesused, bufs[b.index].n);
        const int sh = pix.pixelformat == V4L2_PIX_FMT_Y10 ? 2 : pix.pixelformat == V4L2_PIX_FMT_Y12 ? 4 : 8, px = pix.pixelformat == V4L2_PIX_FMT_GREY ? 1 : 2; g.set_size(H, W);
        for (int y = 0; y < H; ++y) { if (size_t(y) * st + W * px > have) { for (int x = 0; x < W; ++x) g[y][x] = 0; continue; } const auto *l = q + size_t(y) * st; for (int x = 0; x < W; ++x) g[y][x] = px == 1 ? l[x] : pix.pixelformat == V4L2_PIX_FMT_YUYV ? l[2 * x] : std::min(255, (l[2 * x] | l[2 * x + 1] << 8) >> sh); }
        ioctl(fd, VIDIOC_QBUF, &b); return true;
    }
    // The camera's light flashes with every other picture: keep the brighter of two.
    bool lit(Gray &g) { Gray a, b; if (!frame(a) || !frame(b)) return false; auto s = [](const Gray &i) { unsigned long v = 0; for (long y = 0; y < i.nr(); y += 4) for (long x = 0; x < i.nc(); x += 4) v += i[y][x]; return v; }; g.swap(s(a) > s(b) ? a : b); return true; }
};
static bool pgm(Gray &g, const char *f) { std::ifstream i(f, std::ios::binary); std::string k; int w, h, m; if (!(i >> k >> w >> h >> m) || k != "P5" || w < 1 || h < 1 || w > 8000 || h > 8000) return false; i.get(); g.set_size(h, w); for (int y = 0; y < h; ++y) i.read(reinterpret_cast<char *>(&g[y][0]), w); return bool(i); }
static void say(const char *s, int n = -1) { if (n < 0) printf("{\"state\": \"%s\"}\n", s); else printf("{\"state\": \"%s\", \"done\": %d}\n", s, n); fflush(stdout); }
static bool stopped() { pollfd p{0, POLLIN, 0}; return poll(&p, 1, 0) > 0 && (p.revents & POLLHUP); } // kera-auth went away or cancelled
static double seconds() { timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }

int main(int c, char **v)
try {
    const std::string m = c > 1 ? v[1] : "";
    if (m == "compare") {
        Engine e; std::vector<Face> f; for (int i = 2; i < c; ++i) { Gray g; if (!pgm(g, v[i])) return 64; rectangle r; full_object_detection s; double t; if (!e.face(g, r, s, t)) { printf("%s: no face\n", v[i]); continue; } f.push_back(e.numbers(g, s)); printf("%s: %.3f, turned %.2f\n", v[i], double(length(f[0] - f.back())), t); }
        return 0; }
    Camera cam; if (!cam.open()) return 3;
    if (m == "camera") { std::string n; for (char ch : cam.name) if (ch >= ' ' && ch != '"' && ch != '\\') n += ch; printf("{\"camera\": \"%s\", \"name\": \"%s\"}\n", cam.path.c_str(), n.c_str()); return 0; }
    if (m == "enroll") {
        if (!cam.start()) return 3; Engine e; say("look", 0); std::vector<Face> got; int side = 0; const double end = seconds() + 60;
        // straight ahead, then a little to each side, so glasses, light and angle matter less
        static const char *STEP[] = {"look", "left", "right"};
        while (seconds() < end && got.size() < 9 && !stopped()) {
            Gray g; if (!cam.lit(g)) return 3; rectangle r; full_object_detection s; double t; if (!e.face(g, r, s, t)) { say("nobody"); continue; }
            if (r.width() * 6 < (unsigned long)g.nc()) { say("closer"); continue; }
            const int k = got.size() / 3; if (k == 0 ? std::abs(t) > .16 : k == 1 ? std::abs(t) < .10 : std::abs(t) < .10 || (t < 0) == (side < 0)) { say(STEP[k]); continue; }
            if (k == 1) side = t < 0 ? -1 : 1; const Face f = e.numbers(g, s); if (!got.empty() && length(f - got[0]) > .55) { say(STEP[k]); continue; }
            got.push_back(f); say(got.size() < 9 ? STEP[got.size() / 3] : "done", got.size()); usleep(180000);
        }
        if (got.size() < 9) return 2; printf("{\"faces\": ["); for (size_t i = 0; i < got.size(); ++i) { printf("%s[", i ? ", " : ""); for (long k = 0; k < got[i].size(); ++k) printf("%s%.5f", k ? ", " : "", got[i](k)); printf("]"); } printf("]}\n"); return 0; }
    if (m == "verify") {
        std::vector<Face> known; std::string l; while (std::getline(std::cin, l) && !l.empty()) { std::istringstream is(l); Face f(128); int k = 0; for (float x; k < 128 && is >> x;) f(k++) = x; if (k == 128) known.push_back(f); }
        if (known.empty()) return 1; if (!cam.start()) return 3; Engine e; int seen = 0, hit = 0; const double end = seconds() + 6;
        while (seconds() < end && !stopped()) { // two pictures in a row have to match
            Gray g; if (!cam.lit(g)) return 3; rectangle r; full_object_detection s; double t; if (!e.face(g, r, s, t) || r.width() * 8 < (unsigned long)g.nc()) { hit = 0; continue; }
            if (!seen++) say("seen"); const Face f = e.numbers(g, s); double best = 9; for (const auto &k : known) best = std::min<double>(best, length(f - k)); hit = best < SAME ? hit + 1 : 0; if (hit == 2) return 0; if (seen >= 12) return 1;
        }
        return seen ? 1 : 2; }
    return 64;
} catch (const std::exception &e) { fprintf(stderr, "kera-face: %s\n", e.what()); return 70; }
