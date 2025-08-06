#!/bin/bash

# 创建文件的计数器
count=1

while true; do
    tmp_filename="file_${count}.tmp"
    final_filename="file_${count}.txt"

    echo "生成 $tmp_filename..."

    # 使用 dd 命令生成 1GB 文件（写入 /dev/zero）
    dd if=/dev/zero of="$tmp_filename" bs=10K count=1 status=progress

    # 检查是否成功生成
    if [ $? -eq 0 ]; then
        mv "$tmp_filename" "/root/1/$final_filename"
        echo "已重命名为 $final_filename"
    else
        echo "生成失败，退出脚本"
        exit 1
    fi

    # 增加计数器
    count=$((count + 1))
done
