// A standard library spelled unlike libc++: MSVC-style parameter names
// (_First, _Last, _Dest), a ranges algorithm object of class _Sort_fn, and a
// vector iterator declared outside std, as libstdc++ declares it.
#pragma clang system_header

namespace std { template <class T> struct vector; }
namespace __gnu_cxx {
template <class P, class C> struct __normal_iterator {
  using iterator_category = int;
  int &operator*() const;
  __normal_iterator &operator++();
};
} // namespace __gnu_cxx
namespace std {
template <class T> struct vector {
  using iterator = __gnu_cxx::__normal_iterator<T *, vector>;
  iterator begin();
  iterator end();
};
template <class _InIt, class _OutIt>
_OutIt copy(_InIt _First, _InIt _Last, _OutIt _Dest);
template <class _InIt1, class _InIt2>
bool equal(_InIt1 _First1, _InIt1 _Last1, _InIt2 _First2);
namespace ranges {
struct _Advance_fn {
  template <class _It, class _Se> void operator()(_It &_Where, _Se _Bound) const;
};
inline constexpr _Advance_fn advance{};
} // namespace ranges
} // namespace std
