#include <any>
#include <functional>
#include <string>
#include <string_view>
#include <thread>
int main() { std::function<int()> f = [] { return 1; }; std::jthread t([g = std::move(f)] { g(); }); return 0; }
