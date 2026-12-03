#include <cstdlib>

#include "my_application.h"

int main(int argc, char** argv) {
  // llama.cpp Vulkan: inside the GTK app process, allocations from host-visible VRAM
  // (BAR/ReBAR) fail after ~2 GB on NVIDIA and abort the process. Use plain device
  // memory, and fall back to system RAM instead of aborting if VRAM runs out.
  // Set before any GPU library loads; an existing value from the user wins.
  setenv("GGML_VK_DISABLE_HOST_VISIBLE_VIDMEM", "1", 0);
  setenv("GGML_VK_ALLOW_SYSMEM_FALLBACK", "1", 0);
  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
