// A monitor method that names no field needs no lock: it only calls
// methods, which lock themselves.
#include <memory>
#include <mutex>
#include <thread>
class Counter {
public:
  void add(int n) {
    std::scoped_lock g(m_);
    total_ += n;
  }
  void addTwice(int n) {
    add(n);
    add(n);
  }
  int scale(int n) { return n * 2; }
  int total() {
    std::scoped_lock g(m_);
    return total_;
  }

private:
  std::mutex m_;
  int total_ = 0;
};
int main() {
  auto c = std::make_shared<Counter>();
  { std::jthread t([c] { c->addTwice(c->scale(1)); }); c->addTwice(1); }
  return c->total() == 6 ? 0 : 1;
}
