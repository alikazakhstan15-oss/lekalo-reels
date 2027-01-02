// hosttest <снимок.ppm>: код возврата 0, если всё прошло.
#include <cstdio>
#include <set>
#include "probe.h"
#include "renderer.h"

static int failures = 0;
#define CHECK(c) do { if (!(c)) { printf("FAIL %s:%d %s\n", __FILE__, __LINE__, #c); failures++; } else printf("ok   %s\n", #c); } while (0)

static void testGame() {
    const float dt = 1 / 60.f;
    Game g; g.setViewSize(2400, 1080);
    for (int i = 0; i < 60; i++) g.update(dt);
    CHECK(std::fabs(g.eye()[1] - 1.7f) < .05f);                                 // стоим на полу
    g.jump(); float top = 0;
    for (int i = 0; i < 90; i++) { g.update(dt); top = std::max(top, g.eye()[1]); }
    CHECK(top > 2.5f && std::fabs(g.eye()[1] - 1.7f) < .05f);                   // подпрыгнули и приземлились
    float z = g.eye()[2];
    g.touch(TouchAction::Down, 1, 300, 800); g.touch(TouchAction::Move, 1, 300, 1000);   // стик назад
    g.touch(TouchAction::Down, 2, 1800, 500);                                            // второй палец не мешает
    for (int i = 0; i < 30; i++) g.update(dt);
    CHECK(g.eye()[2] > z + 2);
    for (int i = 0; i < 600; i++) g.update(dt);
    CHECK(g.eye()[2] < 30 && g.eye()[2] > 29);                                  // упёрлись в стену
    g.touch(TouchAction::Up, 1, 300, 1000); z = g.eye()[2]; g.update(dt);
    CHECK(g.eye()[2] == z);                                                     // отпустили стик - стоим
    // Взгляд вправо на ~90°, потом вперёд: движение вдоль +X.
    g.touch(TouchAction::Move, 2, 1800 + 1080 * 1.5708f / 2.6f, 500);
    g.touch(TouchAction::Down, 3, 300, 800); g.touch(TouchAction::Move, 3, 300, 600);
    float x = g.eye()[0];
    for (int i = 0; i < 30; i++) g.update(dt);
    CHECK(g.eye()[0] > x + 2);
}

int main(int argc, char** argv) {
    testGame();
    std::string rep = runCompatibilityProbe();
    puts(rep.c_str());
    CHECK(rep.find("запись, затем исполнение: да") != std::string::npos);
    CHECK(rep.find("descriptor indexing: да") != std::string::npos);

    Game g; Renderer r;
    Renderer::Options o{VK_EXT_HEADLESS_SURFACE_EXTENSION_NAME, [](VkInstance i, VkSurfaceKHR* s) {
        VkHeadlessSurfaceCreateInfoEXT ci{VK_STRUCTURE_TYPE_HEADLESS_SURFACE_CREATE_INFO_EXT};
        auto f = (PFN_vkCreateHeadlessSurfaceEXT)vkGetInstanceProcAddr(i, "vkCreateHeadlessSurfaceEXT");
        return f ? f(i, &ci, nullptr, s) : VK_ERROR_EXTENSION_NOT_PRESENT;
    }, true, true};
    bool good = r.init(o, g);
    CHECK(good);
    if (!good) { printf("%s\n", r.error().c_str()); return 1; }
    std::vector<uint8_t> px;
    for (int i = 0; i < 90 && good; i++) {
        if (i == 30) r.setStress(1000);
        if (i == 50) r.setVsync(false);          // пересоздание цепочки кадров на ходу
        if (i == 89) r.captureNext(&px);
        g.update(1 / 60.f); good = r.frame(g, 1 / 60.f);
    }
    CHECK(good);
    auto& s = r.stats();
    printf("%s %ux%u fps=%.1f cpu=%.2fms gpu=%.2fms draws=%u\n", s.device.c_str(), s.width, s.height, s.fps, s.cpuMs, s.gpuMs, s.draws);
    CHECK(s.fps > 59 && s.fps < 61);             // время подаём искусственное: проверяется счётчик
    CHECK(s.draws == 251);
    CHECK(s.gpuMs > 0);
    CHECK(px.size() == (size_t)s.width * s.height * 4);
    std::set<uint32_t> colors;
    for (size_t i = 0; i + 4 <= px.size(); i += 4) colors.insert(px[i] << 16 | px[i + 1] << 8 | px[i + 2]);
    CHECK(colors.size() > 500);                  // картинка, а не заливка
    if (argc > 1 && !px.empty()) {
        FILE* f = fopen(argv[1], "wb"); fprintf(f, "P6 %u %u 255\n", s.width, s.height);
        for (size_t i = 0; i < px.size(); i += 4) fwrite(&px[i], 1, 3, f);
        fclose(f);
    }
    r.shutdown();
    CHECK(r.validationErrors() == 0);
    printf(failures ? "ПРОВАЛЕНО: %d\n" : "ВСЕ ПРОВЕРКИ ПРОЙДЕНЫ\n", failures);
    return failures != 0;
}
