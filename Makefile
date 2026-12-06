FLUTTER ?= flutter
DART ?= dart
DEBUG_INFO_DIR := build/debug-info

.PHONY: help format analyze test check apk-debug apk-release apk-split aab clean

help:
	@echo "Remora Makefile targets:"
	@echo "  make check       - Format, analyze, and run all tests"
	@echo "  make format      - Format Dart files in lib/ and test/"
	@echo "  make analyze     - Run flutter analyze"
	@echo "  make test        - Run flutter test"
	@echo "  make apk-debug   - Build debug APK"
	@echo "  make apk-release - Build obfuscated release APK"
	@echo "  make apk-split   - Build per-ABI obfuscated release APKs"
	@echo "  make aab         - Build obfuscated release App Bundle (.aab)"
	@echo "  make clean       - Clean build artifacts"

format:
	$(DART) format lib test

analyze:
	$(FLUTTER) analyze

test:
	$(FLUTTER) test

check: format analyze test

apk-debug:
	$(FLUTTER) build apk --debug

apk-release:
	$(FLUTTER) build apk --release --obfuscate --split-debug-info=$(DEBUG_INFO_DIR)

apk-split:
	$(FLUTTER) build apk --release --split-per-abi --obfuscate --split-debug-info=$(DEBUG_INFO_DIR)

aab:
	$(FLUTTER) build appbundle --release --obfuscate --split-debug-info=$(DEBUG_INFO_DIR)

clean:
	$(FLUTTER) clean
	rm -rf $(DEBUG_INFO_DIR)
