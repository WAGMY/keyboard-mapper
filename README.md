# Keyboard Mapper · 应用键盘映射

<img src="Resources/AppIcon.png" width="96" alt="Keyboard Mapper 图标">

从 Vorssaint 拆出的独立 macOS 后台应用，不显示 Dock 图标。仅在指定应用位于前台时应用映射；点击“后台运行”或关闭设置窗口后，映射继续生效，退出应用才会停止。

## 下载与安装

在 [Releases](https://github.com/WAGMY/keyboard-mapper/releases/latest) 下载 ZIP，将 `Keyboard Mapper.app` 拖入 `/Applications` 后打开。

- 系统要求：macOS 14 或更新版本。
- 当前提供的 `arm64` 安装包适用于 Apple Silicon（M 系列芯片）；Intel Mac 可从源码构建。
- 首次使用需在“系统设置 → 隐私与安全性 → 辅助功能”中授权 **Keyboard Mapper**，界面显示“已就绪”后生效。
- 如出现 Apple 验证提示，请按下方的[首次打开被 macOS 拦截](#首次打开被-macos-拦截)处理。

Release 同时提供 `SHA256SUMS`。将它与 ZIP 放在同一个目录，可校验下载文件是否完整：

```sh
shasum -a 256 -c SHA256SUMS
```

## 按应用配置映射

首次启动为两款应用内置 **Command → 左 Control、Control → 左 Command、Fn → 左 Control**：

| 应用 | 匹配标识 | 路径查找 |
| --- | --- | --- |
| Exceed TurboX Client | `com.OpenText.Exceed-TurboX-Client` | 当前用户的 `~/.etxc-webcache/`，自动发现客户端版本 |
| 七星阵云电脑 | `com.aliyun.wuying.viewer` | `/Applications/七星阵.app/Contents/Frameworks/QXZ Core Services.app/Contents/MacOS/stream_viewer.app` |

Exceed 的主目录来自 `FileManager.default.homeDirectoryForCurrentUser`，不保存固定用户名或版本。优先显示正在运行的客户端，否则选择缓存中版本最高的客户端。路径只用于显示和定位，实际映射按 bundle ID 匹配，软件移动、升级或尚未下载均不会改变规则。独立版对所有应用的 Control、Command 映射输出统一使用左键，未配置规则的实体键保持原样。

Fn 仅支持作为来源，不能作为输出。通过 key code 63 的修饰键事件识别实体 Fn，避免将方向键和 F1 等按键自带的功能键标记误认为 Fn。如果系统已将 Fn 设为 Command，收到的是 Command 事件，仍按 Command 规则转换。要直接使用 Fn 规则，请在 macOS 修饰键设置中恢复 Fn，并将「按下 🌐 键」设为「不执行任何操作」。应用不会替用户修改系统键盘设置。

可添加其他应用和多条按键映射，分别开关应用与规则。修改后自动保存；删掉的预设不会在重启后自动回来，可使用“补充内置应用”重新加入。

## 后台运行与自启

设置中可隐藏菜单栏图标，并启用开机自启（macOS 登录时启动）。图标隐藏后，可从应用程序目录或 Spotlight 再次打开 Keyboard Mapper 进入设置；工具栏提供“后台运行”和退出按钮。

登录自启时不显示设置窗口。应用未运行时，也可以通过下面的命令直接启动到后台：

```sh
open -a 'Keyboard Mapper' --args --background
```

自启使用 macOS 的登录项机制；系统要求批准时，界面会提供“登录项”设置入口。独立版不检查或修改 Vorssaint 的映射设置。

## 首次打开被 macOS 拦截

如果看到：

> Apple无法验证“Keyboard Mapper.app”是否包含可能危害Mac安全或泄漏隐私的恶意软件。

当前 Release 使用本地代码签名，**尚未使用 Apple Developer ID 签名，也未完成 Apple 公证**。从网络下载的应用会带有隔离标记，因此 macOS 可能显示这条提示。它表示 Apple 无法验证该构建，不能据此认定软件已被检测为恶意软件，也不能将本地签名当作 Apple 的安全背书。

### 推荐：通过系统设置允许打开

确认应用来自本项目 Releases、下载文件校验通过，并且你信任该来源后：

1. 将应用移到 `/Applications`，尝试打开一次。
2. 在提示中选择“完成”或取消，保留应用。
3. 打开“系统设置 → 隐私与安全性”，向下找到 Keyboard Mapper 被阻止的记录，点击“仍要打开”。
4. 按系统提示验证身份，再确认打开。应用打开后，另行授予辅助功能权限。

这是 Apple 提供的单个应用例外流程，参见 [Apple：在 Mac 上安全地打开 App](https://support.apple.com/zh-cn/102445)。如果没有看到“仍要打开”，可再次尝试启动应用，然后返回该设置页面。

### 可选：只清除本应用的下载隔离标记

仅在确认来源和校验结果后，可在终端执行：

```sh
xattr -r -d com.apple.quarantine "/Applications/Keyboard Mapper.app"
open "/Applications/Keyboard Mapper.app"
```

此命令仅针对 Keyboard Mapper，不会将应用变成 Apple 已公证的软件。不要把路径替换为整个 `/Applications` 或系统目录。

如果遇到 `xattr: [Errno 1] Operation not permitted`，即使加上 `sudo` 仍然失败，可能是执行命令的终端缺少“应用管理”权限：

1. 优先使用上面的“仍要打开”流程。
2. 如确实需要用终端修改应用，到“系统设置 → 隐私与安全性 → 应用管理”，为当前使用的终端（例如 Ghostty、Terminal 或 iTerm2）开启权限。
3. 完全退出并重新打开该终端，再执行上述命令。这里授权的是终端，而不是 Keyboard Mapper；`sudo` 不能代替这项隐私权限。

Keka 等解压工具可能在重新解压时再次给应用添加隔离标记；用重新解压的副本覆盖已处理的应用后，提示可能再次出现。上述处理不需要关闭 SIP 或全局 Gatekeeper。要使公开分发的构建通过 Apple 验证，需要维护者使用 Developer ID 签名并完成公证。

## 从源码构建

要求 macOS 14+ 和 Xcode Command Line Tools，默认编译当前机器架构的 Release 版本：

```sh
git clone https://github.com/WAGMY/keyboard-mapper.git
cd keyboard-mapper
./build.sh --test
./build.sh
```

构建脚本不依赖父目录或 Vorssaint 仓库，会生成 `build/Keyboard Mapper.app`、`build/KeyboardMapper-版本-架构.zip` 和 `build/SHA256SUMS`，并执行应用自检及压缩包校验。

本地构建会沿用已安装的 `Vorssaint Utils Signing` 身份以保持已有权限，没有该身份时使用临时签名。也可通过 `MAPPER_SIGNING_IDENTITY` 指定自己已配置的代码签名身份；稳定身份有助于保留更新前的辅助功能授权。本地签名不等于 Developer ID 公证发布，脚本不会自动上传应用进行公证。

## 维护

映射引擎、EventTap、SecureInputWatch、SessionActivity 和 15 种语言的映射文案位于 `Sources/Engine/`。其余源文件负责独立应用的生命周期、偏好设置、应用查找和界面。`Tests/MapperTests.swift` 覆盖预设迁移、不同用户名与版本的路径发现、Fn 识别、左侧修饰键输出及释放清理。

独立偏好设置域为 `com.vorssaint.keyboard-mapper`。需要备份时可使用 `defaults export com.vorssaint.keyboard-mapper keyboard-mapper.plist`；退出应用后用 `defaults import` 恢复。两条内置规则不携带机器特定的绝对路径；手动添加的主目录内应用保存为 `~/…`。

本项目基于 [Vorssaint](https://github.com/vorssaint/vorssaint-utils)，遵循 **GPL-3.0-or-later**。版权与来源说明见 [NOTICE.md](NOTICE.md)，完整许可证见 [LICENSE](LICENSE)。
