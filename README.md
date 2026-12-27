# ubports-moyu (墨羽输入法 Ubuntu Touch 版)

基于 SailfishOS [harbour-moyu](https://github.com/0312birdzhang/harbour-soumaoime) 移植到 Ubuntu Touch 24.04 (Noble / Lomiri / Maliit 2.3) 的 Rime 输入法。

## 架构组件

- **Rime 引擎与后端** (`librime/`):
  - 静态链接 `librime 1.13.1`、`LevelDB 1.23`、`OpenCC 1.1.9`、`Marisa 0.2.6`
  - 内置雾凇拼音词库、英文词库、五笔 86 词库、Twemoji 14.0.2
  - 共享库 `libmoyu-rime.so`、D-Bus 后端 `ubports-moyu-rime` 与 QML 模块 `xyz.birdzhang.moyu.ime`
- **独立 Maliit 键盘插件** (`maliit-plugin/`):
  - `/usr/lib/aarch64-linux-gnu/maliit/plugins/libubports-moyu-plugin.so`
  - `/usr/share/maliit/plugins/ubports-moyu/MoyuKeyboard.qml`
  - 支持拼音/五笔/九宫格/英文切换、联想候选、展开候选网格、符号面板、Emoji 面板、常用短语面板、数字面板，长按“中/英”键可切换方案或切回系统 Lomiri 键盘
- **设置与词典管理应用** (`app/`):
  - `/usr/bin/ubports-moyu`（QtQuick Controls 2 Suru 风格）
  - 支持一键启用墨羽输入法 / 切回系统键盘、输入方案与布局预设切换、键盘高度调节、常用短语与用户词典管理

## 启用与切换

安装 `.deb` 后，可在“墨羽输入法”应用中一键切换，或通过命令行修改 `~/.config/maliit.org/server.conf`：

```ini
[maliit]
onscreen\active=libubports-moyu-plugin.so:moyu
```

然后重启 Maliit 服务：

```bash
systemctl --user restart maliit-server.service
```
