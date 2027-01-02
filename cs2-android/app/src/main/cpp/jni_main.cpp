#include <android/native_window_jni.h>
#include <jni.h>
#include <algorithm>
#include <atomic>
#include <chrono>
#include <cstdio>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include "crash.h"
#include "log.h"
#include "probe.h"
#include "renderer.h"
#include <vulkan/vulkan_android.h>

namespace {
Game gGame;
std::thread gThread;
std::atomic<bool> gRun{false}, gVsync{true};
std::atomic<int> gStress{0};
std::mutex gStatsMu;
FrameStats gStats;
std::string gError;

void renderLoop(ANativeWindow* win) {
    Renderer r;
    Renderer::Options o{VK_KHR_ANDROID_SURFACE_EXTENSION_NAME, [win](VkInstance i, VkSurfaceKHR* s) {
        VkAndroidSurfaceCreateInfoKHR ci{VK_STRUCTURE_TYPE_ANDROID_SURFACE_CREATE_INFO_KHR}; ci.window = win;
        auto create = (PFN_vkCreateAndroidSurfaceKHR)vkGetInstanceProcAddr(i, "vkCreateAndroidSurfaceKHR");
        return create ? create(i, &ci, nullptr, s) : VK_ERROR_EXTENSION_NOT_PRESENT;
    }};
    r.setVsync(gVsync);
    bool good = r.init(o, gGame);
    auto last = std::chrono::steady_clock::now();
    uint64_t frames = 0;
    while (good && gRun) {
        auto now = std::chrono::steady_clock::now();
        float dt = std::chrono::duration<float>(now - last).count(); last = now;
        gGame.update(dt);
        r.setVsync(gVsync); r.setStress(gStress);
        good = r.frame(gGame, dt);
        if (++frames == 60) LOGI("SMOKE_OK 60 frames on %s", r.stats().device.c_str());   // маркер для проверки в CI
        if (frames % 30 == 0) LOGI("CAM %.2f %.2f %.2f yaw %.2f", gGame.eye()[0], gGame.eye()[1], gGame.eye()[2], gGame.yaw());
        std::lock_guard<std::mutex> l(gStatsMu); gStats = r.stats();
    }
    if (!good) { std::lock_guard<std::mutex> l(gStatsMu); gError = r.error(); }
    r.shutdown();
    LOGI("RENDER_STOPPED");
    ANativeWindow_release(win);
}
void stop() { gRun = false; if (gThread.joinable()) gThread.join(); }
}

#define JNI(ret, name) extern "C" JNIEXPORT ret JNICALL Java_dev_source2lab_prototype_MainActivity_##name
JNI(void, nativeInit)(JNIEnv* e, jclass, jstring path) {
    const char* p = e->GetStringUTFChars(path, nullptr); installCrashHandler(p); e->ReleaseStringUTFChars(path, p);
}
JNI(void, nativeStart)(JNIEnv* e, jclass, jobject surface) {
    stop();
    ANativeWindow* w = ANativeWindow_fromSurface(e, surface);
    if (!w) return;
    { std::lock_guard<std::mutex> l(gStatsMu); gError.clear(); gStats = {}; }
    gRun = true; gThread = std::thread(renderLoop, w);
}
JNI(void, nativeStop)(JNIEnv*, jclass) { stop(); }
JNI(void, nativeTouch)(JNIEnv*, jclass, jint a, jint id, jfloat x, jfloat y) { gGame.touch((TouchAction)a, id, x, y); }
JNI(void, nativeViewSize)(JNIEnv*, jclass, jint w, jint h) { gGame.setViewSize((float)w, (float)h); }
JNI(void, nativeJump)(JNIEnv*, jclass) { gGame.jump(); }
JNI(void, nativeSetLoad)(JNIEnv*, jclass, jint n) { gStress = n; }
JNI(void, nativeSetVsync)(JNIEnv*, jclass, jboolean on) { gVsync = on; }
JNI(jfloatArray, nativeStats)(JNIEnv* e, jclass) {
    FrameStats s; { std::lock_guard<std::mutex> l(gStatsMu); s = gStats; }
    jfloat v[] = {s.fps, s.low1Fps, s.avgMs, s.maxMs, s.cpuMs, s.gpuMs, (float)s.width, (float)s.height, (float)s.draws, (float)s.triangles};
    jfloatArray a = e->NewFloatArray(10); if (a) e->SetFloatArrayRegion(a, 0, 10, v);
    return a;
}
// Возвращаем байты UTF-8, а не NewStringUTF: в отчёте есть символы, а имя драйвера может быть любым.
static jbyteArray bytes(JNIEnv* e, const std::string& s) {
    jbyteArray a = e->NewByteArray((jsize)s.size()); if (a) e->SetByteArrayRegion(a, 0, (jsize)s.size(), (const jbyte*)s.data());
    return a;
}
JNI(jbyteArray, nativeInfo)(JNIEnv* e, jclass, jint what) {   // 0 ошибка, 1 GPU, 2 режим вывода
    std::lock_guard<std::mutex> l(gStatsMu);
    return bytes(e, what == 0 ? gError : what == 1 ? gStats.device : gStats.presentMode);
}
JNI(jbyteArray, nativeProbe)(JNIEnv* e, jclass) {
    std::string rep = runCompatibilityProbe();
    for (size_t a = 0, b; a < rep.size(); a = b + 1) {   // logcat обрезает длинные сообщения, поэтому построчно
        b = std::min(rep.find('\n', a), rep.size());
        LOGI("PROBE %s", rep.substr(a, b - a).c_str());
    }
    return bytes(e, rep);
}
