# 更新日志

本仓的变更记录，按 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/) 组织。
每次改动在 `[未发布]` 下记一行；发版时把该段改为版本号并写发布日期。跨端发布说明由维护者统一维护。

## [未发布]

### 新增

- 迁移至 UIScene（`34f5ed7`）
- 全量引入 Android VectorDrawable 转换的 125 个共享 SVG 图标（`ShareResources/AndroidIcons.xcassets`，接入主 App 与键盘扩展）（待提交）

### 变更

- 移除冗余依赖，优化项目代码（`4749c19`）
- 候选展开面板「返回」键与其它侧栏键统一：移除蓝色渐变背景，文字改用深色（待提交）
- 主 App 与键盘扩展的界面图标改用 Android 同名 SVG（经 `docs/scripts/android-vector-to-svg.mjs` 转换，iOS 端按 24pt 最长边归一化），并删除不再引用的旧 imageset；键盘选择面板的预览插图保持 iOS 原图（待提交）
- 剪贴板、常用语、键盘选择面板左上角「返回」统一回到输入键盘，不再退回设置面板；剪贴板编辑态的返回仍先退出编辑（待提交）

### 修复

- 修复乱序 17 键单键候选词失败（`3fb4348`）
- 修复 iOS 26/27 键盘候选词、拼音顶部发虚：关闭滚动视图的 Liquid Glass 顶部滚动边缘效果（待提交）
- 修复键盘选择面板「拼音九键 / 拼音全键」预览图过小：该位恢复 `yyi_kb_nine_zh(_s)` / `yyi_kb_full_zh(_s)` 专用预览图，不再套用 24pt 归一化的 `selece_input_mode_py9` / `selece_input_mode_py26`（待提交）
- 修复菜单栏图标比切换前偏小：转换脚本对 `ic_menu_yuyan_normal` / `ic_menu_yuyan_active` / `ic_menu_emoji` / `ic_menu_hide_keyboard` 按原视觉尺寸回调 iOS 画布（36 / 30 / 32pt），可见字形恢复到切换前的 24 / 20 / 16pt（待提交）
- 修复键盘内「更多设置」点击无反应、无法跳转 App：iOS 18 起 responder 链上的 `openURL:` 被系统停用，改用 `openURL:options:completionHandler:` 打开 `YYIForKeyboard://moreSetting`；该调用只落在 responder 链的 `UIApplication` 上，跳过 iOS 26 的 `UIScene` 同名转发桩（调用即 `doesNotRecognizeSelector` 崩溃、键盘回落到系统键盘）（待提交）
- 键盘内「更多设置」增加完全访问检测：真机未开启「允许完全访问」时无法跳转，改为在键盘内浮层提示先开启，不再静默失败（iOS 26.3 模拟器未开也可跳转，以真机行为为准）（待提交）

### 移除

- 键盘选择面板移除「英文全键」入口，只保留拼音九键与拼音全键；同步删除仅供该面板使用的 `yyi_kb_full_en` / `_s` 预览图（待提交）

## [2026.12.1] - 2026-12-10

首个公开版本，对应 tag `v2026.12.1`。

### 新增

- 全键盘与九宫格拼音、英文与符号、候选词联想
- 常用语、剪贴板历史（需开启「允许完全访问」）
- 无痕模式三档、多套键盘布局、按键音效与候选字号

### 变更

- 更新系统词库（data-v1）（`ca0433c`）
- 优化键盘界面效果（`84efd35`）
- 更新 Android 项目地址（`635cd5c`）
