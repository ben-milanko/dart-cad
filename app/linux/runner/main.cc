#include "my_application.h"

#include <stdio.h>
#include <unistd.h>

int main(int argc, char** argv) {
  g_autoptr(MyApplication) app = my_application_new();
  int status = g_application_run(G_APPLICATION(app), argc, argv);
  // Flutter's render thread can still be drawing here. Exit handlers unload
  // the graphics driver under it, which crashes now and then, so skip them.
  fflush(nullptr);
  _exit(status);
}
