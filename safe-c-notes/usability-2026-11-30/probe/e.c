#include <stdio.h>
#include <string.h>
struct rec { char label[32]; };
void set_label(struct rec *r, int id) {
  char tmp[32];
  snprintf(tmp, sizeof tmp, "item-%d", id);
  strlcpy(r->label, tmp, sizeof r->label);
}
void set_label2(struct rec *r, int id) {
  snprintf(r->label, sizeof r->label, "item-%d", id);
}
