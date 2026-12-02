#include <string>
#include <string_view>
#include <vector>
struct [[gsl::Pointer]] Sink {
  std::string &out;
  Sink(std::string &o) : out(o) {}
  void put(char c) const { out.push_back(c); }
};
char f() {
  std::string s = "ab";
  std::string_view v = s;
  Sink k(s);
  k.put('x');
  return v[0];
}
