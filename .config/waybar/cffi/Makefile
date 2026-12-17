# Waybar expands ~ in include paths but passes module_path directly to dlopen.
.PHONY: all
all: desktop-cursor.so
	jq -n --arg path "$$PWD/$<" '{"cffi/desktop-cursor": {"module_path": $$path}}' > desktop-cursor.json.tmp
	mv desktop-cursor.json.tmp desktop-cursor.json

desktop-cursor.so: desktop-cursor.c tray-item.cpp
	$(CC) -Wall -O2 -fPIC -c -o $@.o $< $(shell pkg-config --cflags gtk+-3.0)
	$(CXX) -Wall -O2 -shared -fPIC -o $@.tmp $@.o tray-item.cpp $(shell pkg-config --cflags --libs gtkmm-3.0)
	mv $@.tmp $@
	$(RM) $@.o
