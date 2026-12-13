.PHONY: test build
ZIG ?= $(shell command -v zig)
APP = mobile/Applications/RaMRange.app
build: test
	python3 native/assets.py
	$(ZIG) cc -target aarch64-ios.15.0 -isystem $(dir $(ZIG))lib/libc/include/any-macos-any -DRR_CROSS -fobjc-arc -fblocks -fobjc-exceptions -Os -fno-sanitize=all -Wno-incompatible-pointer-types -c native/Main.m -o gui.o
	python3 native/link.py $(ZIG) $(APP)/RaMRange
	python3 native/adhoc.py $(APP)/RaMRange
	python3 native/verify.py
	chmod 755 mobile/DEBIAN/postinst mobile/DEBIAN/prerm $(APP)/RaMRange
	dpkg-deb --root-owner-group -Zxz --build mobile RaMRange_0.3.4-alpha1_iphoneos-arm64e.deb
test:
	cc -Wall -Werror native/test_match.c -o /tmp/rr_match_test && /tmp/rr_match_test
	python3 test.py
