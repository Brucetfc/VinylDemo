import SwiftUI

/// Live tactile, visual, and audio mixing calibration panel summoned via 3-finger tap.
struct TactileTuningSheet: View {
    @ObservedObject var tuning: TactileTuningConfig
    @Binding var selectedTheme: TurntableTheme
    let haptics: HapticEngine
    let foley: FoleySoundEngine
    let onResetSeals: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("CoreHaptics 触觉手感") {
                    sliderRow(
                        title: "跨音轨震动强度",
                        value: $tuning.tickIntensity,
                        range: 0.05...1.0,
                        format: "%.2f"
                    )
                    sliderRow(
                        title: "跨音轨震动锐度",
                        value: $tuning.tickSharpness,
                        range: 0.05...1.0,
                        format: "%.2f"
                    )
                    Button("试震：跨音轨刻度感") {
                        haptics.playTrackBoundaryTick(
                            intensity: tuning.tickIntensity,
                            sharpness: tuning.tickSharpness
                        )
                        foley.play(.trackTick)
                    }

                    sliderRow(
                        title: "落针低频震动强度",
                        value: $tuning.dropIntensity,
                        range: 0.10...1.0,
                        format: "%.2f"
                    )
                    sliderRow(
                        title: "落针震动锐度",
                        value: $tuning.dropSharpness,
                        range: 0.05...0.90,
                        format: "%.2f"
                    )
                    Button("试震：落针触感") {
                        haptics.playNeedleDrop(
                            intensity: tuning.dropIntensity,
                            sharpness: tuning.dropSharpness
                        )
                        foley.play(.needleDrop)
                    }
                }

                Section("放大移针与物理弹簧") {
                    sliderRow(
                        title: "盘面放大倍率",
                        value: $tuning.zoomScale,
                        range: 1.25...2.20,
                        format: "%.2fx"
                    )
                    sliderRow(
                        title: "弹簧阻尼 (Damping)",
                        value: $tuning.springDamping,
                        range: 0.50...1.00,
                        format: "%.2f"
                    )
                    sliderRow(
                        title: "动画响应时间",
                        value: $tuning.springResponse,
                        range: 0.20...0.80,
                        format: "%.2fs"
                    )
                    sliderRow(
                        title: "Metal 盘面高光强度",
                        value: $tuning.sheenIntensity,
                        range: 0.20...1.60,
                        format: "%.2f"
                    )
                }

                Section("拟音与黑胶底噪混音") {
                    sliderRow(
                        title: "音乐音量",
                        value: $tuning.musicVolume,
                        range: 0.0...1.0,
                        format: "%.0f%%",
                        multiplier: 100
                    )
                    sliderRow(
                        title: "物理拟音音量",
                        value: $tuning.foleyVolume,
                        range: 0.0...1.0,
                        format: "%.0f%%",
                        multiplier: 100
                    )
                    sliderRow(
                        title: "黑胶炒豆底噪",
                        value: $tuning.crackleVolume,
                        range: 0.0...0.45,
                        format: "%.0f%%",
                        multiplier: 100
                    )
                }

                Section("主题皮肤（Phase 4 商业化架构预留）") {
                    ForEach(TurntableTheme.catalog) { theme in
                        Button {
                            selectedTheme = theme
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(theme.name)
                                            .foregroundStyle(Color.primary)
                                        if theme.isPremium {
                                            Text("PRO 预览")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(Color(hex: 0xD4A853))
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Capsule().fill(Color(hex: 0xD4A853).opacity(0.18)))
                                        }
                                    }
                                    Text(theme.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(Color.secondary)
                                }
                                Spacer()
                                if selectedTheme.id == theme.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Color(hex: 0xD4A853))
                                }
                            }
                        }
                    }
                }

                Section("测试工具") {
                    Button("重置所有唱片为“未拆封”状态") {
                        onResetSeals()
                    }
                    Button("恢复默认手感参数", role: .destructive) {
                        tuning.resetDefaults()
                    }
                }
            }
            .navigationTitle("实时手感调参面板")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func sliderRow(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        format: String,
        multiplier: Double = 1.0
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.subheadline)
                Spacer()
                Text(String(format: format, value.wrappedValue * multiplier))
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.secondary)
            }
            Slider(value: value, in: range)
                .tint(Color(hex: 0xD4A853))
        }
        .padding(.vertical, 2)
    }
}
