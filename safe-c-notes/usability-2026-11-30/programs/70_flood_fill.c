/* Flood fill on a character grid: count the islands. */
#include <stdio.h>

#define W 8
#define H 5

static void fill(char grid[H][W], int r, int c) {
  if (r < 0 || r >= H || c < 0 || c >= W || grid[r][c] != '#')
    return;
  grid[r][c] = '.';
  fill(grid, r + 1, c);
  fill(grid, r - 1, c);
  fill(grid, r, c + 1);
  fill(grid, r, c - 1);
}

int main(void) {
  char grid[H][W] = {
    {'#', '#', '.', '.', '.', '#', '.', '.'},
    {'#', '.', '.', '#', '.', '#', '.', '#'},
    {'.', '.', '#', '#', '.', '.', '.', '#'},
    {'.', '.', '.', '.', '.', '#', '.', '.'},
    {'#', '.', '.', '#', '#', '#', '.', '.'},
  };
  int islands = 0;
  for (int r = 0; r < H; r++)
    for (int c = 0; c < W; c++)
      if (grid[r][c] == '#') {
        islands++;
        fill(grid, r, c);
      }
  printf("%d\n", islands);
  return islands == 6 ? 0 : 1;
}
