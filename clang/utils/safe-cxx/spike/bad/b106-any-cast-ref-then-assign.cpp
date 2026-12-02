#include <any>
#include <functional>
#include <string>
#include <string_view>
#include <thread>
int main() { std::any a = std::string("abc"); std::string &r = std::any_cast<std::string &>(a); a = 5; return (int)r.size(); }
