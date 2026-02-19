# FINDLinux

FINDLinux 是一个极简的 Linux initramfs 环境，专为系统救援、磁盘诊断和 chroot 操作设计。它包含 BusyBox、Bash、自定义 Lua 解释器 (slua) 和 neofetch，能够自动检测并挂载外部存储设备。


# 使用

## 预备
首先，你需要克隆 Linux 仓库，在 Linux 仓库内克隆该仓库，cd 到该项目  

## 依赖
运行 make download-deps，下载部分依赖，由于slua没有预编译版本，请手动克隆 https://github.com/philanc/slua 并手动编译  

## 编译
最后运行 make 生产 cpio 并自动存放到上级目录  
在上级目录(Linux Kernel)内运行以下命令  

```bash
make isoimage FDARGS="initrd=./init.cpio" FDINITRD=./init.cpio
```

此刻生成的 ISO 可以在 QEMU 等虚拟机软件运行
