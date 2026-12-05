// std::cin use that touches its shared settings.
#include <iostream>
#include <string>

int main() {
  int x;
  std::cin >> x >> std::ws; // a manipulator at the end of a chain
}
