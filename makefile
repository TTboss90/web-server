CC = gcc
CFLAGS = -Wall -Wextra 
LDLIBS = -lssl -lcrypto
PICFLAGS = -fPIC -shared

T = out/webserver

SRC = $(wildcard src/*.c)
OBJ = $(patsubst src/%.c,out/%.o,$(SRC))

API_SRC = $(shell find html -type f -name '*.c')
API_LIB = $(patsubst html/%.c,out/html/%.so,$(API_SRC))

PLUGIN_SRC = $(shell find plugins -type f -name '*.c')
PLUGIN_LIB = $(patsubst plugins/%.c,out/plugins/%.so,$(PLUGIN_SRC))

NONE_EXISTING_PLUGIN_LIB = $(filter-out $(wildcard out/plugins/**/*.so),$(PLUGIN_LIB))
NONE_EXISTING_API_LIB = $(filter-out $(wildcard out/html/**/*.so),$(API_LIB))

build: make_out_dirs build_site $(T)

make_out_dirs:
	mkdir -p out
	mkdir -p out/html
	mkdir -p out/plugins

$(T): $(OBJ)
	$(CC) $(CFLAGS) -o $@ $^ $(LDLIBS)

out/%.o: src/%.c
	$(CC) $(CFLAGS) -c $< -o $@

out/html/%.so: html/%.c
	$(CC) $(CFLAGS) $(PICFLAGS) -I./src -I./plugins $< -o $@ $(LDLIBS)

out/plugins/%.so: plugins/%.c
	$(CC) $(CFLAGS) $(PICFLAGS) -I./plugins $< -o $@ $(LDLIBS)

build_site:  html_folder build_plugin out_files $(NONE_EXISTING_API_LIB)

build_plugin: plugin_folder $(NONE_EXISTING_PLUGIN_LIB)

html_folder:
	find out/html -type f | while read -r file; do \
		source="html/$${file#out/html/}"; \
		source="$${source%.so}.c"; \
		if [ ! -f "$$source" ]; then \
			rm "$$file"; \
		fi; \
	done
	mkdir -p out/html
	cp -r html/. out/html/
	find out/html -name '*.c' -delete

plugin_folder:
	find out/plugins -type f | while read -r file; do \
		source="plugins/$${file#out/plugins/}"; \
		source="$${source%.so}.c"; \
		if [ ! -f "$$source" ]; then \
			rm "$$file"; \
		fi; \
	done
	mkdir -p out/plugins
	cp -r plugins/. out/plugins/
	find out/plugins -name '*.c' -delete

out_files:
	cp -r out_files/. out/

clean:
	rm -rf out

run: build
	cd out && ./webserver $(args)

run_site: build_site
	cd out && ./webserver $(args)

.PHONY: run clean plugin_folder html html_folder build build_plugin build_site run_site out_files make_out_dirs