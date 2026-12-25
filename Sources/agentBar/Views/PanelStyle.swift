import SwiftUI

extension ThemePalette {
    var panelPaper: Color { isDark ? Color(hex: "#272A31") : .white }
    var panelMuted: Color { Color(hex: isDark ? "#A8B0BF" : "#636C7B") }
    var panelChevron: Color { Color(hex: isDark ? "#989FAD" : "#798292") }
    var panelSegment: Color { Color(hex: isDark ? "#2D3038" : "#E2E5EB") }
    var panelSelection: Color { isDark ? Color(hex: "#4D515A") : .white }
    var panelWarning: Color { Color(hex: isDark ? "#FF8882" : "#C82D35") }

    func panelAccent(for snapshot: AgentQuotaSnapshot) -> Color {
        switch snapshot.panelProviderID {
        case "codex": return Color(hex: isDark ? "#42CAAE" : "#08A080")
        case "claude-code": return Color(hex: isDark ? "#F6976A" : "#E47750")
        case "antigravity": return Color(hex: isDark ? "#82A7FF" : "#4D7FF4")
        default: return snapshot.accentColor
        }
    }
}

struct PanelSurface: View {
    let theme: ThemePalette
    var hasError = false

    var body: some View {
        let outline = RoundedRectangle(cornerRadius: 15, style: .continuous)
        outline.fill(theme.panelPaper)
            .overlay(outline.strokeBorder(hasError ? theme.panelWarning.opacity(0.45) : theme.border, lineWidth: 0.5))
            .shadow(color: theme.cardShadowColor, radius: 2.5, x: 0, y: 1)
    }
}

struct ProviderMark: View {
    let snapshot: AgentQuotaSnapshot
    let theme: ThemePalette

    var body: some View {
        Group {
            switch snapshot.panelProviderID {
            case "codex", "claude-code", "antigravity":
                Canvas { context, size in
                    let scale = size.width / 24
                    context.scaleBy(x: scale, y: scale)
                    switch snapshot.panelProviderID {
                    case "codex": drawTerminal(in: &context)
                    case "claude-code": drawStar(in: &context)
                    default: drawArch(in: &context)
                    }
                }
            default:
                Image(systemName: snapshot.symbolName)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(snapshot.accentColor)
            }
        }
        .frame(width: 20, height: 20)
        .accessibilityHidden(true)
    }

    private func drawTerminal(in context: inout GraphicsContext) {
        let box = Path(roundedRect: CGRect(x: 0.3, y: 0.3, width: 23.4, height: 23.4),
                       cornerRadius: 6.2, style: .continuous)
        context.fill(box, with: .color(theme.textPrimary))
        var glyph = Path()
        glyph.addLines([CGPoint(x: 5.2, y: 7.2), CGPoint(x: 10.1, y: 12), CGPoint(x: 5.2, y: 16.8)])
        glyph.move(to: CGPoint(x: 11.8, y: 16.4))
        glyph.addLine(to: CGPoint(x: 18.3, y: 16.4))
        context.stroke(glyph, with: .color(theme.panelPaper), style: StrokeStyle(lineWidth: 2.05, lineCap: .round, lineJoin: .round))
    }

    private func drawStar(in context: inout GraphicsContext) {
        let lengths: [CGFloat] = [11.6, 10.3, 10.4, 11.6, 10.4, 11.9, 10.5, 11.6, 10.1, 11.3, 10.4, 11, 11.9, 10.8]
        func radial(_ radius: CGFloat, _ angle: CGFloat) -> CGPoint {
            CGPoint(x: 12 + cos(angle) * radius, y: 12 + sin(angle) * radius)
        }
        var star = Path()
        for (i, radius) in lengths.enumerated() {
            let angle = CGFloat(i) * .pi / 7 + 0.12
            star.move(to: radial(1.2, angle - 0.41))
            star.addLine(to: radial(radius, angle - 0.078))
            star.addLine(to: radial(radius + 0.1, angle + 0.085))
            star.addLine(to: radial(1.2, angle + 0.55))
            star.closeSubpath()
        }
        star.addEllipse(in: CGRect(x: 9, y: 9, width: 6, height: 6))
        context.fill(star, with: .color(theme.panelAccent(for: snapshot)))
    }

    private func drawArch(in context: inout GraphicsContext) {
        var arch = Path()
        arch.move(to: CGPoint(x: 1.6, y: 19.1))
        arch.addCurve(to: CGPoint(x: 11.9, y: 4.3), control1: CGPoint(x: 6.3, y: 19.2), control2: CGPoint(x: 7.3, y: 4.3))
        arch.addCurve(to: CGPoint(x: 22.4, y: 19.4), control1: CGPoint(x: 16.5, y: 4.3), control2: CGPoint(x: 16.6, y: 18.9))
        let colors = [Color(hex: "#07B7E5"), theme.panelAccent(for: snapshot), Color(hex: "#5B67FF")]
        context.stroke(arch, with: .linearGradient(Gradient(colors: colors), startPoint: CGPoint(x: 1, y: 16),
                                                  endPoint: CGPoint(x: 21, y: 5)),
                       style: StrokeStyle(lineWidth: 4.6, lineCap: .round))
    }
}
