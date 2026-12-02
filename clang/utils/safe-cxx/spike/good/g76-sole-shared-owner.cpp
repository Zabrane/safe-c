// A shared_ptr local filled by make_shared and used only through -> and *
// is the one owner of its object, so it may change it.
#include <memory>
#include <string>
#include <vector>
struct Log {
  std::vector<std::string> lines;
  void add(std::string s) { lines.push_back(std::move(s)); }
};
int main() {
  auto log = std::make_shared<Log>();
  log->add("a");
  log->lines.push_back("b");
  (*log).add("c");
  return log->lines.size() == 3 ? 0 : 1;
}
