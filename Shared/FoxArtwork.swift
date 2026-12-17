import UIKit

/// An original, lightweight static mascot drawn using UIKit. No downloaded artwork.
enum FoxArtwork {
    static let forest = UIColor(red: 0.18, green: 0.36, blue: 0.29, alpha: 1)
    static let parchment = UIColor(red: 0.98, green: 0.95, blue: 0.90, alpha: 1)

    static func image() -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let size = CGSize(width: 128, height: 128)
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            let orange = UIColor(red: 0.92, green: 0.49, blue: 0.24, alpha: 1)
            let rust = UIColor(red: 0.67, green: 0.24, blue: 0.12, alpha: 1)
            let cream = UIColor(red: 1, green: 0.94, blue: 0.82, alpha: 1)
            let ink = UIColor(red: 0.18, green: 0.15, blue: 0.13, alpha: 1)
            func polygon(_ points: [(CGFloat, CGFloat)], color: UIColor) {
                guard let first = points.first else { return }
                let path = UIBezierPath()
                path.move(to: CGPoint(x: first.0, y: first.1))
                for p in points.dropFirst() { path.addLine(to: CGPoint(x: p.0, y: p.1)) }
                path.close()
                color.setFill()
                path.fill()
            }
            func oval(_ rect: CGRect, color: UIColor) {
                color.setFill()
                UIBezierPath(ovalIn: rect).fill()
            }
            polygon([(77,87),(105,61),(115,77),(108,98),(85,111),(66,105)], color: rust)
            polygon([(105,61),(115,77),(111,89),(98,80)], color: cream)
            oval(CGRect(x: 35, y: 58, width: 61, height: 60), color: orange)
            oval(CGRect(x: 48, y: 76, width: 34, height: 37), color: cream)
            oval(CGRect(x: 32, y: 105, width: 24, height: 12), color: ink)
            oval(CGRect(x: 72, y: 105, width: 24, height: 12), color: ink)
            polygon([(26,47),(22,9),(49,26),(76,26),(102,9),(99,48)], color: rust)
            polygon([(31,21),(32,35),(45,32)], color: cream)
            polygon([(91,21),(80,32),(94,35)], color: cream)
            polygon([(27,43),(44,28),(82,28),(100,43),(100,63),(64,84),(28,63)], color: orange)
            polygon([(28,52),(52,65),(64,76),(76,65),(100,52),(100,65),(64,85),(28,65)], color: cream)
            oval(CGRect(x: 44, y: 50, width: 7, height: 11), color: ink)
            oval(CGRect(x: 77, y: 50, width: 7, height: 11), color: ink)
            oval(CGRect(x: 58, y: 70, width: 12, height: 7), color: ink)
        }
    }
}
