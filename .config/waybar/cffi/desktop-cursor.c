// Build with make. Waybar's cursor option applies to the entire workspace list.
// GTK updates each widget's style when Sway changes focus, even under a still mouse.
#include <gtk/gtk.h>

const size_t wbcffi_version = 1;
static guint instances, signal_id, map_id;
static gulong hook, map_hook;

gboolean tray_item_matches(GtkWidget *widget, const char *title);

// GTK anchors the menu one pixel past the click. Keep its top left
// under the tray icon, with the same 5px gap as the other bar popups.
static void position_tray_menu(GtkWidget *widget, GdkEventButton *button) {
    GtkWidget *bar = gtk_widget_get_toplevel(widget);
    gint x, y, bar_x, bar_y;
    if (!gtk_widget_translate_coordinates(widget, bar, 0, 0, &x, &y)) return;
    gdk_window_get_origin(gtk_widget_get_window(bar), &bar_x, &bar_y);
    gint dx = bar_x + x - (gint)button->x_root - 1;
    gint dy = bar_y + gtk_widget_get_allocated_height(bar) + 5 - (gint)button->y_root - 1;
    for (GList *it = gtk_menu_get_for_attach_widget(widget); it; it = it->next)
        g_object_set(it->data, "rect-anchor-dx", dx, "rect-anchor-dy", dy, NULL);
}

static gboolean handle_tray_click(GtkWidget *widget, GdkEvent *event, gpointer data) {
    if (event->type != GDK_BUTTON_PRESS) return FALSE;
    if (event->button.button != GDK_BUTTON_PRIMARY && event->button.button != GDK_BUTTON_SECONDARY)
        return FALSE;
    if (tray_item_matches(widget, "Remmina")) {
        position_tray_menu(widget, &event->button);
        return FALSE;
    }
    // Proton leaves its tray activation callback unset.
    if (event->button.button != GDK_BUTTON_PRIMARY || !tray_item_matches(widget, "Proton VPN"))
        return FALSE;
    return g_spawn_command_line_async("protonvpn-app", NULL);
}

// Waybar keeps the workspace group alive when its monitor disappears.
static void monitor_unmapped(GtkWidget *label, GtkWidget *group) {
    gtk_style_context_remove_class(gtk_widget_get_style_context(group), "has-monitor");
}

static gboolean update_cursor(GSignalInvocationHint *hint, guint count,
                              const GValue *args, gpointer data) {
    GtkWidget *widget = g_value_get_object(args);
    if (!gtk_widget_get_realized(widget)) return TRUE;
    GtkWidget *parent = gtk_widget_get_parent(widget);
    GdkWindow *window = NULL;
    if (GTK_IS_EVENT_BOX(widget) && parent && !g_strcmp0(gtk_widget_get_name(parent), "tray")) {
        if (hint->signal_id == map_id) {
            g_signal_handlers_disconnect_by_func(widget, handle_tray_click, NULL);
            g_signal_connect(widget, "event", G_CALLBACK(handle_tray_click), NULL);
        }
        return TRUE;
    }
    if (GTK_IS_BUTTON(widget) && parent && !g_strcmp0(gtk_widget_get_name(parent), "workspaces")) {
        window = gtk_button_get_event_window(GTK_BUTTON(widget));
    } else if (GTK_IS_LABEL(widget)) {
        const char *name = gtk_widget_get_name(widget);
        if (g_strcmp0(name, "custom-laptop") && g_strcmp0(name, "custom-left") &&
            g_strcmp0(name, "custom-right")) return TRUE;
        parent = gtk_widget_get_ancestor(widget, GTK_TYPE_EVENT_BOX);
        if (!parent) return TRUE;
        if (hint->signal_id == map_id) {
            GtkWidget *group = gtk_widget_get_ancestor(parent, GTK_TYPE_BOX);
            if (group) {
                gtk_style_context_add_class(gtk_widget_get_style_context(group), "has-monitor");
                g_signal_handlers_disconnect_by_func(widget, monitor_unmapped, group);
                g_signal_connect_object(widget, "unmap", G_CALLBACK(monitor_unmapped), group, 0);
            }
        }
        if (gtk_widget_get_has_window(parent)) window = gtk_widget_get_window(parent);
    }
    if (!window) return TRUE;
    gboolean focused = gtk_style_context_has_class(gtk_widget_get_style_context(widget), "focused");

    GdkDisplay *display = gtk_widget_get_display(widget);
    GdkCursor *cursor;
    if (GTK_IS_LABEL(widget)) {
        // Waybar also sets the window cursor on entry. Override it for the pointer.
        GdkSeat *seat = gdk_display_get_default_seat(display);
        GdkDevice *pointer = seat ? gdk_seat_get_pointer(seat) : NULL;
        if (!pointer) return TRUE;
        cursor = gdk_cursor_new_from_name(display, focused ? "default" : "pointer");
        gdk_window_set_device_cursor(window, pointer, cursor);
    } else {
        if (focused == (gdk_window_get_cursor(window) == NULL)) return TRUE;
        cursor = focused ? NULL : gdk_cursor_new_from_name(display, "pointer");
        gdk_window_set_cursor(window, cursor);
    }
    g_clear_object(&cursor);
    return TRUE;
}

void *wbcffi_init(const void *info, const void *config, size_t len) {
    if (!instances++) {
        signal_id = g_signal_lookup("style-updated", GTK_TYPE_WIDGET);
        hook = g_signal_add_emission_hook(signal_id, 0, update_cursor, NULL, NULL);
        map_id = g_signal_lookup("map", GTK_TYPE_WIDGET);
        map_hook = g_signal_add_emission_hook(map_id, 0, update_cursor, NULL, NULL);
    }
    return &instances;
}

void wbcffi_deinit(void *instance) {
    if (!--instances && hook)
        g_signal_remove_emission_hook(signal_id, hook);
    if (!instances && map_hook) g_signal_remove_emission_hook(map_id, map_hook);
}
