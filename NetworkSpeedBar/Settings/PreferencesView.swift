import SwiftUI

struct PreferencesView: View {
    @EnvironmentObject private var settings: AppSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("刷新间隔")
                    .frame(width: 72, alignment: .leading)
                Picker("", selection: $settings.refreshInterval) {
                    ForEach(RefreshIntervalOption.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .labelsHidden()
            }

            HStack {
                Text("菜单单位")
                    .frame(width: 72, alignment: .leading)
                Picker("", selection: $settings.displayUnit) {
                    ForEach(DisplayUnitPreference.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .labelsHidden()
            }

            Toggle("显示方向箭头（加宽）", isOn: $settings.arrows)

            Text("上排上传，下排下载。菜单栏自动简写单位，点击可查看详细速率。统计 Wi-Fi 和有线网卡。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .frame(width: 320, alignment: .topLeading)
    }
}
