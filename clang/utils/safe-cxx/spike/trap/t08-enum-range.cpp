enum E { A, B };
int main() {
  volatile int x = 7;
  E e = static_cast<E>(x);
  bool b;
  volatile char c = 2;
  return e == B;
}
