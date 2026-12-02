#include <vector>
#include <string>
#include <array>
#include <cstdio>
int main() { std::string s = "ab"; volatile int n = 40; std::printf("%c\n", *(s.begin() + n)); }
