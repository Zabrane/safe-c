#include <string>
#include <vector>
int main() {
  std::vector<std::string> vec{"abc"};
  const std::string &s = vec[0];
  auto f = [&] { return (int)s.size(); };
  vec.clear();
  return f();
}
