#include <picoruby-esp32.h>
#include <pretend_sdk.h>
#include <qemu_eth.h>

void app_main(void)
{
    ESP_ERROR_CHECK(qemu_eth_init());
    ESP_ERROR_CHECK(qemu_eth_start(pdMS_TO_TICKS(30000)));
    pretend_sdk_start();
    picoruby_esp32();
}
