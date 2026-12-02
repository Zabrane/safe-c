#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
union U { int *p; long n; };
int f() { U u; u.n = 4; return *u.p; }
