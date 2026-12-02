#include <mutex>
#include <memory>
#include <thread>
#include <vector>
#include <optional>
#include <atomic>
#include <utility>
int main() {
  auto c = std::make_shared<std::atomic<int>>(0);
  std::vector<std::jthread> v;
  for (int i = 0; i < 4; i++) v.emplace_back([c] { for (int k = 0; k < 1000; k++) c->fetch_add(1); });
  v.pop_back();
  v[0] = std::jthread([c](std::stop_token st) { return c->load(); });
  std::jthread x([c] { c->fetch_add(1); });
  std::jthread y([c] { c->fetch_add(2); });
  x.swap(y);
  std::optional<std::jthread> o(std::in_place, [c] { c->fetch_add(1); });
  o.reset();
  v.clear();
  return c->load() == -1;
}
