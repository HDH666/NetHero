import AppKit
import CoreText

enum SpeedRenderer {
    private static let font = NSFont.monospacedDigitSystemFont(ofSize: 8, weight: .regular)
    private static let symbols = Dictionary(uniqueKeysWithValues: ["↑", "↓", "B", "K", "M", "G", "T", "P", "E", "–"].map {
        ($0, makeLine($0))
    })

    private static func makeLine(_ text: String) -> CTLine {
        CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font]))
    }

    // A single template image avoids AppKit snapshotting a tree of subviews.
    static func icon(up: RateText, down: RateText) -> NSImage {
        // Reserve 6.5 pt for the arrow, 16 for three digits and 7.5 for the unit.
        // Only the number's left edge may move as the rate changes.
        let image = NSImage(size: NSSize(width: 30, height: 18), flipped: false) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.saveGState()
            defer { context.restoreGState() }
            context.textMatrix = .identity

            func draw(_ text: String, at x: CGFloat, baseline: CGFloat, trailing: Bool = false) {
                guard !text.isEmpty else { return }
                let line = symbols[text] ?? makeLine(text)
                let offset = trailing ? CTLineGetTypographicBounds(line, nil, nil, nil) : 0
                context.textPosition = CGPoint(x: x - offset, y: baseline)
                CTLineDraw(line, context)
            }

            for (text, y, arrow) in [(up, CGFloat(9), "↑"), (down, CGFloat(0), "↓")] {
                let baseline = y + (9 - font.capHeight) / 2
                draw(arrow, at: 0, baseline: baseline)
                draw(text.number, at: 22.5, baseline: baseline, trailing: true)
                draw(text.unit, at: 22.5, baseline: baseline)
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}
