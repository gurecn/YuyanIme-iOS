# 语燕输入法 · iOS

语燕输入法，取“雨燕”灵巧、敏捷之意，坚持“纯净、安全、轻快”，只为输入而存在。产品无广告、无冗余功能，基于 [Rime 引擎](https://github.com/rime/librime) 构建，完全离线运行，安装后按引导启用即可使用。支持九宫格、全键、双拼等输入方式，内置共享词库，提供候选联想、常用语、剪贴板历史与三档无痕模式；各端具体支持的输入方式与功能以本文功能说明及官网为准。

语燕输入法坚持最小必要权限原则：不申请网络、存储、位置、辅助功能等权限，仅使用输入法工作所需的系统能力，具体以各端隐私政策为准。输入过程不发起网络请求，不采集、不上传任何输入内容；用户词频等数据仅保存在本机，敏感场景可开启无痕模式。只为输入而存在，更纯净、更安全、更高效。

- 官网与完整介绍：<https://www.emzz.cn/>
- 隐私政策：<https://www.emzz.cn/privacypolicy.html>（仓库内镜像：[privacypolicy.md](./privacypolicy.md)）


## 三端一览

三端各自成仓，共用同一套 Rime 引擎与词库，均为 **clone 即可构建**：

| 平台 | Bundle ID | 形态 | 仓库 |
|---|---|---|---|
| Android | `com.yuyan.pinyin` | 输入法服务 | [gurecn/YuyanIme-android](https://github.com/gurecn/YuyanIme-android) |
| iOS | `com.yuyan.pinyin` + `com.yuyan.pinyin.keyboard` | 主应用 + 键盘扩展 | [gurecn/YuyanIme-iOS](https://github.com/gurecn/YuyanIme-iOS)（本仓库） |
| HarmonyOS | `com.yuyan.pinyin.hm` | 输入法定制扩展 | [gurecn/YuyanIme-ohos](https://github.com/gurecn/YuyanIme-ohos) |

## 安装

App Store：<https://apps.apple.com/cn/app/%E8%AF%AD%E7%87%95%E8%BE%93%E5%85%A5%E6%B3%95/id6839591875>

自行构建装到真机/模拟器后：设置 → 通用 → 键盘 → 添加新键盘 → 选择「语燕输入法」，再到该键盘条目里打开**允许完全访问**——剪贴板历史等功能依赖这一开关。

## iOS 端实现范围

已落地：
全键盘拼音、九宫格拼音、英文与符号键盘；
双拼（小鹤、自然码、智能ABC、微软、搜狗、紫光）、笔画、乱序17；
候选联想与用户词频调频；
常用语；
剪贴板历史（需「允许完全访问」）；
无痕模式三档（正常 / 隐私 / 无痕）；
多套键盘布局、按键音效、候选字号设置。

相比另外两端**尚未提供**：
手写识别。

三端功能差异的逐项对照见官网。

## 目录结构

```
YuyanIme-iOS/
├── YYIKeyboard/          主 App（AppDelegate、设置、引导、关于、Settings.bundle）
├── Keyboard/             键盘扩展（YYIKeyboardViewController、输入视图、候选与面板）
├── Common/               App 与扩展共用代码（本地存储、通用分类、隐私）
├── YYIIME/               引擎封装层，本地 Pod
│   ├── Classes/              YYIRime / YYIChineseT9Engine 及上下文模型
│   └── Assets/RimeResource/  build/*.bin 词库产物 + opencc/ 映射
├── librime/              引擎预编译产物，本地 Pod
│   ├── librime.xcframework   iphoneos-arm64 + iphonesimulator-arm64/x86_64
│   └── include/              随产物发布的头文件
├── ShareResources/       共用资源
└── YYIKeyboard.xcworkspace
```

Xcode 工程两个 target：`YYIKeyboard`（App）与 `Keyboard`（`.appex`）。**引擎只链进键盘扩展**，App 侧不链接 librime（见 `Podfile`）。词库与引擎产物都在仓库里，不需要先自行编译引擎。

## 依赖

| 名称 | 版本 | 引入方式 | 用途 |
|---|---|---|---|
| librime | 1.11.2 | 仓内本地 Pod | 输入法引擎 |
| YYIIME | 1.1 | 仓内本地 Pod | 引擎封装 + 词库资源 |
| libsqlite3 | 系统库 | 系统链接 | 剪贴板历史存储 |
| MJExtension | 3.4.2 | CocoaPods | JSON 与模型互转 |

`librime` 与 `YYIIME` 用 `:path =>` 引用仓内目录，不走远端 spec 源。词库不进 Pod 仓库，由 `YYIIME.podspec` 的 `resources` 把 `Assets/RimeResource`、`Assets/UserData` 拷进 `Keyboard.appex`。

## 编译构建

需要 Xcode 16 及以上（兼容 Xcode 27）、CocoaPods 1.16.2，部署目标 iOS 15.0；真机调试需开发者账号且账号下已建好 App Group。

```sh
git clone git@github.com:gurecn/YuyanIme-iOS.git
cd YuyanIme-iOS
LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 pod install
```

打开 **`YYIKeyboard.xcworkspace`**（不是 `.xcodeproj`），选 `YYIKeyboard` scheme 运行。命令行构建模拟器包：

```sh
xcodebuild -workspace YYIKeyboard.xcworkspace -scheme YYIKeyboard \
  -sdk iphonesimulator -configuration Debug \
  -destination 'generic/platform=iOS Simulator' build CODE_SIGNING_ALLOWED=NO
```

## 易踩的坑

- **`BUILD SUCCEEDED` ≠ 键盘能加载。** 命令行构建跳过签名后，键盘扩展的 App Group entitlements 没进产物，模拟器里键盘不会出现。手动签回去：

  ```sh
  APP=~/Library/Developer/Xcode/DerivedData/<...>/Build/Products/Debug-iphonesimulator/YYIKeyboard.app
  codesign --force --sign - --entitlements Keyboard/Keyboard.entitlements "$APP/PlugIns/Keyboard.appex"
  codesign --force --sign - --entitlements YYIKeyboard/YYIKeyboard.entitlements "$APP"
  xcrun simctl install booted "$APP"
  ```

## 许可证与授权声明

本仓库源码依据 [BSD-3-Clause License](./LICENSE) **永久免费开源**，可自由使用、研究、修改、再分发（含闭源商业项目，无需公开你的源码），采用**双授权模式**；完整条款见 [Android 仓库 README 的同名章节](https://github.com/gurecn/YuyanIme-android#许可证与授权声明)。要点：

- `librime/` 下的**预编译产物不适用 BSD-3-Clause**，其中含对本仓库之外的闭源优化，并带运行时授权校验——**擅自更换 Bundle ID 会导致引擎初始化失败**。
- 需要用于自己的应用（更换包名、商用分发），请通过下面的联系方式获取商业授权版本。
- 本仓库包含来自 [librime](https://github.com/rime/librime) 的修改代码，其上游版权声明见 [NOTICE](./NOTICE)。

## 鸣谢

感谢以下优秀的开源社区贡献：

- [RIME](http://rime.im)
- [雾凇拼音](https://github.com/iDvel/rime-ice)
- [白霜拼音](https://github.com/gaboolic/rime-frost)

## 反馈与联系

遇到问题欢迎提 [issue](https://github.com/gurecn/YuyanIme-iOS/issues)、应用内反馈或邮件：<gurecn@163.com>。  
更多资源：<https://github.com/gurecn>
