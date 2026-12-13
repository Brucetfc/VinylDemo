# VinylDemo — 黑胶仪式感 iOS 音乐播放器

一款运行在 **iOS 17+** 平台、主打 **“听歌仪式感与极致拟物手感”** 的原生 SwiftUI 音乐播放器（已实现规格书 Phase 1–3 核心功能，并预留 Phase 4 商业化扩展接口）。

## 已实现功能亮点

- **完整物理仪式状态机**：唱片架选碟 → 撕塑封（仅未开封唱片） → 抽唱片 → 放到盘面 → 落针播放 → 停播合盖。
- **核心亮点：“放大 + 移针切歌”**：
  - 读取每首音频真实时长，按比例在黑胶盘面渲染同心圆音轨环与略微发亮的曲目间隙。
  - 点击盘面或“移针切歌”平滑放大，按住左右拖动唱针跨越音轨时触发高锐度 `CoreHaptics` 刻度震动 + 独立拟音 + 浮现曲目气泡，松手低频震动落针并缩回全景。
- **长专辑 Side A / Side B 翻面机制**：当专辑曲目数 `> 8` 或总时长 `> 25 分钟`（内置《Analog Horizon》10 首示范专辑默认触发）自动划分 A/B 面，支持 3D 翻面动效。
- **防疲劳开关与全局打断**：支持“完整仪式 / 轻度快捷（0.3s 快速落针）”切换；任何过场动画期间**双击屏幕**直接跳过并进入最终状态。
- **Metal 2.5D 质感渲染（`Sources/Shaders/VinylShaders.metal`）**：黑胶盘面各向异性环形高光、亚克力防尘盖光学反光、撕塑封反光折痕。
- **独立拟音池与底噪混音（`FoleySoundEngine`）**：`AVAudioSession` 配置为 `.playback` + `.mixWithOthers`，涵盖撕塑封、纸盒摩擦、放盘闷响、抬针咔哒、跨音轨刻度、落针声、可调底噪、合盖声与翻面声。
- **协议解耦与调参面板**：UI/ViewModel 仅依赖 `MusicPlayerService` 协议（内置 `LocalAudioPlayerService` 与 Phase 4 `AppleMusicPlayerServiceStub`）；**三指轻点屏幕**（或长按底座电源指示灯 1 秒）可呼出实时手感调参面板。
- **零版权内置体验专辑**：通过 `scripts/generate_assets.py` 生成的 19 首无版权曲目与 10 组拟音素材，确保无 Apple Music 订阅也可完整体验及通过 App Store 审核。

## 手势操作速查

| 手势 | 场景 | 效果 |
| :--- | :--- | :--- |
| 向右滑动 | 撕塑封 / 抽唱片 | 撕开塑封膜（带阻力震动与拟音）/ 从纸套抽出黑胶 |
| 点击黑胶盘面 / 点击“移针切歌” | 播放态 | 平滑放大聚焦右侧音轨区 |
| 按住并左右拖动 | 放大移针态 | 抬起唱针、跨音轨触发刻度震动并显示曲目气泡，松手落针播放 |
| 双击屏幕 | 任意过场动画 | 立即跳过动画进入最终播放 / 合盖态 |
| 三指轻点屏幕（或长按底座 LED） | 任意界面 | 呼出实时手感调参面板 |

## Windows + GitHub Actions 云编译 + Sideloadly 侧载教程

本项目无需本地 Mac，通过 GitHub Actions 云端自动编译未签名 `.ipa`：

1. **推送代码到 GitHub**：
   ```bash
   git add .
   git commit -m "Initial VinylDemo iOS project"
   git branch -M main
   git remote add origin <你的 GitHub 仓库地址>
   git push -u origin main
   ```
2. **等待云端构建**：
   - 进入 GitHub 仓库的 **Actions** 标签页，查看 `Build Unsigned iOS IPA` 工作流（在 `macos-latest` 上安装 `xcodegen`、生成工程、编译 `Release` 真机包并打包 `VinylDemo.ipa`）。
   - 构建完成后，在 workflow 详情页底部 **Artifacts** 下载 `VinylDemo-iOS-IPA` 并解压出 `VinylDemo.ipa`。
3. **Sideloadly 侧载安装到 iPhone 16 Pro Max**：
   - Windows 端安装 **非微软商店版** iTunes（Apple 官网安装包）与 **Sideloadly**。
   - 用数据线连接 iPhone，打开 Sideloadly，拖入 `VinylDemo.ipa`，输入 Apple ID 签名并点击 Start。
   - 首次安装后在 iPhone `设置 → 通用 → VPN 与设备管理` 信任开发者证书，并在 `设置 → 隐私与安全性` 中开启开发者模式即可运行。

## 替换内置测试音频

将你自己的 `.wav` / `.mp3` / `.m4a` 文件放入 `Resources/Audio/`，并在 `Sources/Models/Album.swift` 中对应 `TrackItem` 更新 `fileName` 与 `fileExtension` 即可。重新运行 `python scripts/generate_assets.py` 可随时重新生成默认素材。
