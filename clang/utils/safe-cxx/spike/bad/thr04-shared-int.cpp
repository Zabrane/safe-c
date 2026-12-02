#include <atomic>
#include <condition_variable>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <utility>
#include <vector>
int main() { auto p = std::make_shared<int>(0); std::jthread t([p] { ++*p; }); ++*p; }
