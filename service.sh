#!/system/bin/sh
# 默认开机自启：等待系统启动完成后开启无线 ADB（端口 5555）
while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 2
done
setprop service.adb.tcp.port 5555
stop adbd
start adbd
