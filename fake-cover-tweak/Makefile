TARGET := iphone:clang:latest:17.0
ARCHS := arm64

# Build the injectable dylib in release mode so the output is always
# .theos/obj/FakeCover.dylib. Without this, Theos defaults to an unoptimized
# debug build in .theos/obj/debug/ when FINALPACKAGE is not set.
FINALPACKAGE = 1

include $(THEOS)/makefiles/common.mk

# The cover UI is SwiftUI (shared with the simulator host app in
# simulator-host/). Tweak.x stays Objective-C/Logos and talks to Swift through
# the generated FakeCover-Swift.h header. iOS 17 is required for SwiftData and
# Observation; Liquid Glass is used on iOS 26+ with an ultraThinMaterial
# fallback on iOS 17-25.
TWEAK_NAME = FakeCover
FakeCover_FILES = Tweak.x \
    NotesUI/GlassSurface.swift \
    NotesUI/NotesModels.swift \
    NotesUI/TriggerStore.swift \
    NotesUI/SecretGestureEngine.swift \
    NotesUI/NoteRow.swift \
    NotesUI/NotesListView.swift \
    NotesUI/NotesListHeader.swift \
    NotesUI/NotesListRows.swift \
    NotesUI/NoteEditorView.swift \
    NotesUI/NoteEditorParts.swift \
    NotesUI/NoteEditorToolbar.swift \
    NotesUI/FoldersSettingsView.swift \
    NotesUI/FoldersSettingsParts.swift \
    NotesUI/NotesCoverView.swift
FakeCover_CFLAGS = -fobjc-arc -Wall
FakeCover_SWIFT_VERSION = 5
FakeCover_FRAMEWORKS = UIKit SwiftUI SwiftData

include $(THEOS)/makefiles/tweak.mk
