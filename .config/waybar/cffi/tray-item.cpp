#include <gtkmm/label.h>

extern "C" gboolean is_proton_tray_item(GtkWidget *widget) {
    // Waybar 0.16 stores the tooltip in a custom Gtk::Label (util/tooltip.hpp).
    auto *label = static_cast<Gtk::Label *>(
        g_object_get_data(G_OBJECT(widget), "waybar-tooltip-label"));
    if (label) return !g_strcmp0(gtk_label_get_text(label->gobj()), "Proton VPN");

    g_autofree char *title = gtk_widget_get_tooltip_text(widget);
    return !g_strcmp0(title, "Proton VPN");
}
