// Under Safe C++ the invalidation error names the borrow that dangles, says
// what the call may do, and gives the fix.
// RUN: %clang_cc1 -std=c++20 -fsyntax-only -fsafe-cxx -verify %s

namespace std {
template <class T> struct vector {
  T &operator[](unsigned long i);
  void push_back(const T &x);
};
} // namespace std

int f() {
  std::vector<int> v;
  int &r = v[0]; // expected-error {{'r' points into local variable 'v', which a later call may move or free before 'r' is used}} \
                 // expected-note {{keep an index instead of a reference, iterator or view, or take it again after the call}}
  v.push_back(2); // expected-note {{this call may move or free what local variable 'v' holds}}
  return r;       // expected-note {{'r' is used here}}
}
