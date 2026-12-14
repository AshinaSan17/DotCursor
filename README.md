<p align="center">
  <img src="Docs/icon.png" width="108" height="108" alt="DotCursor 白云指针图标">
</p>

<h1 align="center">DotCursor</h1>

<p align="center">让一朵会眨眼的小白云，陪在你的指针旁边。</p>
<p align="center">
  <strong><a href="https://github.com/AshinaSan17/DotCursor/releases/latest/download/DotCursor-macOS-arm64.dmg">下载 Mac 安装包 ↓</a></strong>
  &nbsp; · &nbsp;
  <strong><a href="https://github.com/AshinaSan17/DotCursor/releases/download/v2.2.0-win.1/DotCursor-Windows11.zip">Windows 11 预览版 ↓</a></strong>
  &nbsp; · &nbsp;
  <a href="https://github.com/AshinaSan17/DotCursor/releases/download/v2.2.0-win.1/DotCursor-Windows11-Cursors.zip">纯指针包 ↓</a>
  &nbsp; · &nbsp;
  <a href="Docs/English.md">English</a>
</p>
<p align="center">Apple 芯片 Mac（macOS 27.0 及以上）&nbsp;·&nbsp; Windows 11 &nbsp;·&nbsp; 简体中文 / English</p>

<p align="center">
  <img src="Docs/seasons.gif" width="680" alt="春芽、夏花、秋叶、初雪和四款互动白云的动画预览">
</p>

## 切换指针时，云朵保持同样大小

选择 **全套** 并点 **应用指针**。在文本框里，Dot 的眼睛从左往右扫过，换行时眨一下。移到窗口边缘，它会沿缩放方向轻摆。点预览里的任一图标，就能看到那种指针的动作和说明。动画按固定节奏循环，不读取文字、按键或屏幕内容。

已安装旧版的用户，请用新版再点一次 **应用指针**，让系统加载更新后的图像。应用自己绘制的指针可能不受系统主题影响。

## 语言 / Language

点击右上角的语言菜单，选择 **跟随系统、简体中文或 English**。立即生效，下次打开仍会记住。跟随系统时，中文系统显示简体中文，其他语言显示英文。切换语言会保留你当前选中的指针和动画设置。

**English** · Open the language menu in the top right and select **English**. See the [English guide](Docs/English.md) for downloads, installation and recovery.

## Windows 11 预览版

**[应用版](https://github.com/AshinaSan17/DotCursor/releases/download/v2.2.0-win.1/DotCursor-Windows11.zip)** 支持预览、切换和恢复。解压整个 ZIP，打开 `DotCursor.exe`，先试「灵动」和「仅箭头」，点 **应用指针**。退出后仍然生效。按 **Ctrl+R** 恢复原来的指针，确认恢复后再删除应用及 `%LOCALAPPDATA%\DotCursor`。

**[纯指针包](https://github.com/AshinaSan17/DotCursor/releases/download/v2.2.0-win.1/DotCursor-Windows11-Cursors.zip)** 无需运行程序。解压到固定目录，按 **Win+R** 输入 `main.cpl`，打开「指针」页。先另存原方案，再选「正常选择」→「浏览」→ `Arrows\breeze.ani` →「应用」。选回原方案即可恢复。

> [!NOTE]
> 应用版未签名。若 Windows 阻止运行，可以用纯指针包。已在 Windows Server 2025 上测试加载、切换和恢复，尚未在 Windows 11 真机上验证多屏缩放与动画观感。查看 [Windows 说明和构建步骤](Windows/README.md) 或 [版本说明与校验值](https://github.com/AshinaSan17/DotCursor/releases/tag/v2.2.0-win.1)。

## macOS 安装

1. 下载上方的 **DMG 安装包**。双击打开，把 **DotCursor** 拖到旁边的 **Applications（应用程序）**，再推出磁盘映像。
2. 从「应用程序」打开 DotCursor。选一朵云，点「原尺寸」看看它在你的屏幕上有多大。
3. 选择「仅箭头」「常用」或「全套」，点 **应用指针**。关掉窗口后效果仍在，重启或注销后需要重新应用。

> [!IMPORTANT]
> 当前版本采用本地临时签名（ad hoc），没有 Developer ID 签名或 Apple 公证。首次打开时 macOS 可能阻止运行。请先核对来源和下方校验值，再参阅 [Apple 的安全说明](https://support.apple.com/zh-cn/102445)。如系统提示文件已损坏或含有恶意软件，请停止安装。

<details>
<summary>如何核对下载的文件</summary>

从同一版 [Release](https://github.com/AshinaSan17/DotCursor/releases/latest) 下载 `SHA256SUMS` 和 `DotCursor-macOS-arm64.dmg`。如果两个文件都在「下载」文件夹中，在终端执行

```sh
cd ~/Downloads
shasum -a 256 -c SHA256SUMS
```

文件名后显示 `OK` 表示下载内容与该版本的校验值一致。校验值只能帮助核对文件完整性。

</details>

## 选一朵适合你的云

| 系列 | 四款造型 |
| --- | --- |
| 灵动 | 灵动、漫游、浅笑、静读 |
| 四季 | 春芽、夏花、秋叶、初雪 |
| 互动 | 张望、点头、眨一眼、贴贴 |
| 日常 | 云团、漂浮、眨眨眼、静静 |
| 表情 | 好奇、开心、害羞、打盹 |
| 玩耍 | 雀跃、轻跳、转圈、回弹 |

日常可以从「灵动」开始。阅读时试试「静读」，它每 4.16 秒才呼吸一轮。想保留系统的选字和绘图指针，选「常用」即可。勾选「关闭动画」可让所有已选指针保持静止。

<p align="center">
  <img src="Docs/pointers.gif" width="720" alt="灵动系列的四种动作和全套十二类指针">
</p>

| 应用范围 | 会替换的指针 |
| --- | --- |
| 仅箭头 | 普通箭头 |
| 常用 | 普通箭头、链接、禁止、后台加载、帮助 |
| 全套 | 常用五种，再加文本、十字、四向移动和四种缩放 |

## macOS 恢复与卸载

在 DotCursor 中按 **⌘R** 或点「恢复系统指针」。确认恢复后退出，再把应用移到废纸篓。如果应用已经移除，可以先保存工作，注销并重新登录。

应用会把当前会话的原始指针和选择保存在本机的 `~/Library/Application Support/DotCursor/Before.plist`。请在恢复前保留这个文件。应用无需常驻，也不会添加登录项。

DotCursor 使用 macOS 非公开的指针接口。已在 Apple 芯片、macOS 27.2.1 上测试。系统更新后接口可能变化，某些应用也有自己的指针。系统彩虹球保持原样。

## 在 Mac 上从源码构建

使用带 macOS 27 SDK 的 Xcode，在 Apple 芯片 Mac 上运行。构建脚本会根据 [绘制代码](Artwork/Render.swift) 和 [造型清单](Artwork/Choices.json) 生成图标、预览图和两种分辨率的指针。无需下载额外素材。

```sh
git clone https://github.com/AshinaSan17/DotCursor.git
cd DotCursor
./Scripts/build.sh
./Scripts/test.sh
open .build/DotCursor.app
```

要制作磁盘映像，运行 `./Scripts/package.sh`。生成的 DMG 和 SHA256SUMS 位于 `.build/`。测试脚本只检查构建产物，不修改桌面指针。

## 设计与参考

DotCursor 是独立的个人项目，白云外形灵感来自 Dot。动态指针的构思参考了 [grok-icon-study](https://github.com/blessonism/grok-icon-study)。macOS 指针接口的实现参考了 [Mousecape](https://github.com/alexzielenski/Mousecape) 和 [MaCursor](https://github.com/writronic/MaCursor)。
