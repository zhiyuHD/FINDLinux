#!/bin/bash

echo "Installing FINDLinux to /mnt/external..."

# 创建必要目录
mkdir -p /mnt/external/{bin,sbin,etc,lib,dev,proc,sys,tmp,root,home,usr/{bin,sbin,lib}}

# 复制二进制文件
echo "Copying binaries..."
cp /bin/* /mnt/external/bin/ 2>/dev/null || true
cp /sbin/* /mnt/external/sbin/ 2>/dev/null || true

# 复制必要的库（动态链接需要）
echo "Copying libraries..."
cp -a /lib/* /mnt/external/lib/ 2>/dev/null || true
cp -a /usr/lib/* /mnt/external/usr/lib/ 2>/dev/null || true

# 复制配置文件
echo "Copying configs..."
cp -a /etc/* /mnt/external/etc/ 2>/dev/null || true

# 复制启动文件
echo "Copying init files..."
cp /init /mnt/external/ 2>/dev/null || true
cp /init.sh /mnt/external/ 2>/dev/null || true
cp /linuxrc /mnt/external/ 2>/dev/null || true

# 创建设备节点（如果需要）
# mknod /mnt/external/dev/console c 5 1
# mknod /mnt/external/dev/null c 1 3

# 设置权限
chmod 755 /mnt/external/init 2>/dev/null || true
chmod 755 /mnt/external/init.sh 2>/dev/null || true

echo "Installation complete!"
ls -la /mnt/external/
