CC = gcc

# 获取 pkg-config 的 flags
CFLAGS = $(shell pkg-config --cflags libavformat libavcodec libavutil libswscale libswresample)
LIBS = $(shell pkg-config --libs libavformat libavcodec libavutil libswscale libswresample)

# 源文件和目标文件
SRC = $(wildcard *.c)
OBJ = $(SRC:.c=.o)
TARGET = fverify

# 生成依赖文件的规则
DEPS = $(OBJ:.o=.d)

# 设置构建目录
BUILD_DIR = build

# 确保构建目录存在
$(shell mkdir -p $(BUILD_DIR))

# 编译目标
$(BUILD_DIR)/$(TARGET): $(addprefix $(BUILD_DIR)/,$(OBJ))
	$(CC) -o $@ $(addprefix $(BUILD_DIR)/,$(OBJ)) $(LIBS)

# 编译源文件并生成目标文件和依赖文件
$(BUILD_DIR)/%.o: %.c | $(BUILD_DIR)
	$(CC) -c $< -o $@ $(CFLAGS)

# 生成 .d 文件规则
$(BUILD_DIR)/%.d: %.c
	@$(CC) $(CFLAGS) -MM -MT '$@' $< -MF $@

# 包含所有的 .d 文件，确保依赖关系被处理
-include $(addprefix $(BUILD_DIR)/,$(DEPS))

# 创建目录规则
$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

# 安装规则
install: $(BUILD_DIR)/$(TARGET)
	sudo install -m 755 $< /home/haohan/fverify/$(TARGET)

# 卸载规则
uninstall:
	rm -f /home/haohan/fverify/$(TARGET)

# 清理中间文件
clean:
	rm -f $(BUILD_DIR)/$(OBJ) $(BUILD_DIR)/$(DEPS) $(BUILD_DIR)/$(TARGET)

# 默认目标
all: $(BUILD_DIR)/$(TARGET)

.PHONY: all install uninstall clean