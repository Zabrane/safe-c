#include <cstdio>
#include <iostream>
#include <sstream>
#include <string>
int main() {
  std::string s = "abc";
  std::ostringstream os;
  os.write("abc", 1000);
  return os.str().size();
}
