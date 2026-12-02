#include <cassert>
#include <cstdlib>
#include <map>
#include <memory>
#include <string>
#include <vector>
void f(std::string &out, bool v) { out += v ? "true" : "false"; }
