// A string_view of a string that is gone
// when the function returns.
#include <string>
#include <string_view>

std::string_view greeting() {
  std::string s = "hello";
  return s;
}

int main() { return greeting().size(); }
