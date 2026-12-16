# Waybar expands ~ in include paths but passes module_path directly to dlopen.
.PHONY: all
all: desktop-cursor.so
	jq -n --arg path "$$PWD/$<" '{"cffi/desktop-cursor": {"module_path": $$path}}' > desktop-cursor.json.tmp
	mv desktop-cursor.json.tmp desktop-cursor.json

desktop-cursor.so: desktop-cursor.c
	$(CC) -Wall -O2 -shared -fPIC -o $@ $< $(shell pkg-config --cflags --libs gtk+-3.0)
