# This file is part of WADBD
# https://github.com/rhythmcache
ui_print "- 正在检查 USB 调试状态..."
if getprop persist.sys.usb.config | grep -q "adb"; then
    ui_print "- USB 调试已开启。"
else
    ui_print "- USB 调试未开启。"
    ui_print "- 警告：需要开启 USB 调试，模块才能正常工作。"
fi
[ ! -z "$MMRL" ] && ui_print "- 正在通过 MMRL 安装"
if [ "$APATCH" ]; then
    ui_print "- APatch：$APATCH_VER │ $APATCH_VER_CODE"
    bin_dir="/data/adb/ap/bin"
    # KSU/APatch 的模块卡片自带 WebUI 按钮，action.sh 只会多出一个重复的执行按钮
    rm -f "$MODPATH/action.sh"
    [ -f "$bin_dir/wadbd" ] && rm -f "$bin_dir/wadbd"
elif [ "$KSU" ]; then
    ui_print "- KSU：$KSU_KERNEL_VER_CODE │ $KSU_VER_CODE"
    bin_dir="/data/adb/ksu/bin"
    rm -f "$MODPATH/action.sh"
    [ -f "$bin_dir/wadbd" ] && rm -f "$bin_dir/wadbd"
elif [ "$MAGISK_VER_CODE" ]; then
    ui_print "- Magisk：$MAGISK_VER │ $MAGISK_VER_CODE"
else
    ui_print "- ！不支持在 Recovery 中安装。"
    abort
fi
if [ "$bin_dir" ] && [ -d "$bin_dir" ]; then
    cp -f "$MODPATH/system/bin/wadbd" "$bin_dir/wadbd"
    chmod 755 "$bin_dir/wadbd"
    touch "$MODPATH/skip_mount"
fi
ui_print "- 厂商：$(getprop ro.product.manufacturer)"
ui_print "- 型号：$(getprop ro.product.model)"
ui_print "- 安卓版本：$(getprop ro.build.version.release)"
ui_print "- 安全补丁：$(getprop ro.build.version.security_patch)"
ui_print "- 正在检查安装环境..."
set_perm_recursive "$MODPATH/system" 0 0 0755 0755
chmod 755 "$MODPATH/service.sh" 2>/dev/null
chmod 755 "$MODPATH/keytool.sh" 2>/dev/null

# 迁移旧版本存放在模块目录内的公钥备份：模块升级会整体替换模块目录
PERSIST_DIR=/data/adb/wadbd
mkdir -p "$PERSIST_DIR"
if [ -f "/data/adb/modules/wadbd/adb_keys.preload" ] && [ ! -f "$PERSIST_DIR/adb_keys.preload" ]; then
    cp -f "/data/adb/modules/wadbd/adb_keys.preload" "$PERSIST_DIR/adb_keys.preload"
    ui_print "- 已迁移公钥备份到 $PERSIST_DIR"
fi
ui_print "- 安装完成！"
