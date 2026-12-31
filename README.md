# 魅蓝 Note5 (M5Note / MT6755) 服务器化工程

Android 7.0 老手机当 headless 服务器：砍掉 Android 框架，跑 Debian chroot。
三条独立链路，**互不相干**，别混。

## 三条链路（看设备现状先分清在跑哪条）

| 目录 | 对应 | 作用 | 入口文档 |
|---|---|---|---|
| `system/` | **正常系统**（Magisk 模块，boot 后）| 日常开机起 chroot 服务 | `system/README.md` |
| `twrp/` | **recovery**（TWRP 钩子）| 进 recovery 起 chroot 服务 + 救援通道 | `twrp/README.md` |
| `mainline/` | **主线内核 7.3.1**（未刷）| 未来换内核用，当前设备仍跑原厂 3.18.35 | `mainline/README-改动记录.md` |

## 各目录

```
mt6755-m5note/
├── mainline/          主线内核 7.3.1 移植（config/dts/patches + MTK WiFi 驱动源码）
│                      旧版在 legacy-6.12/；CI 编译见 .github/workflows/build.yml
├── system/            正常系统 Magisk 模块（chroot-mount/network/services/adb-tcp/
│                      static-ip/postboot-tune/chroot-netfix）+ supervisor 配置
├── twrp/              recovery 侧：hooks/（7 个 10-70 钩子）、config/twrp.conf、
│                      repack_twrp_hook.py（把 runner 注入 TWRP 镜像）、5 篇系列文档
├── release/           产物不入库，二进制走 GitHub Releases（见 release/README.md）
└── docs/项目总文档.md  完整背景、动机、里程碑
```

## 设备快速对照

- 设备：Meizu M5 Note（mt6755，arm64，Android 7.0，SSH `device`）
- **当前内核**：原厂 3.18.35（`/proc/version` 显示 flyme 2018）
- 正常开机 → `system/` 的 Magisk 模块跑
- 进 TWRP → `twrp/hooks/` 的 7 个脚本跑（`/data/local/tmp/twrp-hooks/`）
- 想验证 TWRP 链路 → 看 `/data/local/tmp/twrp-hook.log` 是否 `Supervisord up` 且无报错

## 约定

- 脚本/配置改完回写仓库（仓库为单一真实源），二进制一律走 GitHub Release
- `.gitignore` 已忽略 `*.img` `*.tar.gz` 和本地 service 定义/secrets
