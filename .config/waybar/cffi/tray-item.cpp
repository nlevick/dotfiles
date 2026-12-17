#include <gtkmm/label.h>

extern "C" gboolean tray_item_matches(GtkWidget *widget, const char *title) {
    // Waybar 0.16 stores the tooltip in a custom Gtk::Label (util/tooltip.hpp).
    auto *label = static_cast<Gtk::Label *>(
        g_object_get_data(G_OBJECT(widget), "waybar-tooltip-label"));
    if (label) return !g_strcmp0(gtk_label_get_text(label->gobj()), title);

    g_autofree char *tooltip = gtk_widget_get_tooltip_text(widget);
    return !g_strcmp0(tooltip, title);
}
