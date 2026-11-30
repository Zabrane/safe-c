/* ISO 8601 dates: parse "YYYY-MM-DDTHH:MM:SSZ", validate, convert to seconds since 1970 and back. */
#include <stdint.h>
#include <stdio.h>
#include <string.h>

struct datetime { int year, month, day, hour, min, sec; };

static int leap(int y) { return (y % 4 == 0 && y % 100 != 0) || y % 400 == 0; }

static int days_in_month(int y, int m) {
  static const int days[12] = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31};
  return m == 2 && leap(y) ? 29 : days[m - 1];
}

static int parse_iso(const char *s, struct datetime *d) {
  char z = 0;
  int n = 0, year, month, day, hour, min, sec;
  if (sscanf(s, "%4d-%2d-%2dT%2d:%2d:%2d%c%n", &year, &month, &day, &hour, &min, &sec, &z, &n) != 7)
    return 0;
  if (z != 'Z' || strlen(s) != (size_t)n)
    return 0;
  d->year = year;
  d->month = month;
  d->day = day;
  d->hour = hour;
  d->min = min;
  d->sec = sec;
  if (d->year < 1970 || d->month < 1 || d->month > 12)
    return 0;
  if (d->day < 1 || d->day > days_in_month(d->year, d->month))
    return 0;
  return d->hour >= 0 && d->hour < 24 && d->min >= 0 && d->min < 60 && d->sec >= 0 && d->sec < 60;
}

static int64_t to_epoch(const struct datetime *d) {
  int64_t days = 0;
  for (int y = 1970; y < d->year; y++)
    days += leap(y) ? 366 : 365;
  for (int m = 1; m < d->month; m++)
    days += days_in_month(d->year, m);
  days += d->day - 1;
  return ((days * 24 + d->hour) * 60 + d->min) * 60 + d->sec;
}

static void from_epoch(int64_t t, struct datetime *d) {
  int64_t days = t / 86400, rem = t % 86400;
  d->hour = (int)(rem / 3600);
  d->min = (int)(rem % 3600 / 60);
  d->sec = (int)(rem % 60);
  d->year = 1970;
  while (days >= (leap(d->year) ? 366 : 365)) {
    days -= leap(d->year) ? 366 : 365;
    d->year++;
  }
  d->month = 1;
  while (days >= days_in_month(d->year, d->month)) {
    days -= days_in_month(d->year, d->month);
    d->month++;
  }
  d->day = (int)days + 1;
}

int main(void) {
  struct datetime d, e;
  char buf[32];
  if (!parse_iso("2024-02-29T23:59:58Z", &d))
    return 1;
  int64_t t = to_epoch(&d);
  from_epoch(t + 2, &e);
  snprintf(buf, sizeof buf, "%04d-%02d-%02dT%02d:%02d:%02dZ", e.year, e.month, e.day, e.hour, e.min, e.sec);
  printf("%lld %s\n", (long long)t, buf);
  if (t != 1709251198 || strcmp(buf, "2024-03-01T00:00:00Z") != 0)
    return 1;
  if (parse_iso("2023-02-29T00:00:00Z", &d) || parse_iso("2024-13-01T00:00:00Z", &d) ||
      parse_iso("2024-01-01T00:00:00", &d) || parse_iso("2024-01-01T00:00:00Zx", &d))
    return 1;
  return 0;
}
