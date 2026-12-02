#include <string>
#include <string_view>
int main() {
  std::string s(100, 'a');
  std::string_view sv(s);
  const char &c = sv[3];
  s.assign(1000, 'b');
  return c;
}
