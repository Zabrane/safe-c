#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
long f(double d) { return *reinterpret_cast<long *>(&d); }
