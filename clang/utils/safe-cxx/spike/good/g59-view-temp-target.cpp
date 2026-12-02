#include <span>
#include <vector>
struct [[gsl::Pointer]] W {
  const std::vector<int> &v;
  W(const std::vector<int> &a) : v(a) {}
  std::span<const int> all() const { return v; }
};
std::span<const int> f(W w [[clang::lifetimebound]]) { return w.all(); }
int g(std::vector<int> &v) {
  std::span<const int> s = W(v).all();
  std::span<const int> t = f(W(v));
  return s.empty() || t.empty() ? 0 : s[0] + t[0];
}
