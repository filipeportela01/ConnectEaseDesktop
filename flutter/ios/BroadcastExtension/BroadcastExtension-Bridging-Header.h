// PROVA spike/ios-broadcast: funções C exportadas por src/ios_broadcast.rs (liblibrustdesk.a).
#include <stddef.h>
#include <stdint.h>

int connectease_broadcast_start(const char *app_dir, int width, int height);
void connectease_broadcast_push_frame(const uint8_t *data, size_t len, int width, int height, int stride);
int connectease_broadcast_info(char *buf, size_t cap);
