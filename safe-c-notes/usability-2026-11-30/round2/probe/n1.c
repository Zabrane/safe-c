/* Walking to the middle of a list: 'slow' starts non-null and only moves to a next that was just tested. */
#include <stdlib.h>
struct node { int v; struct node *_Owned _Nullable next; };
static struct node *_Owned _Nullable split(struct node *head) {
  struct node *slow = head;
  const struct node *_Nullable fast = head->next;
  while (fast && fast->next) {
    fast = fast->next->next;
    if (slow->next)
      slow = slow->next;
  }
  return _Take(slow->next);
}
int main(void) {
  struct node *_Owned _Nullable a = calloc(1, sizeof *a);
  if (!a)
    return 1;
  struct node *_Owned _Nullable rest = split(a);
  free(rest);
  free(a);
  return 0;
}
