#include <algorithm>
#include <span>
#include <stdexcept>
#include <string>
#include <string_view>
#include <vector>
size_t f() {
  try {
    throw std::runtime_error("bad");
  } catch (const std::exception &e) {
    std::string msg = e.what();
    return msg.size();
  }
}
