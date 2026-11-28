APP_NAME   := DemoTyper
BUNDLE_ID  := dev.demotyper.DemoTyper
BUILD_APP  := build/$(APP_NAME).app
INSTALL_DIR ?= /Applications

.PHONY: all build run install uninstall reset-permissions clean

all: build

## Build build/DemoTyper.app (signed with $SIGN_IDENTITY, your Apple Development cert, or ad-hoc)
build:
	./build-app.sh

## Build and launch from the build folder
run: build
	-pkill -f "$(APP_NAME).app/Contents/MacOS/$(APP_NAME)"
	open "$(BUILD_APP)"

## Build and copy into /Applications (override with INSTALL_DIR=~/Applications)
install: build
	-pkill -f "$(APP_NAME).app/Contents/MacOS/$(APP_NAME)"
	mkdir -p "$(INSTALL_DIR)"
	rm -rf "$(INSTALL_DIR)/$(APP_NAME).app"
	ditto "$(BUILD_APP)" "$(INSTALL_DIR)/$(APP_NAME).app"
	@echo "Installed to $(INSTALL_DIR)/$(APP_NAME).app"
	open "$(INSTALL_DIR)/$(APP_NAME).app"

## Remove the app (keeps your snippets; see README to remove those too)
uninstall:
	-pkill -f "$(APP_NAME).app/Contents/MacOS/$(APP_NAME)"
	rm -rf "$(INSTALL_DIR)/$(APP_NAME).app"
	@echo "Removed $(INSTALL_DIR)/$(APP_NAME).app"

## Clear DemoTyper's Accessibility grant (use if typing stops working after a rebuild)
reset-permissions:
	tccutil reset Accessibility $(BUNDLE_ID)

clean:
	rm -rf build .build
