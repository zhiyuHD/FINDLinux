CC      = gcc
AS      = as
LD      = ld
STRIP   = strip

SLUA_DIR        = ./slua-project
BUSYBOX_DIR     = ./busybox-project
BASH_DIR        = ./bash-5.2
KERNEL_DIR      = ..

# 下载依赖的目录
DEPS_DIR        = ./deps
ALPINE_MIRROR   = https://dl-cdn.alpinelinux.org/alpine/v3.19/main/x86_64

CFLAGS  = -Wall -Wextra -O2 -fno-stack-protector -nostdlib -nostartfiles
LDFLAGS = -static -z noexecstack

OLD_SHELL       = init.old
OLD_SHELL_OBJS  = shell.o sys.o
SLUA            = slua
BUSYBOX         = busybox
BASH            = bash
NEOFETCH        = neofetch
INSTALL         = install.sh

all: deploy

$(OLD_SHELL): $(OLD_SHELL_OBJS)
	$(LD) $(LDFLAGS) -o $@ $^
	$(STRIP) $@
	@echo "$(OLD_SHELL) ($$(ls -lh $@ | awk '{print $$5}'))"

shell.o: shell.c
	$(CC) $(CFLAGS) -c -o $@ $<

sys.o: sys.S
	$(AS) -o $@ $<

$(SLUA):
	@if [ ! -f "$(SLUA_DIR)/slua" ]; then \
		$(MAKE) -C $(SLUA_DIR); \
	fi
	cp $(SLUA_DIR)/slua ./$(SLUA)
	$(STRIP) ./$(SLUA) 2>/dev/null || true
	@echo "slua ($$(ls -lh $@ | awk '{print $$5}'))"

$(BUSYBOX):
	@if [ ! -f "$(BUSYBOX_DIR)/busybox" ]; then \
		echo "找不到 $(BUSYBOX_DIR)/busybox"; \
		exit 1; \
	fi
	cp $(BUSYBOX_DIR)/busybox ./$(BUSYBOX)
	@echo "busybox ($$(ls -lh $@ | awk '{print $$5}'))"

$(BASH):
	@if [ -f "./$(BASH)" ]; then \
		echo "在当前目录找到bash"; \
	elif [ -f "$(BASH_DIR)/bash" ]; then \
		echo "在$(BASH_DIR)找到bash，复制过来"; \
		cp $(BASH_DIR)/bash ./$(BASH); \
	else \
		echo "找不到bash"; \
		echo "请选择以下方式之一："; \
		echo "1. 在当前目录放一个静态bash (cp /path/to/bash ./)"; \
		echo "2. 编译静态bash: cd $(BASH_DIR) && ./configure --enable-static-link && make"; \
		echo "3. 使用系统bash但确保是静态的 (file /bin/bash)"; \
		echo "4. 运行 'make download-deps' 自动下载静态bash"; \
		exit 1; \
	fi
	@if file ./$(BASH) | grep -q "dynamically linked"; then \
		echo "警告：bash可能是动态链接的，initramfs可能无法运行"; \
		echo "建议编译静态版本: cd $(BASH_DIR) && make clean && ./configure --enable-static-link && make"; \
	else \
		echo "真bash ($$(ls -lh $@ | awk '{print $$5}')) - 静态链接"; \
	fi

$(NEOFETCH):
	@if [ ! -f "./$(NEOFETCH)" ]; then \
		echo "下载 neofetch..."; \
		curl -L -o $(NEOFETCH) https://github.com/dylanaraps/neofetch/raw/master/neofetch  ; \
		chmod +x $(NEOFETCH); \
	fi
	@echo "neofetch ($$(ls -lh $@ | awk '{print $$5}'))"

# 自动下载所有依赖
download-deps: download-bash download-busybox download-neofetch
	@echo "========================================"
	@echo "[OK] 所有依赖下载完成！"
	@echo "========================================"
	@ls -lh $(BASH) $(BUSYBOX) $(NEOFETCH) 2>/dev/null || true

# 下载静态链接的 bash (从 Alpine Linux 获取)
download-bash:
	@echo "========================================"
	@echo "[INFO] 正在下载静态 bash..."
	@mkdir -p $(DEPS_DIR)
	@if [ ! -f "./$(BASH)" ]; then \
		echo "下载 Alpine bash 静态二进制..."; \
		curl -L -o $(DEPS_DIR)/bash.apk $(ALPINE_MIRROR)/bash-5.2.21-r0.apk 2>/dev/null || \
		curl -L -o $(DEPS_DIR)/bash.apk $(ALPINE_MIRROR)/bash-5.2.15-r0.apk 2>/dev/null || \
		curl -L -o $(DEPS_DIR)/bash.apk $(ALPINE_MIRROR)/bash-5.2.12-r0.apk 2>/dev/null; \
		if [ -f "$(DEPS_DIR)/bash.apk" ]; then \
			cd $(DEPS_DIR) && tar -xzf bash.apk 2>/dev/null && \
			if [ -f "bin/bash" ]; then \
				cp bin/bash ../$(BASH); \
				chmod +x ../$(BASH); \
				echo "[OK] bash 下载完成"; \
			else \
				echo "[ERROR] 无法从 apk 包中提取 bash"; \
				exit 1; \
			fi; \
		else \
			echo "[WARN] 无法从 Alpine 下载，尝试备用方案..."; \
			echo "请手动编译: cd $(BASH_DIR) && ./configure --enable-static-link && make"; \
			exit 1; \
		fi; \
	else \
		echo "[OK] bash 已存在，跳过下载"; \
	fi
	@file ./$(BASH) | grep -q "statically linked" && echo "[OK] 确认是静态链接" || echo "[WARN] 可能不是静态链接"

# 下载静态链接的 busybox (从 Alpine 获取)
download-busybox:
	@echo "========================================"
	@echo "[INFO] 正在下载静态 busybox..."
	@mkdir -p $(DEPS_DIR)
	@if [ ! -f "./$(BUSYBOX)" ]; then \
		echo "下载 Alpine busybox 静态二进制..."; \
		curl -L -o $(DEPS_DIR)/busybox.apk $(ALPINE_MIRROR)/busybox-1.36.1-r15.apk 2>/dev/null || \
		curl -L -o $(DEPS_DIR)/busybox.apk $(ALPINE_MIRROR)/busybox-1.36.1-r5.apk 2>/dev/null || \
		curl -L -o $(DEPS_DIR)/busybox.apk $(ALPINE_MIRROR)/busybox-1.36.1-r0.apk 2>/dev/null; \
		if [ -f "$(DEPS_DIR)/busybox.apk" ]; then \
			cd $(DEPS_DIR) && tar -xzf busybox.apk 2>/dev/null && \
			if [ -f "bin/busybox" ]; then \
				cp bin/busybox ../$(BUSYBOX); \
				chmod +x ../$(BUSYBOX); \
				echo "[OK] busybox 下载完成"; \
			else \
				echo "[ERROR] 无法从 apk 包中提取 busybox"; \
				exit 1; \
			fi; \
		else \
			echo "[WARN] 无法从 Alpine 下载 busybox"; \
			echo "备用方案: git clone https://github.com/SahrulGunawan-ID/busybox-static-binaries"; \
			exit 1; \
		fi; \
	else \
		echo "[OK] busybox 已存在，跳过下载"; \
	fi

# 下载 neofetch
download-neofetch:
	@echo "========================================"
	@echo "[INFO] 正在下载 neofetch..."
	@if [ ! -f "./$(NEOFETCH)" ]; then \
		curl -L -o $(NEOFETCH) https://github.com/dylanaraps/neofetch/raw/master/neofetch; \
		chmod +x $(NEOFETCH); \
		echo "[OK] neofetch 下载完成"; \
	else \
		echo "[OK] neofetch 已存在，跳过下载"; \
	fi

# 下载 slua (如果项目存在)
download-slua:
	@echo "========================================"
	@echo "[INFO] 检查 slua..."
	@if [ -d "$(SLUA_DIR)" ]; then \
		if [ ! -f "$(SLUA_DIR)/slua" ]; then \
			echo "编译 slua..."; \
			$(MAKE) -C $(SLUA_DIR) || echo "[WARN] slua 编译失败，请检查 $(SLUA_DIR)"; \
		else \
			echo "[OK] slua 已存在"; \
		fi; \
	else \
		echo "[WARN] 未找到 $(SLUA_DIR) 目录，跳过 slua"; \
	fi

# 清理下载的依赖
clean-deps:
	rm -rf $(DEPS_DIR)
	rm -f $(BASH) $(BUSYBOX) $(NEOFETCH)
	@echo "[OK] 已清理下载的依赖"

# 生成 init 脚本（挂载外部硬盘，不处理 ISO）
init.sh: Makefile
	@echo '#!/bin/sh' > $@
	@echo '# FINDLinux init - 自动挂载外部硬盘' >> $@
	@echo '' >> $@
	@echo 'echo "[INIT] Starting FINDLinux..."' >> $@
	@echo '' >> $@
	@echo '# 挂载虚拟文件系统' >> $@
	@echo 'mount -t proc none /proc 2>/dev/null || echo "[WARN] Failed to mount proc"' >> $@
	@echo 'mount -t sysfs none /sys 2>/dev/null || echo "[WARN] Failed to mount sys"' >> $@
	@echo 'mount -t devtmpfs none /dev 2>/dev/null || echo "[WARN] Failed to mount devtmpfs"' >> $@
	@echo '' >> $@
	@echo '# 等待内核识别块设备' >> $@
	@echo 'echo "[INIT] Waiting for block devices..."' >> $@
	@echo 'sleep 1' >> $@
	@echo '' >> $@
	@echo '# 创建设备节点（如果 devtmpfs 失败）' >> $@
	@echo 'if [ ! -c /dev/null ]; then' >> $@
	@echo '    echo "[INIT] Creating basic device nodes..."' >> $@
	@echo '    mknod /dev/null c 1 3 2>/dev/null || true' >> $@
	@echo '    mknod /dev/zero c 1 5 2>/dev/null || true' >> $@
	@echo '    mknod /dev/random c 1 8 2>/dev/null || true' >> $@
	@echo '    mknod /dev/urandom c 1 9 2>/dev/null || true' >> $@
	@echo '    mknod /dev/tty c 5 0 2>/dev/null || true' >> $@
	@echo '    mknod /dev/console c 5 1 2>/dev/null || true' >> $@
	@echo '    mknod /dev/sda b 8 0 2>/dev/null || true' >> $@
	@echo '    mknod /dev/sda1 b 8 1 2>/dev/null || true' >> $@
	@echo '    mknod /dev/sda2 b 8 2 2>/dev/null || true' >> $@
	@echo '    mknod /dev/sdb b 8 16 2>/dev/null || true' >> $@
	@echo '    mknod /dev/sdb1 b 8 17 2>/dev/null || true' >> $@
	@echo '    mknod /dev/hda b 3 0 2>/dev/null || true' >> $@
	@echo '    mknod /dev/hda1 b 3 1 2>/dev/null || true' >> $@
	@echo 'fi' >> $@
	@echo '' >> $@
	@echo '# 显示检测到的设备' >> $@
	@echo 'echo "[INIT] Detected block devices:"' >> $@
	@echo 'ls -la /sys/block/ 2>/dev/null | grep -v "^total" | tail -n +2 || echo "  (none found)"' >> $@
	@echo 'ls /dev/[sh]d* 2>/dev/null | while read dev; do echo "  Found: $$dev"; done || true' >> $@
	@echo '' >> $@
	@echo '# 创建挂载点' >> $@
	@echo 'mkdir -p /mnt/external' >> $@
	@echo '' >> $@
	@echo '# 尝试挂载外部硬盘（按优先级）' >> $@
	@echo 'MOUNTED=0' >> $@
	@echo '' >> $@
	@echo '# 优先尝试 virtio-blk (vda), SCSI/SATA (sda), IDE (hda)' >> $@
	@echo 'for disk in vda sda sdb hda hdb; do' >> $@
	@echo '    [ -b /dev/$$disk ] || continue' >> $@
	@echo '    echo "[INIT] Checking /dev/$$disk..."' >> $@
	@echo '    ' >> $@
	@echo '    # 尝试直接挂载整个磁盘（无分区表的情况）' >> $@
	@echo '    mount -t ext4 /dev/$$disk /mnt/external 2>/dev/null && {' >> $@
	@echo '        echo "[OK] Mounted /dev/$$disk (ext4, whole disk)"' >> $@
	@echo '        MOUNTED=1' >> $@
	@echo '        break' >> $@
	@echo '    }' >> $@
	@echo '    mount -t vfat /dev/$$disk /mnt/external 2>/dev/null && {' >> $@
	@echo '        echo "[OK] Mounted /dev/$$disk (vfat, whole disk)"' >> $@
	@echo '        MOUNTED=1' >> $@
	@echo '        break' >> $@
	@echo '    }' >> $@
	@echo '    ' >> $@
	@echo '    # 尝试挂载第一个分区' >> $@
	@echo '    [ -b /dev/$${disk}1 ] && {' >> $@
	@echo '        mount -t ext4 /dev/$${disk}1 /mnt/external 2>/dev/null && {' >> $@
	@echo '            echo "[OK] Mounted /dev/$${disk}1 (ext4)"' >> $@
	@echo '            MOUNTED=1' >> $@
	@echo '            break' >> $@
	@echo '        }' >> $@
	@echo '        mount -t vfat /dev/$${disk}1 /mnt/external 2>/dev/null && {' >> $@
	@echo '            echo "[OK] Mounted /dev/$${disk}1 (vfat)"' >> $@
	@echo '            MOUNTED=1' >> $@
	@echo '            break' >> $@
	@echo '        }' >> $@
	@echo '        mount -t xfs /dev/$${disk}1 /mnt/external 2>/dev/null && {' >> $@
	@echo '            echo "[OK] Mounted /dev/$${disk}1 (xfs)"' >> $@
	@echo '            MOUNTED=1' >> $@
	@echo '            break' >> $@
	@echo '        }' >> $@
	@echo '    }' >> $@
	@echo 'done' >> $@
	@echo '' >> $@
	@echo '# 如果都没挂载成功，尝试遍历所有 /dev/ 下的块设备' >> $@
	@echo 'if [ $$MOUNTED -eq 0 ]; then' >> $@
	@echo '    echo "[INIT] Trying all block devices..."' >> $@
	@echo '    for dev in $$(ls /dev/ 2>/dev/null | grep -E "^[shv]d[a-z][0-9]*$$" || true); do' >> $@
	@echo '        [ -b /dev/$$dev ] || continue' >> $@
	@echo '        mount -t auto /dev/$$dev /mnt/external 2>/dev/null && {' >> $@
	@echo '            echo "[OK] Mounted /dev/$$dev (auto-detect)"' >> $@
	@echo '            MOUNTED=1' >> $@
	@echo '            break' >> $@
	@echo '        }' >> $@
	@echo '    done' >> $@
	@echo 'fi' >> $@
	@echo '' >> $@
	@echo '# 显示结果' >> $@
	@echo 'echo ""' >> $@
	@echo 'if [ $$MOUNTED -eq 1 ]; then' >> $@
	@echo '    echo "========================================"' >> $@
	@echo '    echo "[OK] External disk mounted at /mnt/external"' >> $@
	@echo '    echo "Contents:"' >> $@
	@echo '    ls -la /mnt/external/ 2>/dev/null | head -20 || echo "  (empty or permission denied)"' >> $@
	@echo '    echo "========================================"' >> $@
	@echo 'else' >> $@
	@echo '    echo "[WARN] No external disk mounted"' >> $@
	@echo '    echo "Available block devices:"' >> $@
	@echo '    cat /proc/partitions 2>/dev/null || true' >> $@
	@echo 'fi' >> $@
	@echo '' >> $@
	@echo '# 显示系统信息' >> $@
	@echo 'echo ""' >> $@
	@echo '/bin/bash /bin/neofetch 2>/dev/null || echo "FINDLinux Ready"' >> $@
	@echo '' >> $@
	@echo '# 提示用户' >> $@
	@echo 'echo ""' >> $@
	@echo 'echo "Commands: slua, init.old, bash, busybox"' >> $@
	@echo 'if [ $$MOUNTED -eq 1 ]; then' >> $@
	@echo '    echo "Disk: /mnt/external (mounted)"' >> $@
	@echo '    echo "Actions:"' >> $@
	@echo '    echo "  cd /mnt/external     # 进入外部磁盘"' >> $@
	@echo '    echo "  chroot /mnt/external # 切换到磁盘环境"' >> $@
	@echo '    if [ -x /mnt/external/sbin/init ]; then' >> $@
	@echo '        echo "  switch_root /mnt/external /sbin/init  # 切换根文件系统"' >> $@
	@echo '    fi' >> $@
	@echo 'else' >> $@
	@echo '    echo "Disk: not mounted (check kernel has BLOCK/ATA/SCSI support)"' >> $@
	@echo 'fi' >> $@
	@echo 'echo ""' >> $@
	@echo '' >> $@
	@echo '# 启动 shell' >> $@
	@echo 'echo "[INIT] Starting interactive shell..."' >> $@
	@echo 'exec /bin/bash' >> $@
	@chmod +x $@

init.cpio: $(BUSYBOX) $(BASH) $(SLUA) $(OLD_SHELL) $(NEOFETCH) init.sh
	@rm -rf cpio_pack && mkdir -p cpio_pack/{bin,proc,sys,dev,tmp,mnt/external,etc,lib,lib64,root}

	# 复制核心工具
	cp $(BUSYBOX) cpio_pack/init
	cp $(BUSYBOX) cpio_pack/bin/busybox
	cp $(BASH) cpio_pack/bin/bash
	cp $(SLUA) cpio_pack/bin/
	cp $(OLD_SHELL) cpio_pack/bin/init.old
	cp $(NEOFETCH) cpio_pack/bin/
	cp init.sh cpio_pack/init.sh
	cp $(INSTALL) cpio_pack/$(INSTALL)
	cp autochroot.sh cpio_pack/autochroot.sh
	# 创建 busybox 链接
	cd cpio_pack/bin && \
		ln -sf bash sh && \
		ln -s busybox ls && \
		ln -s busybox cat && \
		ln -s busybox echo && \
		ln -s busybox printf && \
		ln -s busybox ps && \
		ln -s busybox grep && \
		ln -s busybox egrep && \
		ln -s busybox awk && \
		ln -s busybox sed && \
		ln -s busybox cut && \
		ln -s busybox uname && \
		ln -s busybox hostname && \
		ln -s busybox chmod && \
		ln -s busybox chown && \
		ln -s busybox wc && \
		ln -s busybox tr && \
		ln -s busybox head && \
		ln -s busybox tail && \
		ln -s busybox mount && \
		ln -s busybox umount && \
		ln -s busybox mkdir && \
		ln -s busybox rmdir && \
		ln -s busybox mknod && \
		ln -s busybox reboot && \
		ln -s busybox poweroff && \
		ln -s busybox halt && \
		ln -s busybox rm && \
		ln -s busybox cp && \
		ln -s busybox mv && \
		ln -s busybox ln && \
		ln -s busybox touch && \
		ln -s busybox switch_root && \
		ln -s busybox chroot && \
		ln -s busybox sleep && \
		ln -s busybox dmesg && \
		ln -s busybox find && \
		ln -s busybox blkid && \
		ln -s busybox fdisk && \
		ln -s busybox df && \
		ln -s busybox du && \
		ln -s busybox free && \
		ln -s busybox kill && \
		ln -s busybox killall && \
		ln -s busybox pidof && \
		ln -s busybox seq && \
		ln -s busybox stat && \
		ln -s busybox sync && \
		ln -s busybox test && \
		ln -s busybox [ && \
		ln -s busybox [[ && \
		ln -s busybox readlink && \
		ln -s busybox realpath && \
		ln -s busybox mkfs && \
		ln -s busybox mkfs.ext2 && \
		ln -s busybox mkfs.ext3 && \
		ln -s busybox mkfs.ext4 && \
		ln -s busybox mkfs.vfat && \
		ln -s busybox mkfs.msdos && \
		ln -s busybox mkfs.minix

	# 创建 /etc/os-release
	mkdir -p cpio_pack/etc
	echo 'NAME="FINDLinux"' > cpio_pack/etc/os-release
	echo 'ID=findlinux' >> cpio_pack/etc/os-release
	echo 'PRETTY_NAME="FINDLinux 0.3 (External Disk Support)"' >> cpio_pack/etc/os-release
	echo 'VERSION="0.3"' >> cpio_pack/etc/os-release
	echo 'SHELL="/bin/bash"' >> cpio_pack/etc/os-release
	echo 'HOME_URL="https://example.com "' >> cpio_pack/etc/os-release

	# 创建 inittab（备用）
	echo "::sysinit:/init.sh" > cpio_pack/etc/inittab
	echo "::respawn:-/bin/bash" >> cpio_pack/etc/inittab

	# 创建 init.d/rcS（备用）
	mkdir -p cpio_pack/etc/init.d
	echo '#!/bin/bash' > cpio_pack/etc/init.d/rcS
	echo 'exec /init.sh' >> cpio_pack/etc/init.d/rcS
	chmod +x cpio_pack/etc/init.d/rcS

	# 打包 cpio（init.sh 作为入口）
	cd cpio_pack && \
		echo './init.sh' | cpio -H newc -o > ../init.cpio 2>/dev/null && \
		find . | cpio -H newc -o >> ../init.cpio 2>/dev/null

	@echo "init.cpio 生成完成！"
	@ls -lh init.cpio

deploy: init.cpio
	cp init.cpio $(KERNEL_DIR)/
	@echo "已复制到 $(KERNEL_DIR)/init.cpio"

clean:
	rm -f $(OLD_SHELL) $(OLD_SHELL_OBJS) $(SLUA) $(BASH) init.cpio init.sh
	rm -rf cpio_pack
	@echo "清理完成（保留 neofetch 和源码）"

clean-all: clean
	rm -f $(NEOFETCH)
	rm -rf $(DEPS_DIR)
	@echo "全部清理"

clean-deps:
	rm -rf $(DEPS_DIR)
	rm -f $(BASH) $(BUSYBOX) $(NEOFETCH)
	@echo "[OK] 已清理下载的依赖"

ls-cpio: init.cpio
	@echo "=== CPIO 内容 ==="
	@cpio -it < init.cpio 2>/dev/null | sort || true
	@echo ""
	@echo "=== 关键文件 ==="
	@cpio -it < init.cpio 2>/dev/null | grep -E "^(init|init\.sh|bin/bash|bin/busybox|bin/slua)" || true

info:
	@echo "文件大小:"
	@ls -lh $(BASH) $(BUSYBOX) $(SLUA) $(OLD_SHELL) 2>/dev/null || true
	@echo ""
	@echo "initramfs 统计:"
	@cpio -it < init.cpio 2>/dev/null | wc -l || echo "0 files"

.PHONY: all deploy clean clean-all ls-cpio info download-deps download-bash download-busybox download-neofetch download-slua clean-deps
