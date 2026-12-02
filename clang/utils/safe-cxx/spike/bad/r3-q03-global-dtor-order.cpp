#include <string>
struct G {
  int n = 0;
  ~G();
};
const G g;
const std::string s(100, 'x');
G::~G() { n = s[50]; }
int main() { return 0; }
