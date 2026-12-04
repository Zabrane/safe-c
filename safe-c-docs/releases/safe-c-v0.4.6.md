## What changed

Your own container classes in Safe C++, two compiler crashes fixed (issues [31](https://github.com/safe-c-project/safe-c/issues/31) and [34](https://github.com/safe-c-project/safe-c/issues/34)), and a plainer message for the most common Safe C++ error.

**Safe C**
- A misused `_Take` (on an `int`, or on a field that is not `_Nullable`) inside `__unsafe` code is an error instead of a compiler crash; on a non-pointer it says `'_Take' needs a pointer, not 'int'`.
- A union holding a struct that ends in an uncounted flexible array member (such as glibc's `struct cmsghdr`) can be zero-initialized: `= {}` no longer crashes the compiler, and `= {{0}}` is no longer refused. Writing elements into such an array is still refused, and any index into it traps.

**Safe C++**
- Container classes of your own: mark the class `[[gsl::Owner(T)]]` and its storage methods `__unsafe`, and code using it gets the same checks as code using `std::vector`. Accessors with a const twin (`operator[]`, `begin`, `find`) don't end other borrows; `push_back` and the like do.
- The invalidation error says what dangles and how to fix it:
  `'r' points into 'v', which a later call may move or free before 'r' is used`, with notes at the call and at the use.
