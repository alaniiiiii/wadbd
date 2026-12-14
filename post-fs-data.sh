DIR="${0%/*}"
required_files="
module.prop
uninstall.sh
system/bin/wadbd
webroot/index.html
webroot/assets/github.png
webroot/assets/index.min.css
webroot/assets/index.min.js
webroot/assets/telegram.png
"
for file in $required_files; do
    if [ ! -f "$DIR/$file" ]; then
        [ -f "$DIR/module.prop" ] && sed -i 's/^description=.*/description=Module is corrupted, please reinstall/' "$DIR/module.prop"
        touch "$DIR/disable"
        exit 1
    fi
done

for path in /data/adb/ksu/bin /data/adb/ap/bin; do
    if [ -d "$path" ] && [ ! -f "$path/wadbd" ] && [ -f "$DIR/system/bin/wadbd" ]; then
        cp "$DIR/system/bin/wadbd" "$path"
        chmod +x "$path/wadbd"
    fi
done

# 保存的授权公钥：开机时补入系统授权名单（已存在则跳过）
# 优先读持久目录，回退兼容旧版本留在模块目录内的备份
PRELOAD=/data/adb/wadbd/adb_keys.preload
[ -s "$PRELOAD" ] || PRELOAD="$DIR/adb_keys.preload"
if [ -s "$PRELOAD" ]; then
    mkdir -p /data/misc/adb
    touch /data/misc/adb/adb_keys
    chown 1000:2000 /data/misc/adb /data/misc/adb/adb_keys 2>/dev/null
    chmod 2750 /data/misc/adb 2>/dev/null
    chmod 640 /data/misc/adb/adb_keys 2>/dev/null
    while IFS= read -r k || [ -n "$k" ]; do
        [ -z "$k" ] && continue
        kk=${k%% *}
        grep -qF "$kk " /data/misc/adb/adb_keys 2>/dev/null || echo "$k" >> /data/misc/adb/adb_keys
    done < "$PRELOAD"
fi
