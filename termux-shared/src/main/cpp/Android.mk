LOCAL_PATH:= $(call my-dir)
include $(CLEAR_VARS)
LOCAL_LDLIBS := -llog
# 16 KB page-size alignment for Android 15+ devices (see terminal-emulator).
LOCAL_LDFLAGS := -Wl,-z,max-page-size=16384
LOCAL_MODULE := local-socket
LOCAL_SRC_FILES := local-socket.cpp
include $(BUILD_SHARED_LIBRARY)
