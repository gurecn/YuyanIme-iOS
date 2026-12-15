# 更新日志

本仓的变更记录，按 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/) 组织。
每次改动在 `[未发布]` 下记一行；发版时把该段改为版本号并写发布日期。跨端发布说明由维护者统一维护。

## [未发布]

### 新增

- 迁移至 UIScene（`34f5ed7`）
- 全量引入 Android VectorDrawable 转换的 125 个共享 SVG 图标（`ShareResources/AndroidIcons.xcassets`，接入主 App 与键盘扩展）（待提交）
- 键盘布局补齐双拼 / 笔画 / 乱序17：`YYIRimeSchema` 新增 8 个方案映射（6 套双拼 + `double_pinyin_ls17` + `stroke`），`YYIKeyboardType` / `YYIKeyAction` / `YYIKeyboardOperation` 各加 3 项，键盘选择面板加入双拼、乱序17、笔画三个入口（`a0d69f3`）
- 设置页新增「双拼」分区：双拼方案（小鹤 / 自然码 / 智能ABC / 微软 / 搜狗 / 紫光）与双拼按键提示开关，双拼全键盘与乱序17 键面按该提示显示助记韵母（`a0d69f3`）
- 关于页新增「开源协议」端内页（`YYILicenseVC`，BSD-3 全文）与「源代码」GitHub 入口；页面结构统一为「应用信息（隐私政策、去 App Store 评分）+ 开源协议（开源协议、源代码）」，页脚改为「应用基于 BSD-3 协议开源，可自由分发与修改，但需保留版权声明。」，不再提 SDK（待提交）
- 键盘设置面板新增「键盘调节」：可拖动调节键盘高度（150–320pt）、宽度（不小于 300pt 且不小于可用宽的 65%）与水平位置，支持重置/确认，几何值存扩展本地 UserDefaults；候选展开高度与全屏操作面板按当前键盘高度计算；调节界面与手势对齐 Android（候选栏返回+「键盘调节」标题、按键区深色遮罩、上下/左右/底部四手柄、中央重置/确认）（待提交）

### 变更

- 键盘扩展移除 `Info.plist` 的 `UIUserInterfaceStyle=Light` 并适配系统深色模式：扩展外层与键盘根视图透明、透出系统键盘圆角背景，键位 / 候选栏 / 侧栏 / 剪贴板 / 常用语 / 表情 / 设置面板等改为动态配色，黑色 SVG 图标改用模板着色（待提交）
- 主 App 适配系统深色模式：移除 `YYIKeyboard/Info.plist` 的 `UIUserInterfaceStyle=Light`，`UIColor (YYIColor)` 新增页面底 / 卡片 / 次要文字 / 分隔线 / 强调色 / 滑轨 / 引导页等动态色，XIB 改用 `labelColor` / `secondaryLabelColor` / `separatorColor` / 系统分组背景色，`black_1` / `gray_1` 的深色值校正为 `#F2F2F7` / `#8E8E93`；设置首页、输入设置、键盘设置、其他、隐私模式、关于、开源协议、隐私政策、启动引导与首启协议页全部随系统切换（待提交）
- 「其他」与「隐私模式」设置页由 `UITableViewStyleInsetGrouped` 改为 `UITableViewStylePlain`，去掉条目圆角与分组内边距，和首页设置条目一致；`YYIPrivacySettingCell` 增加 0.5pt 分隔线并接入动态色（待提交）
- 移除冗余依赖，优化项目代码（`4749c19`）
- 候选展开面板「返回」键与其它侧栏键统一：移除蓝色渐变背景，文字改用深色（待提交）
- 主 App 与键盘扩展的界面图标改用 Android 同名 SVG（经 `docs/scripts/android-vector-to-svg.mjs` 转换，iOS 端按 24pt 最长边归一化），并删除不再引用的旧 imageset（待提交）
- 剪贴板、常用语、键盘选择面板左上角「返回」统一回到输入键盘，不再退回设置面板；剪贴板编辑态的返回仍先退出编辑（待提交）
- 键盘调节宽度由居中对称缩放改为单边伸缩：拖左边缘手柄时固定右边缘、只移动左边缘，拖右边缘手柄时固定左边缘，水平偏移随新宽度自动重算（待提交）
- 笔画 / 乱序17 布局的删除键改用统一后的共享 SVG `sdk_skb_key_delete_icon`，不再引用已在图标统一提交中删除的 `yyi_kb_del` / `yyi_kb_del_black`（`d011411`）
- 键盘选择面板改为每行四项的网格（沿用「语燕」菜单面板按 `width/4` 分格的写法，五项落为 4 + 1 两行）：原先两格写在 xib、三格写在代码里，两套布局合并为由 `viewDidLayoutSubviews` 统一排布；选中态只靠图标着色（与 Android 菜单一致），去掉 `checkmark.circle.fill` 角标（待提交）

### 修复

- 隐私模式页页脚在改为平铺列表后只显示一行并被截断：改用自适应高度的多行 `UILabel`，完整显示「切换隐私/无痕后会在键盘下次启动时清除」（待提交）
- 键盘深色模式补充：候选栏保持透明，候选词出现时隐藏工具栏、清空候选词时恢复工具栏，避免候选词与语燕 / 表情 / 收起键盘按钮重叠；语燕菜单、键盘选择、剪贴板、常用语面板及键盘调节标题栏改用显式浅 / 深动态背景色，修复深色下仍显示纯白背景（待提交）
- 修复键盘设置页深色模式下条目内层滑块容器与卡片同色而消失层次：原有内层用 `secondarySystemBackgroundColor`，深色下与卡片的 `secondarySystemGroupedBackgroundColor` 同为 `#1C1C1E`；新增动态命名色 `field_1`（浅 `#F9F9F9` / 深 `#2C2C2E`）替换 `YYIKeyboardSetting.xib` 的两个内层容器（待提交）
- 修复键盘深色模式残留：移除 `YYIStatusBarView` 拼音栏上 / 下分隔线，消除暗色下工具栏与拼音栏之间及拼音栏上侧的白色线条；暗色下按键及九宫格 / 数字键盘左侧符号栏、候选操作栏阴影改为透明并按 traitCollection 显式解析，消除九宫格左侧符号栏底部与「重输」按钮的黑色阴影（待提交）
- 修复候选栏右侧「展开候选」下拉按钮与联想词关闭叉号按钮重叠：两者共用同一格，按 `isThink` 互斥显示（联想词时只显示叉号，输入拼音时只显示下拉）（待提交）
- 修复键盘高度调节严重不跟手、松手后仍在连续调节：调节模式期间将系统键盘窗口固定为最大内容高度（388pt），键盘内容在窗口内底部对齐并随拖动实时重排，退出时一次性收拢窗口，不再逐帧修改系统键盘高度（待提交）
- 修复乱序 17 键单键候选词失败（`3fb4348`）
- 修复笔画键面与词库口径不一致：`data-v3` 起 `stroke.prism.bin` 由完整 `speller/algebra` 重编（最终 `data-v5` 为 11.04 MB；data-v4 全组合曾为 51.9 MB，`data-v5` 收敛为单通配，每码最多一个 `X`），prism 里只剩大写音节与通配 `X`，原先送小写 `hspnzx` 的 `YYISymbolManager` 笔画键表改为送大写 `HSPNZX`（「分词」仍走 `YYIKeyActionParticiple`，不受影响）；随包 `Assets/RimeResource/build/` 同步换入 14 个 `.bin`（82.48 MiB）（待提交）
- 修复 iOS 26/27 键盘候选词、拼音顶部发虚：关闭滚动视图的 Liquid Glass 顶部滚动边缘效果（待提交）
- 修复键盘选择面板「拼音九键 / 拼音全键」预览图过小：共享 SVG 的画布留白比 iOS 旧插图多（`selece_input_mode_*` 可见字形只占视口约 50%），按转换脚本的 `IOS_SIZE_OVERRIDES` 把五个图标画布回调到 48pt——iOS 的 `UIImageView` 按图片固有尺寸参与布局，只在 xib 里放大图框不会生效；面板五格统一改用 Android 同名 SVG、单元格同高 64pt，选中态由 `UIImageRenderingModeAlwaysTemplate` + `tintColor` 表达并改用标准色 `blue_1` / `gray_2`，不再依赖 iOS 的 `_s` 位图变体（待提交）
- 修复菜单栏图标比切换前偏小：转换脚本对 `ic_menu_yuyan_normal` / `ic_menu_yuyan_active` / `ic_menu_emoji` / `ic_menu_hide_keyboard` 按原视觉尺寸回调 iOS 画布（36 / 30 / 32pt），可见字形恢复到切换前的 24 / 20 / 16pt（待提交）
- 修复键盘内「更多设置」点击无反应、无法跳转 App：iOS 18 起 responder 链上的 `openURL:` 被系统停用，改用 `openURL:options:completionHandler:` 打开 `YYIForKeyboard://moreSetting`；该调用只落在 responder 链的 `UIApplication` 上，跳过 iOS 26 的 `UIScene` 同名转发桩（调用即 `doesNotRecognizeSelector` 崩溃、键盘回落到系统键盘）（待提交）
- 键盘内「更多设置」增加完全访问检测：真机未开启「允许完全访问」时无法跳转，改为在键盘内浮层提示先开启，不再静默失败（iOS 26.3 模拟器未开也可跳转，以真机行为为准）（待提交）
- 修复中文键盘布局选择不生效：`setChineseKeyboardType:` 把 `_keyboardType` 写进了 `kChineseKeyboardType`，重启后回到旧布局；同时旧版本设置缺双拼字段时按默认小鹤双拼 + 按键提示补齐（`a0d69f3`）
- 修复「去 App Store 评分」会弹出「允许语燕输入法使用无线数据」：`YYIAboutUsVC.m` 的 `gotoReview` 原先先调 `SKStoreReviewController requestReviewInScene:`，StoreKit 的应用内评价面板以本进程发起连接，触发国区首次联网闸门；现只保留 `itms-apps://…?action=write-review` 的 `openURL`，连接由 App Store 进程发起，端内不再申请也无需网络权限，端内隐私页「本应用不联网」的声明随之站住（StoreKit 已不再链接进产物）（待提交）

### 移除

- 键盘选择面板移除「英文全键」入口，只保留拼音九键与拼音全键；同步删除仅供该面板使用的 `yyi_kb_full_en` / `_s` 预览图（待提交）
- 键盘选择面板五格改用共享 SVG 后，删除只服务于该面板的 `yyi_kb_nine_zh` / `_s`、`yyi_kb_full_zh` / `_s` 四个预览 imageset（待提交）
- 删除 `YYIKeyboard/Web/`（`YYIWebVC.h` / `.m` / `.xib`）：它是端内唯一的 WKWebView 容器，唯一调用点在首启协议页 `YYIAgreementVC` 的「非 `yyi://` 链接」兜底分支，而协议文本目前只有 `yyi://privacy` 一个链接，整段不可达；该分支改为 `openURL` 交给 Safari（连接由浏览器进程发起，不触发国区「允许使用无线数据」弹窗）。端内自此没有任何以自身进程起 HTTP 连接的代码路径，`YYIKeyboard` 与 `Keyboard.appex` 二进制的 `otool -L` 已不含 WebKit（待提交）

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
