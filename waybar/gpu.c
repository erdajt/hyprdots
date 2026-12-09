// A waybar module for an nvidia card, read through nvml inside waybar itself. nvml costs 23 MB wherever it is
// loaded, so it is loaded once, here: no process per screen, and one timer for every instance on every bar.
//
// cc -O2 -shared -fPIC -o ~/.config/waybar/gpu.so gpu.c $(pkg-config --cflags --libs gtk+-3.0 json-glib-1.0)
#include <dlfcn.h>
#include <gtk/gtk.h>
#include <json-glib/json-glib.h>
#include <string.h>

#define SECONDS 5

// waybar's side of the contract, from its resources/custom_modules/cffi_example/waybar_cffi_module.h
typedef struct wbcffi_module wbcffi_module;
typedef struct {
    wbcffi_module *obj;
    const char *waybar_version;
    GtkContainer *(*get_root_widget)(wbcffi_module *);
    void (*queue_update)(wbcffi_module *);
} wbcffi_init_info;
typedef struct {
    const char *key, *value;
} wbcffi_config_entry;
const size_t wbcffi_version = 2;

typedef struct {
    unsigned gpu, memory;
} nvml_utilization;
typedef struct {
    unsigned long long total, free, used;
} nvml_memory;
typedef struct {
    GtkWidget *label;
    char *format;
} module;

static struct {
    void *library, *card;
    int (*shutdown)(void);
    int (*utilization)(void *, nvml_utilization *);
    int (*temperature)(void *, int, unsigned *);
    int (*memory)(void *, nvml_memory *);
    int (*power)(void *, unsigned *);
    GSList *modules;
    guint timer;
    gboolean failing;
} nvml;

static const char *open_nvml(void) {
    int (*init)(void), (*card)(unsigned, void **);
    nvml.library = dlopen("libnvidia-ml.so.1", RTLD_NOW);
    if (!nvml.library)
        return dlerror();
    init = dlsym(nvml.library, "nvmlInit_v2");
    card = dlsym(nvml.library, "nvmlDeviceGetHandleByIndex_v2");
    nvml.shutdown = dlsym(nvml.library, "nvmlShutdown");
    nvml.utilization = dlsym(nvml.library, "nvmlDeviceGetUtilizationRates");
    nvml.temperature = dlsym(nvml.library, "nvmlDeviceGetTemperature");
    nvml.memory = dlsym(nvml.library, "nvmlDeviceGetMemoryInfo");
    nvml.power = dlsym(nvml.library, "nvmlDeviceGetPowerUsage");
    if (!init || !card || !nvml.shutdown || !nvml.utilization || !nvml.temperature || !nvml.memory || !nvml.power)
        return "this nvml lacks a function the module needs";
    if (init() != 0)
        return "nvml would not start";
    if (card(0, &nvml.card) != 0) {
        nvml.shutdown();
        return "nvml found no card";
    }
    return NULL;
}

static gboolean sample(gpointer unused) {
    static const char *names[] = {"{usage}", "{temperature}", "{memory}", "{power}"};
    nvml_utilization load = {0};
    nvml_memory memory = {0};
    unsigned heat = 0, milliwatts = 0;
    char values[4][16];
    (void)unused;
    // the three after the first only fill the drawer, so one failing does not take the usage with it
    gboolean failed = nvml.utilization(nvml.card, &load) != 0;
    nvml.temperature(nvml.card, 0, &heat);
    nvml.memory(nvml.card, &memory);
    nvml.power(nvml.card, &milliwatts);
    if (failed && !nvml.failing)
        g_warning("gpu: nvml stopped answering, the reading is stale");
    nvml.failing = failed;
    g_snprintf(values[0], sizeof values[0], failed ? "?" : "%u", load.gpu);
    g_snprintf(values[1], sizeof values[1], "%u", heat);
    g_snprintf(values[2], sizeof values[2], "%.1f", memory.used / 1073741824.0);
    g_snprintf(values[3], sizeof values[3], "%u", (milliwatts + 500) / 1000);
    for (GSList *at = nvml.modules; at; at = at->next) {
        module *self = at->data;
        GString *text = g_string_new(self->format);
        for (size_t n = 0; n < G_N_ELEMENTS(names); n++)
            g_string_replace(text, names[n], values[n], 0);
        // an unchanged label would still be laid out and drawn again
        if (strcmp(text->str, gtk_label_get_label(GTK_LABEL(self->label))) != 0)
            gtk_label_set_markup(GTK_LABEL(self->label), text->str);
        g_string_free(text, TRUE);
    }
    return G_SOURCE_CONTINUE;
}

void *wbcffi_init(const wbcffi_init_info *info, const wbcffi_config_entry *config, size_t entries) {
    if (!nvml.modules) {
        const char *why = open_nvml();
        if (why) {
            g_warning("gpu: %s", why);
            if (nvml.library)
                dlclose(nvml.library);
            nvml.library = NULL;
            return NULL;
        }
    }
    module *self = g_new0(module, 1);
    for (size_t n = 0; n < entries; n++) {
        if (strcmp(config[n].key, "format") != 0)
            continue;
        // waybar hands every value over as json, so a string arrives quoted and escaped
        JsonNode *value = json_from_string(config[n].value, NULL);
        if (value && JSON_NODE_HOLDS_VALUE(value))
            self->format = json_node_dup_string(value);
        if (value)
            json_node_unref(value);
    }
    if (!self->format)
        self->format = g_strdup("{usage}%");
    self->label = gtk_label_new("");
    gtk_widget_set_name(self->label, "gpu");
    gtk_container_add(info->get_root_widget(info->obj), self->label);
    gtk_widget_show(self->label);
    nvml.modules = g_slist_prepend(nvml.modules, self);
    if (!nvml.timer)
        nvml.timer = g_timeout_add_seconds(SECONDS, sample, NULL);
    sample(NULL);
    return self;
}

void wbcffi_deinit(void *instance) {
    module *self = instance;
    nvml.modules = g_slist_remove(nvml.modules, self);
    g_free(self->format);
    g_free(self);
    if (nvml.modules)
        return;
    g_source_remove(nvml.timer);
    nvml.timer = 0;
    nvml.shutdown();
    dlclose(nvml.library);
    nvml.library = NULL;
}
