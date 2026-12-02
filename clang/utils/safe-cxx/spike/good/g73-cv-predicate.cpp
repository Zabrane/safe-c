#include <mutex>
#include <memory>
#include <thread>
#include <condition_variable>
class M {
  std::mutex mu_;
  std::condition_variable_any cv_;
  bool ready_ = false;
public:
  void wait() { std::unique_lock l(mu_); cv_.wait(l, [this] { return ready_; }); }
  void set() { std::scoped_lock l(mu_); ready_ = true; cv_.notify_all(); }
};
int main() {
  auto p = std::make_shared<M>();
  std::jthread t([p] { p->wait(); });
  p->set();
}
