TARGET := iphone:clang:latest:15.0
ARCHS := arm64

# Build the injectable dylib in release mode so the output is always
# .theos/obj/FakeCover.dylib. Without this, Theos defaults to an unoptimized
# debug build in .theos/obj/debug/ when FINALPACKAGE is not set.
FINALPACKAGE = 1

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = FakeCover
FakeCover_FILES = Tweak.x FakeNotesViewController.m
FakeCover_CFLAGS = -fobjc-arc -Wall
FakeCover_FRAMEWORKS = UIKit

include $(THEOS)/makefiles/tweak.mk
