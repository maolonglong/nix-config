# Zig 与 ZLS 版本选择

2026-12-19 核对。建议在 [home/base/mise.nix](../home/base/mise.nix) 的 `programs.mise.globalConfig.tools` 中设置 `zig = "0.17";` 和 `zls = "0.17";`，让两者跟随同一系列的补丁更新。

| 渠道 | [Zig 官方下载索引](https://ziglang.org/download/index.json) | 配套 ZLS |
| --- | --- | --- |
| 稳定版 | `0.17.1`（2026-11-02） | [ZLS 0.17.1](https://github.com/zigtools/zls/releases/tag/0.17.1) 兼容 Zig `0.17.x` |
| master | `0.18.0-dev.1831+81d360e8c`（2026-12-17） | [ZLS 兼容性查询](https://releases.zigtools.org/v1/zls/select-version?zig_version=0.18.0-dev.1831%2B81d360e8c&compatibility=full) 返回 `0.18.0-dev.79+ceb8d3f6` |

[ZLS](https://github.com/zigtools/zls#build-from-source) 是社区维护的 Zig 语言服务器。升级 master 时应按 Zig 的完整版本号重新查询兼容的 ZLS。

## 本仓库可用的渠道

- 本机 `mise latest zig@0.17` 和 `mise latest zls@0.17` 均返回 `0.17.1`，后端分别为 `core:zig` 和 `aqua:zigtools/zls`。
- [flake.lock](../flake.lock#L171) 锁定的 nixpkgs（`5d2b81a7a3be3e2f832879028e4d60abbf58e9a0`）本地求值结果为 Zig `0.17.1`、ZLS `0.17.0`。
- Homebrew 的 [zig](https://formulae.brew.sh/formula/zig) 和 [zls](https://formulae.brew.sh/formula/zls) 均为 `0.17.1`，其中 `zls` 依赖 `zig`。

## 项目配置

在新项目根目录运行 `mise use --pin zig@0.17 zls@0.17`，将解析出的精确版本写入项目配置。已有项目优先遵循项目要求。[mise 内置的 Zig 后端](https://mise.jdx.dev/lang/zig.html) 会验证官方签名。它不会检查两个 `latest` 是否兼容。[ZLS 兼容指南](https://zigtools.org/zls/install/)要求稳定版的主、次版本一致，补丁版本可以不同。

若项目用 Nix 管理原生依赖和 CI，可将 Zig 和 ZLS 一起放入 `devShell`。需要指定日期的开发版时，可考虑 [zig-overlay](https://github.com/mitchellh/zig-overlay)。

## 何时另选版本管理器

经常在没有 mise 配置的 Zig 仓库之间切换时，[anyzig](https://github.com/marler8997/anyzig) 可以读取 `build.zig.zon`，优先使用 `.zig_version`，否则按 `.minimum_zig_version` 下载编译器。最低版本可能与项目 CI 实际使用的版本不同。

已有 mise，日常开发无需再装一套。若单独管理 Zig，[zigup](https://github.com/marler8997/zigup#usage) 可手动切换默认编译器或单次运行指定版本，作者仍提供支持，但已推荐 anyzig。[zvm](https://github.com/tristanisham/zvm#how-to-use-zvm) 还支持 `stable`、`master` 别名和 `0.17` 这样的版本简写，并验证 Zig 官方下载签名。
