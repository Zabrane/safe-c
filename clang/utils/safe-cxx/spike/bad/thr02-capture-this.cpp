#include <atomic>
#include <condition_variable>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <utility>
#include <vector>
struct S { int x = 0; void go() { std::jthread t([this] { ++x; }); ++x; } }; int main() { S s; s.go(); }
