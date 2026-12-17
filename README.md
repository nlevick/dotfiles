# dotfiles
Setup configuration files

## Waybar cursor module

After linking `~/.config/waybar`, run `make -C ~/.config/waybar/cffi` before
starting Waybar. This requires C and C++ compilers, gtkmm 3 development files, pkg-config,
and jq. Run it again if you move the checkout. It builds the cursor module and
writes its local path into a generated JSON file.
