// std::cin use that touches its shared settings.
#include <iostream>
#include <string>

int main() {
  int x;
  std::cin >> std::hex >> x; // changes flags every thread reads
}
