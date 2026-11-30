#!/usr/bin/env bash

# 启用严格模式：遇到错误退出，未定义变量报错，管道中任何命令失败则整体失败
set -euo pipefail

# 配置
WALL_DIR="$HOME/Pictures/Wallpapers"
CACHE="$HOME/.cache/current_wallpaper"

# 确保缓存目录存在
mkdir -p "$(dirname "$CACHE")"

while true; do
    # 脚本开始前先等待随机秒
    RANDOM_DELAY=$(( 1800 + RANDOM % 1801 ))
    # 挂起等待
    sleep "$RANDOM_DELAY"

    # 获取当前壁纸路径
    CURRENT=""
    if [[ -f "$CACHE" ]]; then
        # 读取并去除可能的尾随换行符和空白
        CURRENT="$(<"$CACHE")"
        CURRENT="${CURRENT%$'\n'}"  # 去除末尾换行
        CURRENT="${CURRENT% }"      # 去除末尾空格
    fi

    # 检查壁纸目录是否存在
    if [[ ! -d "$WALL_DIR" ]]; then
        notify-send -u low -t 3000 "错误: 壁纸目录 '$WALL_DIR' 不存在" || true
        exit 1
    fi

    # 使用 find 获取所有图片文件，支持含空格/换行的文件名
    # -print0 输出 null 分隔，mapfile -d '' 读取 null 分隔
    mapfile -d '' -t ALL < <(find "$WALL_DIR" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" -o -iname "*.bmp" \) -print0 2>/dev/null)

    # 如果没有找到任何图片
    if [[ ${#ALL[@]} -eq 0 ]]; then
        # echo "No wallpaper images found in '$WALL_DIR'." >&2
        notify-send -u low -t 3000 "未找到任何图片在 '$WALL_DIR'" || true
        exit 1
    fi

    mapfile -d '' -t CANDIDATES < <(
        { printf '%s\0' "${ALL[@]}"; } | grep -z -vxF "$CURRENT" || true
    )

    # 如果过滤后为空（例如只有一张图片，且它就是当前壁纸），则重新使用全部图片
    if [[ ${#CANDIDATES[@]} -eq 0 ]]; then
        CANDIDATES=("${ALL[@]}")
    fi

    COUNT=${#CANDIDATES[@]}
    INDEX=$(( RANDOM % COUNT ))
    NEXT="${CANDIDATES[$INDEX]}"

    # 更新缓存
    echo -n "$NEXT" > "$CACHE"

    # 调用 awww 切换壁纸
    # 添加错误检查，确保命令执行成功
    if ! awww img "$NEXT" \
        --transition-type grow \
        --transition-duration 2.5; then
        notify-send -u low -t 3000 "错误: 更换壁纸失败" || true
        exit 1
    fi
done
