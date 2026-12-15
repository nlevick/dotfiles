desktop-cursor.so: desktop-cursor.c
	$(CC) -Wall -O2 -shared -fPIC -o $@ $< $(shell pkg-config --cflags --libs gtk+-3.0)
