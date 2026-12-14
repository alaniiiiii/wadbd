#!/system/bin/sh
# 公钥管理：模块内保存 + 系统授权导入 / 单个删除 / 重命名
MODDIR=${0%/*}
# 公钥备份存放在模块目录之外：模块升级会整体替换模块目录，放在里面会被清空
PERSIST_DIR=/data/adb/wadbd
PRE="$PERSIST_DIR/adb_keys.preload"
LEGACY="$MODDIR/adb_keys.preload"
SYS=/data/misc/adb/adb_keys

mkdir -p "$PERSIST_DIR" 2>/dev/null
# 兼容旧版本留在模块目录内的备份
if [ ! -f "$PRE" ] && [ -f "$LEGACY" ]; then
    cp -f "$LEGACY" "$PRE" 2>/dev/null
fi

ensure_sys() {
    mkdir -p /data/misc/adb
    touch "$SYS"
    chown 1000:2000 /data/misc/adb "$SYS" 2>/dev/null
    chmod 2750 /data/misc/adb 2>/dev/null
    chmod 640 "$SYS" 2>/dev/null
}

fp_of() {
    printf '%s' "$1" | sha256sum | cut -c1-8
}

name_of() {
    k=${1%% *}
    n=${1#"$k"}
    n=${n# }
    [ -z "$n" ] && n="未命名"
    echo "$n"
}

list_section() {
    [ -f "$1" ] || return 0
    while IFS= read -r line || [ -n "$line" ]; do
        [ -z "$line" ] && continue
        echo "$(fp_of "${line%% *}")|$(name_of "$line")"
    done < "$1"
}

del_from() {
    f=$1; target=$2
    [ -f "$f" ] || return 0
    tmp="$f.tmp.$$"
    : > "$tmp"
    while IFS= read -r line || [ -n "$line" ]; do
        [ -z "$line" ] && continue
        [ "$(fp_of "${line%% *}")" = "$target" ] || echo "$line" >> "$tmp"
    done < "$f"
    cat "$tmp" > "$f"
    rm -f "$tmp"
}

rename_in() {
    f=$1; target=$2; newname=$3
    [ -f "$f" ] || return 0
    tmp="$f.tmp.$$"
    : > "$tmp"
    while IFS= read -r line || [ -n "$line" ]; do
        [ -z "$line" ] && continue
        if [ "$(fp_of "${line%% *}")" = "$target" ]; then
            echo "$(printf '%s' "${line%% *}") $newname" >> "$tmp"
        else
            echo "$line" >> "$tmp"
        fi
    done < "$f"
    cat "$tmp" > "$f"
    rm -f "$tmp"
}

dedupe_file() {
    f=$1
    [ -f "$f" ] || return 0
    tmp="$f.tmp.$$"
    : > "$tmp"
    while IFS= read -r line || [ -n "$line" ]; do
        [ -z "$line" ] && continue
        kk=${line%% *}
        grep -qF "$kk " "$tmp" 2>/dev/null && continue
        echo "$line" >> "$tmp"
    done < "$f"
    cat "$tmp" > "$f"
    rm -f "$tmp"
}

case "$1" in
    apply)
        ensure_sys
        if [ -s "$PRE" ]; then
            while IFS= read -r k || [ -n "$k" ]; do
                [ -z "$k" ] && continue
                kk=${k%% *}
                grep -qF "$kk " "$SYS" 2>/dev/null || echo "$k" >> "$SYS"
            done < "$PRE"
        fi
        dedupe_file "$SYS"
        dedupe_file "$PRE"
        echo "已应用到系统授权名单"
        ;;
    list)
        echo "PRELOAD=$(grep -c . "$PRE" 2>/dev/null || echo 0)"
        echo "SYSTEM=$(grep -c . "$SYS" 2>/dev/null || echo 0)"
        echo "--PRELOAD--"
        list_section "$PRE"
        echo "--SYSTEM--"
        list_section "$SYS"
        ;;
    del)
        [ -z "$2" ] && { echo "缺少指纹"; exit 1; }
        case "$3" in
            system) del_from "$SYS" "$2" ;;
            module) del_from "$PRE" "$2" ;;
            *) del_from "$PRE" "$2"; del_from "$SYS" "$2" ;;
        esac
        echo "已删除 $2"
        ;;
    rename)
        [ -z "$2" ] || [ -z "$3" ] && { echo "参数不足"; exit 1; }
        rename_in "$PRE" "$2" "$3"
        rename_in "$SYS" "$2" "$3"
        echo "已重命名为 $3"
        ;;
    pull)
        ensure_sys
        if [ -f "$SYS" ]; then
            while IFS= read -r line || [ -n "$line" ]; do
                [ -z "$line" ] && continue
                kk=${line%% *}
                if [ -s "$PRE" ] && grep -qF "$kk " "$PRE" 2>/dev/null; then
                    continue
                fi
                [ -n "$(tail -c 1 "$PRE" 2>/dev/null)" ] && echo >> "$PRE"
                echo "$line" >> "$PRE"
            done < "$SYS"
        fi
        echo "已从系统导入到模块"
        ;;
    clear)
        : > "$PRE"
        echo "已清空模块内公钥"
        ;;
    *)
        echo "用法: keytool.sh apply|list|del <指纹> [module|system]|rename <指纹> <名称>|pull|clear"
        exit 1
        ;;
esac
