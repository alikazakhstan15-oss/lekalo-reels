#pragma once
// Пишет сигнал, адрес и стек вызовов в файл; прочитаем его при следующем запуске.
void installCrashHandler(const char* path);
