.PHONY: all build run bundle clean

all: build

build:
	swift build

run:
	swift run

bundle:
	@echo "Building release binary..."
	swift build -c release
	@echo "Assembling KunKad.app bundle..."
	rm -rf build/KunKad.app
	mkdir -p build/KunKad.app/Contents/MacOS
	mkdir -p build/KunKad.app/Contents/Resources
	
	# Copy executable
	cp .build/release/KunKad build/KunKad.app/Contents/MacOS/
	
	# Copy App Icon if available
	@if [ -f "AppIcon.icns" ]; then \
		cp AppIcon.icns build/KunKad.app/Contents/Resources/AppIcon.icns; \
		echo "AppIcon.icns copied successfully."; \
	fi
	
	# Copy resources bundle (SPM compiles resources into a bundle)
	@if [ -d ".build/release/KunKad_KunKad.bundle" ]; then \
		cp -R .build/release/KunKad_KunKad.bundle build/KunKad.app/Contents/MacOS/; \
		echo "Resources bundle copied successfully."; \
	else \
		echo "Warning: Resources bundle not found at .build/release/KunKad_KunKad.bundle"; \
	fi
	
	# Write Info.plist
	@echo '<?xml version="1.0" encoding="UTF-8"?>' > build/KunKad.app/Contents/Info.plist
	@echo '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">' >> build/KunKad.app/Contents/Info.plist
	@echo '<plist version="1.0">' >> build/KunKad.app/Contents/Info.plist
	@echo '<dict>' >> build/KunKad.app/Contents/Info.plist
	@echo '    <key>CFBundleExecutable</key>' >> build/KunKad.app/Contents/Info.plist
	@echo '    <string>KunKad</string>' >> build/KunKad.app/Contents/Info.plist
	@echo '    <key>CFBundleIdentifier</key>' >> build/KunKad.app/Contents/Info.plist
	@echo '    <string>com.kun.kunkad</string>' >> build/KunKad.app/Contents/Info.plist
	@echo '    <key>CFBundleName</key>' >> build/KunKad.app/Contents/Info.plist
	@echo '    <string>KunKad</string>' >> build/KunKad.app/Contents/Info.plist
	@echo '    <key>CFBundleIconFile</key>' >> build/KunKad.app/Contents/Info.plist
	@echo '    <string>AppIcon</string>' >> build/KunKad.app/Contents/Info.plist
	@echo '    <key>CFBundlePackageType</key>' >> build/KunKad.app/Contents/Info.plist
	@echo '    <string>APPL</string>' >> build/KunKad.app/Contents/Info.plist
	@echo '    <key>CFBundleShortVersionString</key>' >> build/KunKad.app/Contents/Info.plist
	@echo '    <string>1.6.0</string>' >> build/KunKad.app/Contents/Info.plist
	@echo '    <key>LSMinimumSystemVersion</key>' >> build/KunKad.app/Contents/Info.plist
	@echo '    <string>14.0</string>' >> build/KunKad.app/Contents/Info.plist
	@echo '    <key>NSHighResolutionCapable</key>' >> build/KunKad.app/Contents/Info.plist
	@echo '    <true/>' >> build/KunKad.app/Contents/Info.plist
	@echo '</dict>' >> build/KunKad.app/Contents/Info.plist
	@echo '</plist>' >> build/KunKad.app/Contents/Info.plist
	
	@echo "KunKad.app bundled successfully in build/KunKad.app!"

dmg: bundle
	@echo "Creating KunKad.dmg installer..."
	rm -rf build/KunKad.dmg build/dmg_temp
	mkdir -p build/dmg_temp
	cp -R build/KunKad.app build/dmg_temp/
	ln -s /Applications build/dmg_temp/Applications
	hdiutil create -volname "KunKad" -srcfolder build/dmg_temp -ov -format UDZO build/KunKad.dmg
	rm -rf build/dmg_temp
	@echo "KunKad.dmg created successfully at build/KunKad.dmg!"

clean:
	swift package clean
	rm -rf build/
