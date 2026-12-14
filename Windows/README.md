# DotCursor for Windows 11

[应用版 ZIP](https://github.com/AshinaSan17/DotCursor/releases/download/v2.2.0-win.1/DotCursor-Windows11.zip) · [纯指针包 ZIP](https://github.com/AshinaSan17/DotCursor/releases/download/v2.2.0-win.1/DotCursor-Windows11-Cursors.zip) · [版本说明](https://github.com/AshinaSan17/DotCursor/releases/tag/v2.2.0-win.1) · [返回主页](../README.md)

![Windows 版默认的灵动系列与指针预览](../Docs/windows-en.png)

点击右上角的语言菜单即可选择「跟随系统」「简体中文」或「English」。选择会保存在 `%LOCALAPPDATA%\DotCursor\Language.txt`，切回跟随系统时会移除该偏好。压缩包内含中英文说明。

[English instructions](../Docs/English.md#windows-11-preview) · [App guide](AppGuide.en.txt) · [Standalone cursor guide](CursorGuide.en.txt)

## 选择安装方式

| 想做什么 | 选择 | 如何还原 |
| --- | --- | --- |
| 预览动画、切换系列或一次应用多种指针 | [应用版](AppGuide.txt) | 在 DotCursor 里按 **Ctrl+R** |
| 只用 Windows 的鼠标设置，逐个指定指针 | [纯指针包](CursorGuide.txt) | 在「鼠标属性」里选回原方案 |

**应用版**　把 ZIP 解压到本地目录，双击 `DotCursor.exe`。保留同目录的 `DotCursor.exe.config`。选「灵动」和「仅箭头」，再点「应用指针」。先试试点击和拖动，觉得合适再切换到「常用」或「全套」。预览时可以切换深浅背景、查看原尺寸或加浅色描边。第一次打开时会参考系统动画选项。如果想看动态效果，确认「关闭动画」没有勾选。

应用使用 [Windows 的 .NET Framework 4.8 运行环境](https://learn.microsoft.com/zh-cn/dotnet/framework/install/on-windows-and-server)，普通用户即可使用。程序没有代码签名。若系统提示无法运行，可选择纯指针包。可以在 PowerShell 中用 `Get-FileHash .\DotCursor-Windows11.zip -Algorithm SHA256` 核对文件，与同一版本的 [Windows-SHA256SUMS](https://github.com/AshinaSan17/DotCursor/releases/download/v2.2.0-win.1/Windows-SHA256SUMS) 比对。

**纯指针包**　解压到一个固定目录。按 **Win+R**，输入 `main.cpl`，在「指针」页先另存原方案。选「正常选择」→「浏览」→ `Arrows\breeze.ani` →「应用」。用 `breeze.cur` 可以换成静态版。其他状态可以从 `Roles` 或 `Gentle` 选择，两套里的云朵大小相同，后者动作更舒缓。旧版使用 `Small` 的用户请在替换文件前重新选择对应的新指针。具体文件名见压缩包里的「先读我.txt」。使用期间请保留解压目录。

## 恢复与卸载

应用版仅在点「应用指针」后修改当前用户的鼠标设置，退出程序后仍有效。原设置记录在 `%LOCALAPPDATA%\DotCursor\Before.xml`，生成的指针保存在同一目录下的 `Cursors` 文件夹。**先在应用里恢复，再删除文件**。恢复时只还原仍指向上次应用文件的项目，会保留你后来手动换过的指针。若程序被删，重新解压应用版后按 **Ctrl+R**。

如果备份已丢失，打开 `main.cpl` 的「指针」页，选回自己保存的方案或 Windows 默认方案。使用纯指针包手动设置的指针也从这里恢复。

## 尺寸与兼容性

每个文件内含 32、40、48、64、80、96 像素六种尺寸。下面从上到下是从 Windows 动画文件提取的六种分辨率，网页可能会缩放图片。

![浅色与深色背景上的白云和不同类型的指针](../Docs/windows-cursors.png)

Windows 版使用 [系统指针文件](https://learn.microsoft.com/en-us/windows/win32/menurc/about-cursors)。应用在改动前调用 [LoadCursorFromFileW](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-loadcursorfromfilew) 检查每个生成的文件，写入当前用户的设置后调用 [SystemParametersInfoW](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-systemparametersinfow) 重新加载。应用无需常驻，不添加开机启动项。更换 Windows 主题后可能需要再次应用。使用自定义指针的游戏或软件可能不会跟随系统方案。

预览版已在 [GitHub 托管的 Windows Server 2025 虚拟机](https://github.com/AshinaSan17/DotCursor/actions/workflows/windows.yml) 上测试。Windows 11 真机上的不同屏幕缩放比例、跨屏切换和动画观感仍待确认。

## 从源码构建与检查

使用 .NET 10 SDK，从仓库根目录运行。素材已包含在仓库内。

```powershell
dotnet build Windows/DotCursor.csproj -c Release
dotnet run --project Windows/Tests/Tests.csproj -c Release -- .build/Cursors
python Tests/check_translations.py
python Windows/Tools/verify.py .build/Cursors
python Windows/Tools/package.py .build/Cursors .build/packages
```

应用在 `Windows/bin/Release/net48/`。后两步使用 Python 3.9 及以上的标准库。测试项目会模拟写入中断、回滚和用户后续更改。导出的 45 个动态和 46 个静态文件会再经独立解析，检查帧时长、透明掩码和点击位置。

在 Windows 上关闭已打开的 DotCursor 后，可运行下面的本地检查。它只验证 WPF 界面、预览帧和系统指针加载，不应用指针。

```powershell
$p = Start-Process .\Windows\bin\Release\net48\DotCursor.exe -ArgumentList '--check' -Wait -PassThru
$p.ExitCode
```

返回 0 表示通过。完整的应用与恢复测试仅在临时 GitHub Windows 测试机上运行。手动选择 **Actions → Windows cursor checks → Run workflow** 即可重新测试。

修改共享的白云绘制代码后，在 Mac 上先运行 `./Scripts/build.sh`，再运行 `python3 Windows/Tools/prepare.py` 更新内嵌素材。
