# Single Makefile replacing the previous CMake build.
#   make          -> builds ./btd_ai and the python module
#   make btd_ai   -> game executable only
#   make python   -> python bindings only (pybtd_ai<ext-suffix>)
#   make clean

CC  := clang
CXX := clang++

BUILD_DIR := build

PKGS     := jsoncpp libpng glfw3 gl
PKG_CFLAGS := $(shell pkg-config --cflags $(PKGS))
PKG_LIBS   := $(shell pkg-config --libs $(PKGS))

INCLUDES := -Iinclude -Iinclude/opengl_classes -Iinclude/imgui_backends -Iimgui

# -fPIC everywhere so the same objects can go into the python shared module
CFLAGS   ?= -O2
CXXFLAGS ?= -O2
CFLAGS   += -fPIC -MMD -MP $(INCLUDES) $(PKG_CFLAGS)
CXXFLAGS += -std=c++17 -fPIC -MMD -MP $(INCLUDES) $(PKG_CFLAGS)
LDLIBS   := $(PKG_LIBS) -ldl

# ---- sources ---------------------------------------------------------------
CLASS_SRCS := \
	src/Game.cpp src/Bloon.cpp src/Tower.cpp src/Projectile.cpp \
	src/RoundGenerator.cpp src/MapLayout.cpp \
	src/opengl_classes/Shader.cpp src/opengl_classes/Texture.cpp \
	src/opengl_classes/SpriteRenderer.cpp src/opengl_classes/ResourceManager.cpp \
	src/imgui_backends/imgui_impl_glfw.cpp src/imgui_backends/imgui_impl_opengl3.cpp \
	$(wildcard imgui/*.cpp)
C_SRCS := src/glad_lib/glad.c

CLASS_OBJS := $(CLASS_SRCS:%.cpp=$(BUILD_DIR)/%.o) $(C_SRCS:%.c=$(BUILD_DIR)/%.o)
CLASS_LIB  := $(BUILD_DIR)/libbtd_ai_classes.a

MAIN_OBJ := $(BUILD_DIR)/main.o
EXE      := btd_ai

# ---- python bindings -------------------------------------------------------
PYTHON        ?= python3
PY_INCLUDES   := $(shell $(PYTHON) -m pybind11 --includes 2>/dev/null)
PY_EXT_SUFFIX := $(shell $(PYTHON) -c "import sysconfig; print(sysconfig.get_config_var('EXT_SUFFIX'))")
PY_OBJ        := $(BUILD_DIR)/python_module.o
PY_MODULE     := pybtd_ai$(PY_EXT_SUFFIX)

# ---- targets ---------------------------------------------------------------
.PHONY: all python clean
all: $(EXE) python

python: $(PY_MODULE)

$(CLASS_LIB): $(CLASS_OBJS)
	@mkdir -p $(dir $@)
	$(AR) rcs $@ $^

$(EXE): $(MAIN_OBJ) $(CLASS_LIB)
	$(CXX) $(LDFLAGS) -o $@ $^ $(LDLIBS)

$(PY_MODULE): $(PY_OBJ) $(CLASS_LIB)
	$(CXX) -shared $(LDFLAGS) -o $@ $^ $(LDLIBS)

$(PY_OBJ): python_module.cpp
	@mkdir -p $(dir $@)
	@test -n "$(PY_INCLUDES)" || { echo "pybind11 not found for $(PYTHON) (pip install pybind11)"; exit 1; }
	$(CXX) $(CXXFLAGS) -fvisibility=hidden $(PY_INCLUDES) -c $< -o $@

$(BUILD_DIR)/%.o: %.cpp
	@mkdir -p $(dir $@)
	$(CXX) $(CXXFLAGS) -c $< -o $@

$(BUILD_DIR)/%.o: %.c
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -c $< -o $@

clean:
	rm -rf $(BUILD_DIR) $(EXE) pybtd_ai*.so

-include $(shell find $(BUILD_DIR) -name '*.d' 2>/dev/null)
