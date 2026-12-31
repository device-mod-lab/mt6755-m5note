# MT6755 M5Note 服务器化工程

Android 7.0 老手机（MediaTek MT6755 / Helio P10）当 headless 服务器用：
砍掉 Android 框架，跑 Debian chroot。

仓库分三条**互相独立**的链路，别混：

| 目录 | 对应 | 说明 |
|---|---|---|
| `system/` | 正常系统（Magisk 模块，boot 后）| 日常开机起 chroot 服务 |
| `twrp/` | recovery（TWRP 钩子）| 进 recovery 起 chroot 服务 + 救援通道 |
| `mainline/` | 主线内核 7.3.1 | 内核移植（未刷入时设备跑原厂内核）|

## 目录

```
mt6755-m5note/
├── mainline/    主线内核 7.3.1 移植（config/dts/patches + MTK WiFi 驱动源码）
│                旧版 legacy-6.12/；CI 编译见 .github/workflows/build.yml
├── system/      正常系统 Magisk 模块（chroot-mount/network/services/adb-tcp/
│                static-ip/postboot-tune/chroot-netfix）+ supervisor 配置
├── twrp/        recovery 侧：hooks/（编号钩子脚本）、config/、
│                repack_twrp_hook.py（把 runner 注入 TWRP 镜像）、系列文档
├── release/     构建产物不入库，二进制走 GitHub Releases（见 release/README.md）
└── docs/项目总文档.md   完整背景、动机、里程碑
```

## 各链路入口

- 正常系统：`system/README.md`
- recovery/TWRP：`twrp/README.md`（含 5 篇系列文档）
- 主线内核：`mainline/README-改动记录.md`

## 约定

- 脚本/配置改动回写仓库（仓库为单一真实源）
- 二进制产物一律走 GitHub Release（`.gitignore` 忽略 `*.img` `*.tar.gz`）
