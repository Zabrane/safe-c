#include <any>
#include <functional>
#include <string>
#include <string_view>
#include <thread>
int main() { std::string s = "x"; std::function<int()> f = [&s] { return (int)s.size(); }; return f(); }
