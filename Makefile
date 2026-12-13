CC      ?= clang
PREFIX  ?= /usr/local
TARGET  := ferritemd
APP     := FerriteMD.app

.PHONY: all app pack clean install

all: $(TARGET)

pack:
	python3 scripts/pack_ui.py

src/ui_blob.inc: src/ui.html scripts/pack_ui.py
	python3 scripts/pack_ui.py

$(TARGET): src/ferritemd.s src/ui_blob.inc
	$(CC) -arch arm64 -O2 -Wl,-dead_strip -Wl,-x \
		src/ferritemd.s \
		-framework Foundation -framework AppKit -framework WebKit -lz \
		-o $(TARGET)
	strip $(TARGET)

app: $(TARGET) assets/Info.plist assets/AppIcon.icns
	rm -rf $(APP)
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	install -m 755 $(TARGET) $(APP)/Contents/MacOS/$(TARGET)
	install -m 644 assets/Info.plist $(APP)/Contents/Info.plist
	install -m 644 assets/AppIcon.icns $(APP)/Contents/Resources/AppIcon.icns
	codesign --force --deep --sign - $(APP) >/dev/null 2>&1 || true

install: app
	install -d $(PREFIX)/bin $(PREFIX)/$(APP)/Contents/MacOS $(PREFIX)/$(APP)/Contents/Resources
	install -m 755 $(APP)/Contents/MacOS/$(TARGET) $(PREFIX)/$(APP)/Contents/MacOS/$(TARGET)
	install -m 644 $(APP)/Contents/Info.plist $(PREFIX)/$(APP)/Contents/Info.plist
	install -m 644 $(APP)/Contents/Resources/AppIcon.icns $(PREFIX)/$(APP)/Contents/Resources/AppIcon.icns
	codesign --force --deep --sign - $(PREFIX)/$(APP) >/dev/null 2>&1 || true
	ln -sf ../$(APP)/Contents/MacOS/$(TARGET) $(PREFIX)/bin/$(TARGET)

clean:
	rm -rf $(TARGET) $(APP)
