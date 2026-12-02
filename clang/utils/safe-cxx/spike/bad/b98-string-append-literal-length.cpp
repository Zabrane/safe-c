#include <string>
int main() {
  std::string s;
  s.append("ab", 10);
  return (int)s.size();
}
