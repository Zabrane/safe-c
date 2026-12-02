#include <string>
#include <string_view>
#include <vector>
int main() {
  std::vector<std::string> v{std::string(100, 'a')};
  std::string_view sv(v[0]);
  std::string_view w = sv.substr(0);
  v.clear();
  return w[50];
}
