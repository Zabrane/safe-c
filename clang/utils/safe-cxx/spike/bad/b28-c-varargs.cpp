#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
#include <cstdarg>
int f(int n, ...) { va_list ap; va_start(ap, n); int *p = va_arg(ap, int *); va_end(ap); return *p; }
