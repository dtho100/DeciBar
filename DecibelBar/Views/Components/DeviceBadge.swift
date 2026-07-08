import SwiftUI

/// A small pill showing the active output device with its transport icon.
struct DeviceBadge: View {
    let device: AudioDevice
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: device.kind.symbolName)
                .font(compact ? .caption : .subheadline)
                .foregroundStyle(.secondary)
            Text(device.name)
                .font(compact ? .caption : .subheadline)
                .foregroundStyle(.primary)
                .lineLimit(1)
            if !compact {
                Text(device.transportDescription)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.quaternary, in: Capsule())
            }
        }
        .padding(.horizontal, compact ? 8 : 10)
        .padding(.vertical, compact ? 4 : 6)
        .background(.quaternary.opacity(0.5), in: Capsule())
    }
}
