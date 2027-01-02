#pragma once
#include <string>
// Проверяет, есть ли на телефоне то, что нужно для запуска Linux-сборки CS2 через транслятор x86-64.
// Занимает доли секунды; файлы игры не нужны.
std::string runCompatibilityProbe();
