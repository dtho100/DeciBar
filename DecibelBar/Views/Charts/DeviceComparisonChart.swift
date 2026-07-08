import SwiftUI
import Charts

/// A horizontal bar chart comparing average and peak levels across devices.
struct DeviceComparisonChart: View {
    let devices: [DeviceSummary]

    var body: some View {
        Chart {
            ForEach(devices) { device in
                BarMark(
                    x: .value("Average", device.average),
                    y: .value("Device", device.deviceName)
                )
                .foregroundStyle(LoudnessZone(decibel: device.average).color.gradient)
                .cornerRadius(6)
                .annotation(position: .trailing, alignment: .leading) {
                    Text(device.average.dBString)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                RuleMark(
                    xStart: .value("Start", AppInfo.minDecibel),
                    xEnd: .value("Peak", device.peak),
                    y: .value("Device", device.deviceName)
                )
                .opacity(0)
                PointMark(
                    x: .value("Peak", device.peak),
                    y: .value("Device", device.deviceName)
                )
                .symbol {
                    Image(systemName: "arrowtriangle.up.fill")
                        .font(.caption2)
                        .foregroundStyle(LoudnessZone.loud.color)
                        .rotationEffect(.degrees(90))
                }
            }
        }
        .chartXScale(domain: AppInfo.minDecibel...AppInfo.maxDecibel)
        .chartXAxis {
            AxisMarks(values: .stride(by: 20)) { value in
                AxisGridLine().foregroundStyle(.quaternary)
                AxisValueLabel {
                    if let dB = value.as(Double.self) { Text("\(Int(dB))") }
                }
            }
        }
        .frame(height: max(80, Double(devices.count) * 46))
    }
}
