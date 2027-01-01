/*
 * Stands in for the Muse Gadget SDK in a test. It never contacts Muse: a message to Muse is printed in the log,
 * and a test calls commands over TCP, one JSON object {"command": ..., "params": ...} in each connection.
 */
#include "pretend_sdk.h"
#include "identity.h"
#include "noise_control.h"

#include <stdlib.h>
#include <string.h>
#include <esp_log.h>
#include <freertos/FreeRTOS.h>
#include <freertos/semphr.h>
#include <freertos/task.h>
#include <lwip/sockets.h>
#include <picoruby_muse.h>

#define PORT 7000

static const char *TAG = "pretend_sdk";
static SemaphoreHandle_t answered;
static char *answer;

const char *
identity_paired_node_id(void)
{
    return "test";
}

uint32_t
noise_ctrl_session_live(void)
{
    return 1;
}

int64_t
noise_ctrl_req_open(const char *verb, const char *path, const char *const *headers, bool end_body,
                    noise_ctrl_req_cb cb, void *ctx)
{
    ESP_LOGI(TAG, "%s %s", verb, path);
    return 1;
}

bool
noise_ctrl_req_send(int64_t id, const void *data, size_t len, bool end_body, int wait_ms)
{
    ESP_LOGI(TAG, "sent %.*s", (int)len, (const char *)data);
    return true;
}

void
noise_ctrl_req_cancel(int64_t id)
{
}

void
noise_ctrl_send_command_result(uint64_t session_generation, const char *request_id, cJSON *result)
{
    answer = cJSON_PrintUnformatted(result);
    cJSON_Delete(result);
    xSemaphoreGive(answered);
}

typedef struct {
    const char *name;
    bool found;
} search_t;

static void
visit(void *context, const char *name, const char *description, cJSON *required, cJSON *optional, uint32_t timeout_ms)
{
    search_t *search = context;
    search->found |= strcmp(name, search->name) == 0;
    cJSON_Delete(required);
    cJSON_Delete(optional);
}

// Muse knows a command only when the program says that it is ready.
static bool
offered(const char *name)
{
    search_t search = { .name = name };
    return MUSE_each_command(visit, &search) && search.found;
}

static void
serve(int client)
{
    char text[512];
    int length = recv(client, text, sizeof(text) - 1, 0);
    if (length <= 0) return;
    text[length] = '\0';
    cJSON *request = cJSON_Parse(text);
    const char *command = cJSON_GetStringValue(cJSON_GetObjectItem(request, "command"));
    if (command && offered(command) && MUSE_invoke(command, cJSON_GetObjectItem(request, "params"), 1, "1")) {
        xSemaphoreTake(answered, portMAX_DELAY);
        if (answer) send(client, answer, strlen(answer), 0);
        cJSON_free(answer);
        answer = NULL;
    }
    cJSON_Delete(request);
}

static void
server(void *arg)
{
    struct sockaddr_in address = {
        .sin_family = AF_INET, .sin_port = htons(PORT), .sin_addr.s_addr = htonl(INADDR_ANY),
    };
    int listener = socket(AF_INET, SOCK_STREAM, 0);
    if (listener < 0 || bind(listener, (struct sockaddr *)&address, sizeof(address)) || listen(listener, 1)) abort();
    while (true) {
        int client = accept(listener, NULL, NULL);
        if (client < 0) continue;
        serve(client);
        close(client);
    }
}

void
pretend_sdk_start(void)
{
    answered = xSemaphoreCreateBinary();
    xTaskCreate(server, "pretend_sdk", 6144, NULL, 5, NULL);
}
