#include "probe.h"
#include <vulkan/vulkan.h>
#include <cerrno>
#include <csignal>
#include <cstdarg>
#include <cstdio>
#include <cstring>
#include <set>
#include <vector>
#include <sys/auxv.h>
#include <sys/mman.h>
#include <sys/syscall.h>
#include <sys/utsname.h>
#include <sys/wait.h>
#include <unistd.h>

namespace {
struct Report {
    std::string body, blockers, warnings;
    void line(const char* fmt, ...) {
        char b[512]; va_list a; va_start(a, fmt); vsnprintf(b, sizeof b, fmt, a); va_end(a);
        body += b; body += '\n';
    }
    void blocker(const std::string& s) { blockers += "  ✗ " + s + "\n"; }
    void warn(const std::string& s) { warnings += "  ! " + s + "\n"; }
};

// ---- JIT: транслятору нужно создавать исполняемый код во время работы ----
#if defined(__aarch64__)
const uint32_t kRet42[] = {0x52800540, 0xD65F03C0};                 // mov w0,#42; ret
#elif defined(__x86_64__)
const uint8_t kRet42[] = {0xB8, 42, 0, 0, 0, 0xC3};
#endif
using Fn = int (*)();
int callCode(void* p) { __builtin___clear_cache((char*)p, (char*)p + sizeof kRet42); return ((Fn)p)(); }

bool jitProtect(size_t page) {
    void* p = mmap(nullptr, page, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (p == MAP_FAILED) return false;
    memcpy(p, kRet42, sizeof kRet42);
    bool good = mprotect(p, page, PROT_READ | PROT_EXEC) == 0 && callCode(p) == 42;
    munmap(p, page); return good;
}
bool jitRwx(size_t page) {
    void* p = mmap(nullptr, page, PROT_READ | PROT_WRITE | PROT_EXEC, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
    if (p == MAP_FAILED) return false;
    memcpy(p, kRet42, sizeof kRet42);
    bool good = callCode(p) == 42;
    munmap(p, page); return good;
}
bool jitDual(size_t page) {
    int fd = (int)syscall(SYS_memfd_create, "jit", 1u);
    if (fd < 0) return false;
    bool good = false;
    if (ftruncate(fd, (off_t)page) == 0) {
        void* w = mmap(nullptr, page, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
        void* x = mmap(nullptr, page, PROT_READ | PROT_EXEC, MAP_SHARED, fd, 0);
        if (w != MAP_FAILED && x != MAP_FAILED) { memcpy(w, kRet42, sizeof kRet42); good = callCode(x) == 42; }
        if (w != MAP_FAILED) munmap(w, page);
        if (x != MAP_FAILED) munmap(x, page);
    }
    close(fd); return good;
}

// ---- Адресное пространство ----
int addressBits(size_t page) {   // старший бит адреса, по которому ядро соглашается выделить память
    for (int bit = 47; bit >= 36; bit--) {
        void* want = (void*)((1ull << bit) - (64ull << 20));
        void* p = mmap(want, page, PROT_NONE, MAP_PRIVATE | MAP_ANONYMOUS | MAP_NORESERVE, -1, 0);
        if (p != MAP_FAILED) munmap(p, page);
        if (p == want) return bit;
    }
    return 0;
}

// ---- Системные вызовы: фильтр seccomp убивает процесс, поэтому пробуем в дочернем ----
const char* trySyscall(long nr, long a, long b, long c, long d) {
    int pipefd[2];
    if (pipe(pipefd)) return "?";
    pid_t pid = fork();
    if (pid == 0) {
        for (int s : {SIGSYS, SIGSEGV, SIGABRT}) signal(s, SIG_DFL);
        sigset_t none; sigemptyset(&none); sigprocmask(SIG_SETMASK, &none, nullptr);
        int e = syscall(nr, a, b, c, d) < 0 ? errno : 0;
        ssize_t ignored = write(pipefd[1], &e, sizeof e); (void)ignored;
        _exit(0);
    }
    close(pipefd[1]);
    int err = -1; bool got = pid > 0 && read(pipefd[0], &err, sizeof err) == (ssize_t)sizeof err;
    close(pipefd[0]);
    if (pid > 0) waitpid(pid, nullptr, 0);
    if (pid < 0) return "?";
    if (!got) return "ЗАПРЕЩЁН";
    return err == ENOSYS ? "нет в ядре" : "есть";
}

void probeCpu(Report& r) {
    size_t page = (size_t)sysconf(_SC_PAGESIZE);
    utsname u{}; uname(&u);
    r.line("[Процессор и ядро]");
    r.line("ядро: %s %s", u.sysname, u.release);
    r.line("архитектура: %s, потоков: %ld", u.machine, sysconf(_SC_NPROCESSORS_CONF));
    r.line("страница памяти: %zu байт", page);
    if (page != 4096) r.warn("страницы по 16 КБ: модули CS2 выровнены по 4 КБ, загрузчику нужна эмуляция страниц");
    double ram = (double)sysconf(_SC_PHYS_PAGES) * page / (1 << 30);
    r.line("ОЗУ, доступное системе: %.1f ГБ", ram);
    if (ram < 7) r.warn("мало оперативной памяти: разумный минимум для CS2 - 8 ГБ");
    int bits = addressBits(page);
    r.line("адресное пространство: до бита %d", bits);
    if (bits < 47) r.warn("адресное пространство меньше 47 бит: x86-64 программы ждут 47, загрузчику нужен учёт этого");
#if defined(__aarch64__)
    unsigned long h = getauxval(AT_HWCAP), h2 = getauxval(AT_HWCAP2);
    struct { const char* n; bool on; const char* why; } f[] = {
        {"LSE (atomics)", (h >> 8 & 1) != 0, "быстрые атомарные операции"},
        {"LRCPC", (h >> 15 & 1) != 0, "дешёвая эмуляция порядка памяти x86"},
        {"LRCPC2", (h >> 26 & 1) != 0, "то же, со смещениями"},
        {"LSE2 (uscat)", (h >> 25 & 1) != 0, "невыровненные атомарные операции"},
        {"FlagM", (h >> 27 & 1) != 0, "флаги x86"}, {"FlagM2", (h2 >> 7 & 1) != 0, "флаги x86"},
        {"AFP", (h2 >> 20 & 1) != 0, "точная скалярная математика SSE"},
        {"SVE", (h >> 22 & 1) != 0, "векторные команды"}, {"AES", (h >> 3 & 1) != 0, ""}, {"CRC32", (h >> 7 & 1) != 0, ""}};
    for (auto& x : f) r.line("  %s %s%s%s", x.on ? "+" : "-", x.n, *x.why ? " - " : "", x.why);
    if (!f[0].on) r.blocker("процессор без LSE (старше ARMv8.1): трансляция будет непрактично медленной");
    else if (!f[1].on) r.warn("нет LRCPC: эмуляция порядка памяти x86 обойдётся дороже");
#endif
    r.line("\n[Исполняемая память (JIT)]");
    bool a = jitProtect(page), b = jitRwx(page), c = jitDual(page);
    r.line("запись, затем исполнение: %s", a ? "да" : "НЕТ");
    r.line("RWX: %s", b ? "да" : "нет");
    r.line("двойное отображение memfd: %s", c ? "да" : "нет");
    if (!a && !b && !c) r.blocker("система запрещает создавать исполняемый код - транслятор работать не сможет");

    r.line("\n[Системные вызовы Linux]");
    struct { const char* n; long nr, a, b, c, d; } s[] = {
        {"memfd_create", SYS_memfd_create, (long)"t", 0, 0, 0}, {"futex", SYS_futex, 0, 1, 0, 0},
        {"futex_waitv", 449, 0, 0, 0, 0}, {"rseq", 334, 0, 0, 0, 0}, {"set_robust_list", SYS_set_robust_list, 0, 0, 0, 0},
        {"clone3", 435, 0, 0, 0, 0}, {"epoll_create1", SYS_epoll_create1, 0, 0, 0, 0}, {"eventfd2", SYS_eventfd2, 0, 0, 0, 0},
        {"inotify_init1", SYS_inotify_init1, 0, 0, 0, 0}, {"membarrier", SYS_membarrier, 0, 0, 0, 0},
        {"statx", SYS_statx, -1, 0, 0, 0}, {"sched_setaffinity", SYS_sched_setaffinity, 0, 0, 0, 0},
        {"io_uring_setup", 425, 0, 0, 0, 0}, {"shmget", SYS_shmget, 0, 0, 0, 0}};
#if defined(__aarch64__)
    s[3].nr = 293;
#endif
    for (auto& x : s) r.line("  %-18s %s", x.n, trySyscall(x.nr, x.a, x.b, x.c, x.d));
}

void probeVulkan(Report& r) {
    r.line("\n[Vulkan]");
    VkApplicationInfo app{VK_STRUCTURE_TYPE_APPLICATION_INFO}; app.apiVersion = VK_API_VERSION_1_1;
    VkInstanceCreateInfo ici{VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO}; ici.pApplicationInfo = &app;
    VkInstance inst;
    if (vkCreateInstance(&ici, nullptr, &inst) != VK_SUCCESS) { r.line("не запускается"); r.blocker("нет рабочего Vulkan 1.1"); return; }
    uint32_t n = 0; vkEnumeratePhysicalDevices(inst, &n, nullptr);
    std::vector<VkPhysicalDevice> pds(n); vkEnumeratePhysicalDevices(inst, &n, pds.data());
    VkPhysicalDevice pd = n ? pds[0] : VK_NULL_HANDLE;
    VkPhysicalDeviceProperties p{};
    if (pd) vkGetPhysicalDeviceProperties(pd, &p);
    if (!pd || p.apiVersion < VK_API_VERSION_1_1) { r.line("нет GPU с Vulkan 1.1"); r.blocker("нет GPU с Vulkan 1.1"); vkDestroyInstance(inst, nullptr); return; }

    uint32_t en = 0; vkEnumerateDeviceExtensionProperties(pd, nullptr, &en, nullptr);
    std::vector<VkExtensionProperties> ev(en); vkEnumerateDeviceExtensionProperties(pd, nullptr, &en, ev.data());
    std::set<std::string> ext; for (auto& e : ev) ext.insert(e.extensionName);
    const bool v12 = p.apiVersion >= VK_API_VERSION_1_2, v13 = p.apiVersion >= VK_API_VERSION_1_3;

    VkPhysicalDeviceSubgroupProperties sg{VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_SUBGROUP_PROPERTIES};
    VkPhysicalDeviceProperties2 p2{VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_PROPERTIES_2}; p2.pNext = &sg;
    vkGetPhysicalDeviceProperties2(pd, &p2);
    const bool di = v12 || ext.count("VK_EXT_descriptor_indexing");
    VkPhysicalDeviceDescriptorIndexingFeatures dif{VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_DESCRIPTOR_INDEXING_FEATURES};
    VkPhysicalDeviceFeatures2 f2{VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_FEATURES_2}; if (di) f2.pNext = &dif;
    vkGetPhysicalDeviceFeatures2(pd, &f2);

    r.line("GPU: %s", p.deviceName);
    r.line("Vulkan %u.%u.%u, драйвер 0x%x, расширений: %u", VK_API_VERSION_MAJOR(p.apiVersion), VK_API_VERSION_MINOR(p.apiVersion), VK_API_VERSION_PATCH(p.apiVersion), p.driverVersion, en);

    r.line("\n[Чего требует рендер CS2]");
    bool diOk = di && dif.runtimeDescriptorArray && dif.descriptorBindingPartiallyBound && dif.shaderSampledImageArrayNonUniformIndexing;
    r.line("descriptor indexing: %s", diOk ? "да" : di ? "частично" : "НЕТ");
    if (!di) r.blocker("нет descriptor indexing (обязательно по настройкам CS2)");
    else if (!diOk) r.warn("descriptor indexing поддержан не полностью");
    struct { VkSubgroupFeatureFlagBits b; const char* n; } so[] = {{VK_SUBGROUP_FEATURE_VOTE_BIT, "vote"}, {VK_SUBGROUP_FEATURE_ARITHMETIC_BIT, "arithmetic"},
        {VK_SUBGROUP_FEATURE_BALLOT_BIT, "ballot"}, {VK_SUBGROUP_FEATURE_SHUFFLE_BIT, "shuffle"}, {VK_SUBGROUP_FEATURE_QUAD_BIT, "quad"}};
    std::string have, miss;
    for (auto& x : so) ((sg.supportedOperations & x.b) ? have : miss) += std::string(" ") + x.n;
    bool fs = sg.supportedStages & VK_SHADER_STAGE_FRAGMENT_BIT, cs = sg.supportedStages & VK_SHADER_STAGE_COMPUTE_BIT;
    r.line("subgroup: размер %u, есть:%s%s%s; compute %s, fragment %s", sg.subgroupSize, have.c_str(), miss.empty() ? "" : "; нет:", miss.c_str(), cs ? "да" : "НЕТ", fs ? "да" : "НЕТ");
    if (have.empty() || !cs) r.blocker("нет subgroup-операций (обязательно по настройкам CS2)");
    else if (!miss.empty() || !fs) r.warn("subgroup-операции поддержаны не полностью: хватит ли их, покажет только запуск");
    r.line("текстуры BC1-BC7: %s", f2.features.textureCompressionBC ? "да" : "НЕТ");
    if (!f2.features.textureCompressionBC) r.warn("GPU не читает текстуры BC (формат ПК-игр): понадобится распаковка на лету, расход памяти и FPS");
    r.line("geometryShader %s, multiDrawIndirect %s, fillModeNonSolid %s, shaderClipDistance %s, shaderInt64 %s",
           f2.features.geometryShader ? "+" : "-", f2.features.multiDrawIndirect ? "+" : "-", f2.features.fillModeNonSolid ? "+" : "-",
           f2.features.shaderClipDistance ? "+" : "-", f2.features.shaderInt64 ? "+" : "-");

    r.line("\n[Расширения, которые знает рендер CS2]");
    struct { const char* n; int core; const char* note; } want[] = {   // core: версия 1.x, где расширение вошло в ядро
        {"VK_KHR_swapchain", 0, "обязательно"}, {"VK_KHR_dynamic_rendering", 3, ""}, {"VK_KHR_synchronization2", 3, ""},
        {"VK_KHR_buffer_device_address", 2, ""}, {"VK_KHR_create_renderpass2", 2, ""}, {"VK_KHR_depth_stencil_resolve", 2, ""},
        {"VK_KHR_separate_depth_stencil_layouts", 2, ""}, {"VK_KHR_shader_float16_int8", 2, ""}, {"VK_EXT_extended_dynamic_state", 3, ""},
        {"VK_EXT_extended_dynamic_state2", 3, ""}, {"VK_EXT_subgroup_size_control", 3, ""}, {"VK_EXT_pipeline_creation_cache_control", 3, ""},
        {"VK_EXT_graphics_pipeline_library", 0, "без него рывки при компиляции шейдеров"}, {"VK_KHR_pipeline_library", 0, ""},
        {"VK_KHR_push_descriptor", 4, ""}, {"VK_EXT_robustness2", 0, ""}, {"VK_EXT_extended_dynamic_state3", 0, ""}, {"VK_EXT_memory_budget", 0, ""},
        {"VK_EXT_mutable_descriptor_type", 0, ""}, {"VK_KHR_swapchain_mutable_format", 0, ""}, {"VK_EXT_conditional_rendering", 0, ""},
        {"VK_KHR_present_id", 0, ""}, {"VK_KHR_present_wait", 0, ""}};
    int minor = (int)VK_API_VERSION_MINOR(p.apiVersion);
    for (auto& w : want) {
        bool e = ext.count(w.n), core = w.core && minor >= w.core;
        r.line("  %s %s%s%s%s", e || core ? "+" : "-", w.n + 3, core && !e ? " (в ядре)" : "", *w.note ? " - " : "", w.note);
    }
    if (!ext.count("VK_EXT_graphics_pipeline_library")) r.warn("нет graphics_pipeline_library: рывки при первой компиляции шейдеров");
    if (!v13) r.warn("Vulkan ниже 1.3: часть возможностей рендера CS2 будет отключена или потребует обхода");
    VkPhysicalDeviceMemoryProperties mp; vkGetPhysicalDeviceMemoryProperties(pd, &mp);
    for (uint32_t i = 0; i < mp.memoryHeapCount; i++) r.line("куча памяти %u: %.1f ГБ", i, (double)mp.memoryHeaps[i].size / (1 << 30));
    vkDestroyInstance(inst, nullptr);
}
}

std::string runCompatibilityProbe() {
    Report r;
    probeCpu(r); probeVulkan(r);
    std::string verdict = "[ИТОГ: пригодность телефона для запуска CS2]\n";
    verdict += r.blockers.empty() ? "Непреодолимых препятствий на этом уровне проверки не найдено.\n" : "Найдены препятствия:\n" + r.blockers;
    if (!r.warnings.empty()) verdict += "Осложнения:\n" + r.warnings;
    verdict += "Это проверка железа и системы, а не обещание, что игра запустится.\n\n";
    return verdict + r.body;
}
