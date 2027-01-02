file(READ ${IN} words)
file(WRITE ${OUT} "#pragma once\n#include <cstdint>\ninline constexpr uint32_t ${NAME}[] = {\n${words}};\n")
