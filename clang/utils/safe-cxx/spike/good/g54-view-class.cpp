#include <string>
#include <string_view>
#include <vector>
struct [[gsl::Pointer]] Parser {
  const std::string &str;
  std::string &err;
  size_t i = 0;
  Parser(const std::string &s, std::string &e) : str(s), err(e) {}
  char next() {
    if (i >= str.size()) {
      err = "eof";
      return 0;
    }
    return str[i++];
  }
};
int f(const std::string &in) {
  std::string err;
  Parser p(in, err);
  int n = 0;
  while (p.next())
    n++;
  return n + (int)err.size();
}
