#include "crash.h"
#include <csignal>
#include <cstdio>
#include <dlfcn.h>
#include <fcntl.h>
#include <unistd.h>
#include <unwind.h>

namespace {
constexpr int kSignals[] = {SIGSEGV, SIGABRT, SIGBUS, SIGFPE, SIGILL};
struct sigaction gOld[NSIG];
char gPath[512];
volatile sig_atomic_t gBusy = 0;
struct Walk { int fd, depth; };

_Unwind_Reason_Code onFrame(_Unwind_Context* c, void* arg) {
    auto* w = static_cast<Walk*>(arg);
    uintptr_t pc = _Unwind_GetIP(c);
    if (!pc || w->depth >= 48) return _URC_END_OF_STACK;
    Dl_info i{}; char b[384]; int n;
    if (dladdr((void*)pc, &i) && i.dli_fname)
        n = snprintf(b, sizeof b, "#%02d %s+0x%zx (%s)\n", w->depth, i.dli_fname, (size_t)(pc - (uintptr_t)i.dli_fbase), i.dli_sname ? i.dli_sname : "?");
    else n = snprintf(b, sizeof b, "#%02d 0x%zx\n", w->depth, (size_t)pc);
    if (n > 0) { ssize_t k = write(w->fd, b, (size_t)n < sizeof b ? (size_t)n : sizeof b - 1); (void)k; }
    w->depth++;
    return _URC_NO_REASON;
}

void onSignal(int sig, siginfo_t* si, void*) {
    if (!gBusy) {
        gBusy = 1;
        int fd = open(gPath, O_WRONLY | O_CREAT | O_TRUNC, 0600);
        if (fd >= 0) {
            char b[128]; int n = snprintf(b, sizeof b, "native crash: signal %d code %d addr %p\n", sig, si->si_code, si->si_addr);
            ssize_t k = write(fd, b, (size_t)n); (void)k;
            Walk w{fd, 0}; _Unwind_Backtrace(onFrame, &w);
            fsync(fd); close(fd);
        }
    }
    // Возвращаем прежний обработчик: команда повторится, и система сделает свой tombstone.
    sigaction(sig, &gOld[sig], nullptr);
    if (si->si_code <= 0) raise(sig);
}
}

void installCrashHandler(const char* path) {
    snprintf(gPath, sizeof gPath, "%s", path);
    struct sigaction sa{}; sa.sa_sigaction = onSignal; sa.sa_flags = SA_SIGINFO | SA_ONSTACK; sigemptyset(&sa.sa_mask);
    for (int s : kSignals) sigaction(s, &sa, &gOld[s]);
}
