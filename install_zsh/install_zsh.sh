#!/usr/bin/env bash
set -e

echo "📦 安装基础依赖..."
if command -v apt &>/dev/null; then
    sudo apt update
    sudo apt install -y zsh git curl wget unzip fontconfig
elif command -v yum &>/dev/null; then
    sudo yum install -y epel-release || true
    sudo yum install -y zsh git curl wget unzip fontconfig
elif command -v dnf &>/dev/null; then
    sudo dnf install -y epel-release || true
    sudo dnf install -y zsh git curl wget unzip fontconfig
else
    echo "❌ 不支持的包管理器"
    exit 1
fi

# 确保 zsh 路径在 /etc/shells 中
ZSH_PATH="$(which zsh)"
if ! grep -qxF "$ZSH_PATH" /etc/shells; then
    echo "➕ 添加 $ZSH_PATH 到 /etc/shells"
    echo "$ZSH_PATH" | sudo tee -a /etc/shells > /dev/null
fi

echo "🔁 切换默认 shell 为 zsh"
chsh -s "$ZSH_PATH" || echo "⚠️ 请手动运行：chsh -s $ZSH_PATH"

echo "📥 安装 Oh My Zsh"
if [ ! -d "$HOME/.oh-my-zsh" ]; then
    export RUNZSH=no
    export CHSH=no
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
else
    echo "✅ 已安装 Oh My Zsh，跳过安装"
fi

ZSHRC="$HOME/.zshrc"

echo "🎨 安装 powerlevel10k 主题"
THEME_DIR="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k"
if [ ! -d "$THEME_DIR" ]; then
    git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$THEME_DIR"
fi
sed -i 's/^ZSH_THEME=.*/ZSH_THEME="powerlevel10k\/powerlevel10k"/' "$ZSHRC"

echo "🔌 安装插件：zsh-autosuggestions、syntax-highlighting、z"
PLUGIN_DIR="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins"
[[ ! -d "$PLUGIN_DIR/zsh-autosuggestions" ]] && git clone https://github.com/zsh-users/zsh-autosuggestions "$PLUGIN_DIR/zsh-autosuggestions"
[[ ! -d "$PLUGIN_DIR/zsh-syntax-highlighting" ]] && git clone https://github.com/zsh-users/zsh-syntax-highlighting "$PLUGIN_DIR/zsh-syntax-highlighting"
[[ ! -d "$PLUGIN_DIR/z" ]] && git clone https://github.com/agkozak/z "$PLUGIN_DIR/z"

# 修改插件列表
if grep -q "^plugins=" "$ZSHRC"; then
    sed -i '/^plugins=/c\plugins=(git zsh-autosuggestions zsh-syntax-highlighting z)' "$ZSHRC"
else
    echo 'plugins=(git zsh-autosuggestions zsh-syntax-highlighting z)' >> "$ZSHRC"
fi

echo "🖋️ 添加 alias 和样式配置"
grep -qxF 'alias gs="git status"' "$ZSHRC" || echo 'alias gs="git status"' >> "$ZSHRC"
grep -qxF 'export TERM=xterm-256color' "$ZSHRC" || echo 'export TERM=xterm-256color' >> "$ZSHRC"
grep -qxF "ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=yellow'" "$ZSHRC" || echo "ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=yellow'" >> "$ZSHRC"

echo "🔤 安装 Meslo Nerd Font（p10k 推荐字体）"
FONT_DIR="$HOME/.local/share/fonts"
mkdir -p "$FONT_DIR"
cd "$FONT_DIR"

MESLO_URL_BASE="https://github.com/ryanoasis/nerd-fonts/raw/master/patched-fonts/Meslo/L/Regular/complete"
FILES=("MesloLGS%20NF%20Regular.ttf" "MesloLGS%20NF%20Bold.ttf" "MesloLGS%20NF%20Italic.ttf" "MesloLGS%20NF%20Bold%20Italic.ttf")

for file in "${FILES[@]}"; do
  curl -fLO "$MESLO_URL_BASE/$file"
done

fc-cache -fv

echo ""
echo "✅ 安装完成！请按以下步骤操作："
echo "👉 1. 重新打开终端"
echo "👉 2. 在终端中选择字体：MesloLGS NF"
echo "👉 3. 运行：source ~/.zshrc"
echo "👉 4. 然后执行：p10k configure"
echo ""

# 可选：立即进入 zsh（仅当前会话）
if command -v zsh &>/dev/null; then
    echo "🚀 正在启动 zsh..."
    exec zsh
fi
