#include <string>
#include <string_view>
int main() {
  std::string s(100, 'a');
  std::string_view sv(s);
  std::string_view w = sv.substr(0, 3);
  std::string_view x = w;
  s.assign(1000, 'b');
  return x[1];
}
