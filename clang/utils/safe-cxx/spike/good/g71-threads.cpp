// Threads take owned data, share const data, atomics and monitors.
#include <atomic>
#include <condition_variable>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <utility>
#include <vector>

class Counter {
public:
  void add(int n) {
    std::scoped_lock g(m_);
    total_ += n;
  }
  int total() {
    std::scoped_lock g(m_);
    return total_;
  }
  std::string name() {
    std::scoped_lock g(m_);
    return name_;
  }

private:
  std::mutex m_;
  int total_ = 0;
  std::string name_ = "c";
};

class Queue {
public:
  void push(int v) {
    std::unique_lock g(m_);
    items_.push_back(v);
    cv_.notify_one();
  }
  int pop() {
    std::unique_lock g(m_);
    while (items_.empty())
      cv_.wait(g);
    int v = items_.back();
    items_.pop_back();
    return v;
  }

private:
  std::mutex m_;
  std::condition_variable_any cv_;
  std::vector<int> items_;
};

int main() {
  auto data = std::make_shared<const std::vector<int>>(std::vector<int>{1, 2, 3});
  auto hits = std::make_shared<std::atomic<int>>(0);
  auto counter = std::make_shared<Counter>();
  auto q = std::make_shared<Queue>();
  std::vector<int> mine = {4, 5};
  {
    std::vector<std::jthread> ts;
    for (int i = 0; i < 4; ++i)
      ts.emplace_back([data, hits, counter, i] {
        for (int x : *data)
          counter->add(x + i);
        hits->fetch_add(1);
      });
    std::jthread own([v = std::move(mine), q] {
      for (int x : v)
        q->push(x);
    });
    std::jthread take([q] { q->pop(); });
  }
  return counter->total() + hits->load() > 0 ? 0 : 1;
}
