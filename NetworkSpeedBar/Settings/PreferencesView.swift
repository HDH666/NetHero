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

            Toggle("显示方向箭头（加宽）", isOn: $settings.arrows)

            Text("上排上传，下排下载，单位自动换算。点击菜单栏可查看本次累计流量。统计 Wi-Fi 和有线网卡。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .frame(width: 320, alignment: .topLeading)
    }
}
