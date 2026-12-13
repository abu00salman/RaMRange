.PHONY: test build
test:
	python3 test.py
build: test
	chmod 755 pkg/usr/bin/ramrange
	dpkg-deb --root-owner-group -Zxz --build pkg RaMRange_0.2.0-alpha1_iphoneos-arm64e.deb
