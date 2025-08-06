#!/bin/bash
set -e

# 安装目录
install_dir=/home/haohan/fverify
ffmpeg_sources="$install_dir/ffmpeg_sources"

# 软件包URL（仅适用于在线安装）
pkgurl=http://10.10.22.117/hds_packages/new/ffmpeg/
pkg_name=fverify

# 默认操作模式
MODE=""

install_package() {
    local pkg_name=$1
    local tar_file=$2
    local config_cmd=$3

    echo "Installing $pkg_name..."
    cd "$ffmpeg_sources"
    if [[ "$tar_file" == *.tar.bz2 ]]; then
        tar xjvf "$tar_file"  # 对于 .tar.bz2 文件
    else
        tar xzvf "$tar_file"  # 对于 .tar.gz 文件
    fi
    cd "$pkg_name"
    eval "$config_cmd"
    make -j
    make install
    rm -rf "$ffmpeg_sources/$pkg_name"
}

install_dependencies() {
    echo "Installing dependencies..."
    echo "please pre-install: yum install autoconf automake bzip2 bzip2-devel cmake freetype-devel gcc gcc-c++ git libtool make pkgconfig zlib-devel"

    install_package "nasm-2.15.05" "nasm-2.15.05.tar.bz2" "./autogen.sh && ./configure --prefix=\"$install_dir/ffmpeg_build\" --bindir=\"$install_dir/bin\""
    install_package "yasm-1.3.0" "yasm-1.3.0.tar.gz" "./configure --prefix=\"$install_dir/ffmpeg_build\" --bindir=\"$install_dir/bin\""
    install_package "fdk-aac" "fdk-aac.tar.gz" "autoreconf -fiv && ./configure --prefix=\"$install_dir/ffmpeg_build\" --disable-shared"
    install_package "x264" "x264.tar.gz" "PKG_CONFIG_PATH=\"$install_dir/ffmpeg_build/lib/pkgconfig\" ./configure --prefix=\"$install_dir/ffmpeg_build\" --bindir=\"$install_dir/bin\" --enable-static"
    install_package "x265_4.0" "x265_4.0.tar.gz" "cd build/linux; cmake -G \"Unix Makefiles\" -DCMAKE_INSTALL_PREFIX=\"$install_dir/ffmpeg_build\" -DENABLE_SHARED:bool=off ../../source"
    install_package "lame-3.100" "lame-3.100.tar.gz" "./configure --prefix=\"$install_dir/ffmpeg_build\" --bindir=\"$install_dir/bin\" --disable-shared --enable-nasm"
    install_package "opus-1.3.1" "opus-1.3.1.tar.gz" "./configure --prefix=\"$install_dir/ffmpeg_build\" --disable-shared"
    install_package "libvpx" "libvpx.tar.gz" "./configure --prefix=\"$install_dir/ffmpeg_build\" --disable-examples --disable-unit-tests --enable-vp9-highbitdepth --as=yasm"
    install_package "ffmpeg-7.0" "ffmpeg-7.0.tar.gz" "PATH=\"$install_dir/bin:\$PATH\" PKG_CONFIG_PATH=\"$install_dir/ffmpeg_build/lib/pkgconfig\" ./configure --prefix=\"$install_dir/ffmpeg_build\" --pkg-config-flags=\"--static\" --extra-cflags=\"-I$install_dir/ffmpeg_build/include\" --extra-ldflags=\"-L$install_dir/ffmpeg_build/lib\" --extra-libs=-lpthread --extra-libs=-lm --bindir=\"$install_dir/bin\" --enable-gpl --enable-libfdk_aac --enable-libfreetype --enable-libharfbuzz --enable-libmp3lame --enable-libopus --enable-libvpx --enable-libx264 --enable-libx265 --enable-nonfree"
}

# 解析命令行参数
while [[ "$1" != "" ]]; do
    case $1 in
        --package)
            MODE="package"
            ;;
        --online-install)
            MODE="online-install"
            ;;
        --offline-install)
            MODE="offline-install"
            ;;
        *)
            echo "Invalid option: $1"
            exit 1
            ;;
    esac
    shift
done

case $MODE in
    "package")
        echo "Starting package creation..."
        echo "Cleaning up existing ffmpeg_sources directory..."
        rm -rf "$ffmpeg_sources/*" || true
        mkdir -p "$ffmpeg_sources"
        echo "Downloading source packages..."
        wget -r -np -nH -nc --cut-dirs=3 -L -R index.html* "$pkgurl" -P "$ffmpeg_sources"
        echo "Creating offline package..."
        # 编译程序
        cd ../
        PKG_CONFIG_PATH=$install_dir/ffmpeg_build/lib/pkgconfig/ make  
        PKG_CONFIG_PATH=$install_dir/ffmpeg_build/lib/pkgconfig/ make install
        cd -
        # 打包
        tar -Pczvf "$pkg_name.tar.gz" "$ffmpeg_sources/" "$install_dir/fverify"
        cat ./install.sh "$pkg_name.tar.gz" > "$pkg_name.bin"
        chmod 775 "$pkg_name.bin"
        rm -f "$pkg_name.tar.gz"
        echo "Offline package created at: $pkg_name.bin"
        ;;
    
    "online-install")
        echo "Starting online installation..."
        mkdir -p "$ffmpeg_sources"
        echo "Downloading packages from remote source..."
        wget -r -np -nH -nc --cut-dirs=3 -L -R index.html* "$pkgurl" -P "$ffmpeg_sources"
        install_dependencies
        ;;
    
    "offline-install")
        echo "Starting offline installation..."
        sed -n -e '1,/^exit 0$/!p' $0 > "$pkg_name.tar.gz" 2>/dev/null
        tar -Pzxvf "$pkg_name.tar.gz"
        rm -f $pkg_name.tar.gz
        if [ ! -d "$ffmpeg_sources/" ]; then
            echo "Offline package not found."
            exit 1
        fi
        install_dependencies
        ;;
    
    *)
        echo "No valid option provided. Please use --package, --online-install, or --offline-install."
        exit 1
        ;;
esac

exit 0
