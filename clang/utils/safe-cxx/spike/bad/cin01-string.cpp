// std::cin use that touches its shared settings.
#include <iostream>
#include <string>

int main() {
  std::string s;
  std::cin >> s; // resets the shared width
}
