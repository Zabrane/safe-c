// A string used after it was moved away.
#include <string>
#include <utility>

void keep(std::string s);

int main() {
  std::string name = "safe c++";
  keep(std::move(name));
  return name.size() > 0;
}
