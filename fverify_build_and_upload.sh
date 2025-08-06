#!/bin/bash

# ===== 公共配置 =====
FTP_HOST=10.10.22.117
FTP_USER=hdspackage
FTP_PASS='tma@1100'

# 根据不同版本设置 TMP_DIR
CENTOS_TMP_DIR=/tmp/fverify_builds_centOS7
OPENEULER_TMP_DIR=/tmp/fverify_builds_openEuler
BCLINUX_TMP_DIR_U1=/tmp/fverify_builds_bclinux2210u1
BCLINUX_TMP_DIR_U2=/tmp/fverify_builds_bclinux2210u2

mkdir -p "$CENTOS_TMP_DIR"
mkdir -p "$OPENEULER_TMP_DIR"
mkdir -p "$BCLINUX_TMP_DIR_U1"
mkdir -p "$BCLINUX_TMP_DIR_U2"

# ===== 函数：FTP 上传 =====
upload_to_ftp() {
    local local_file=$1
    local remote_dir=$2

    # 获取本地文件所在目录
    local local_dir=$(dirname "$local_file")
    local file_name=$(basename "$local_file")

    # 打印调试信息
    echo "本地文件路径：$local_file"
    echo "本地目录：$local_dir"
    echo "文件名：$file_name"
    echo "远程目录 $remote_dir"

    # 确保路径存在
    if [ ! -f "$local_file" ]; then
        echo "❌ 本地文件不存在: $local_file"
        exit 1
    fi

    # FTP 上传命令
    ftp -inv "$FTP_HOST" <<EOF
user $FTP_USER $FTP_PASS
lcd "$local_dir"

cd "$remote_dir"
put "$file_name"

bye
EOF
}

# ===== 函数：删除文件（如果存在） =====
remove_existing_file() {
    local target_file=$1
    if [ -f "$target_file" ]; then
        echo "删除已存在文件: $target_file"
        rm -f "$target_file" || { echo "❌ 无法删除文件: $target_file"; exit 1; }
    fi
}

# ===== 1. 编译 CentOS 版本 =====
echo "【1】编译 CentOS..."
CENTOS_SRC=~/code/fverify
cd "$CENTOS_SRC" || { echo "目录不存在: $CENTOS_SRC"; exit 1; }

make clean
make ver=release -j || { echo "❌ CentOS 编译失败"; exit 1; }

cp build/fverify "$CENTOS_TMP_DIR/fverify"

echo "→ 上传 CentOS 构建产物..."
upload_to_ftp "$CENTOS_TMP_DIR/fverify" "new/centos7/x86_64/tools"

# ===== 2. 编译 openEuler 版本 =====
echo "【2】容器中编译 openEuler..."
CONTAINER=openeuler1
CONTAINER_SRC=/root/code/fverify
CONTAINER_BIN=$CONTAINER_SRC/build/fverify

docker exec "$CONTAINER" bash -c "cd $CONTAINER_SRC && make clean && make ver=release -j" || {
    echo "❌ openEuler 容器构建失败"
    exit 1
}

# 删除目标文件（如果存在）
remove_existing_file "$OPENEULER_TMP_DIR/fverify"

docker cp "$CONTAINER:$CONTAINER_BIN" "$OPENEULER_TMP_DIR/fverify" || {
    echo "❌ 拷贝容器文件失败"; exit 1;
}

echo "→ 上传 openEuler 构建产物..."
upload_to_ftp "$OPENEULER_TMP_DIR/fverify" \
    "new/openEuler22/x86_64/tools"
upload_to_ftp "$OPENEULER_TMP_DIR/fverify" \
    "new/openEuler22.03(LTS-SP1)/x86_64/tools"

# ===== 3. 编译 bclinux2210u1 版本 =====
echo "【3】容器中编译 bclinux2210u1..."
BCLINUX_U1_CONTAINER=bclinux-2210u1-v1
BCLINUX_U1_SRC=/root/code/fverify
BCLINUX_U1_BIN=$BCLINUX_U1_SRC/build/fverify

docker exec "$BCLINUX_U1_CONTAINER" bash -c "cd $BCLINUX_U1_SRC && make clean && make ver=release -j" || {
    echo "❌ bclinux2210u1 容器构建失败"
    exit 1
}

# 删除目标文件（如果存在）
remove_existing_file "$BCLINUX_TMP_DIR_U1/fverify"

docker cp "$BCLINUX_U1_CONTAINER:$BCLINUX_U1_BIN" "$BCLINUX_TMP_DIR_U1/fverify" || {
    echo "❌ 拷贝 bclinux2210u1 文件失败"; exit 1;
}

echo "→ 上传 bclinux2210u1 构建产物..."
upload_to_ftp "$BCLINUX_TMP_DIR_U1/fverify" \
    "new/bclinux22.10U1/x86_64/tools"

# ===== 4. 编译 bclinux2210u2 版本 =====
echo "【4】容器中编译 bclinux2210u2..."
BCLINUX_U2_CONTAINER=bclinux2210u2
BCLINUX_U2_SRC=/root/code/fverify
BCLINUX_U2_BIN=$BCLINUX_U2_SRC/build/fverify

docker exec "$BCLINUX_U2_CONTAINER" bash -c "cd $BCLINUX_U2_SRC && make clean && make ver=release -j" || {
    echo "❌ bclinux2210u2 容器构建失败"
    exit 1
}

# 删除目标文件（如果存在）
remove_existing_file "$BCLINUX_TMP_DIR_U2/fverify"

docker cp "$BCLINUX_U2_CONTAINER:$BCLINUX_U2_BIN" "$BCLINUX_TMP_DIR_U2/fverify" || {
    echo "❌ 拷贝 bclinux2210u2 文件失败"; exit 1;
}

echo "→ 上传 bclinux2210u2 构建产物..."
upload_to_ftp "$BCLINUX_TMP_DIR_U2/fverify" \
    "new/bclinux22.10U2/x86_64/tools"

echo "✅ 所有步骤完成。"
