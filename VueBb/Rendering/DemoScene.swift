import CoreImage
import UIKit

/// Image synthétique affichée quand la caméra n'est pas disponible
/// (simulateur, autorisation refusée) pour que l'effet reste visible et testable.
enum DemoScene {
    static let image: CIImage = {
        let size = CGSize(width: 720, height: 1280)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1

        let rendered = UIGraphicsImageRenderer(size: size, format: format).image { context in
            let g = context.cgContext

            // Mur et sol
            UIColor(red: 0.84, green: 0.81, blue: 0.73, alpha: 1).setFill()
            g.fill(CGRect(origin: .zero, size: size))
            UIColor(red: 0.59, green: 0.43, blue: 0.31, alpha: 1).setFill()
            g.fill(CGRect(x: 0, y: 900, width: size.width, height: size.height - 900))

            // Visage
            UIColor(red: 0.93, green: 0.73, blue: 0.59, alpha: 1).setFill()
            UIColor(red: 0.47, green: 0.27, blue: 0.20, alpha: 1).setStroke()
            g.setLineWidth(6)
            let face = CGRect(x: 210, y: 140, width: 300, height: 300)
            g.fillEllipse(in: face)
            g.strokeEllipse(in: face)
            let eyeOffsets: [CGFloat] = [-62, 62]
            for dx in eyeOffsets {
                let eye = CGRect(x: 360 + dx - 28, y: 260, width: 56, height: 36)
                UIColor.white.setFill()
                g.fillEllipse(in: eye)
                UIColor(white: 0.2, alpha: 1).setStroke()
                g.strokeEllipse(in: eye)
                UIColor(red: 0.16, green: 0.27, blue: 0.47, alpha: 1).setFill()
                g.fillEllipse(in: CGRect(x: 360 + dx - 11, y: 267, width: 22, height: 22))
            }
            UIColor(red: 0.67, green: 0.16, blue: 0.20, alpha: 1).setStroke()
            g.setLineWidth(10)
            g.addArc(center: CGPoint(x: 360, y: 340), radius: 70,
                     startAngle: .pi * 0.15, endAngle: .pi * 0.85, clockwise: false)
            g.strokePath()

            // Détails fins : damier et lignes (pour juger l'acuité)
            UIColor.black.setFill()
            for row in 0..<6 {
                for col in 0..<16 where (row + col) % 2 == 0 {
                    g.fill(CGRect(x: 40 + CGFloat(col) * 16, y: 520 + CGFloat(row) * 16, width: 16, height: 16))
                }
            }
            for line in 0..<14 {
                g.fill(CGRect(x: 360, y: 520 + CGFloat(line) * 8, width: 320, height: line % 2 == 0 ? 3 : 1.5))
            }

            // Couleurs primaires
            func shape(_ color: UIColor, _ draw: () -> Void) {
                color.setFill()
                draw()
            }
            shape(UIColor(red: 0.86, green: 0.12, blue: 0.14, alpha: 1)) {
                g.fillEllipse(in: CGRect(x: 50, y: 700, width: 190, height: 190))
            }
            shape(UIColor(red: 0.12, green: 0.24, blue: 0.82, alpha: 1)) {
                g.fill(CGRect(x: 275, y: 710, width: 170, height: 170))
            }
            shape(UIColor(red: 0.12, green: 0.67, blue: 0.24, alpha: 1)) {
                g.move(to: CGPoint(x: 480, y: 890))
                g.addLine(to: CGPoint(x: 580, y: 700))
                g.addLine(to: CGPoint(x: 680, y: 890))
                g.fillPath()
            }

            // Couleurs secondaires
            shape(UIColor(red: 0.98, green: 0.82, blue: 0.12, alpha: 1)) {
                g.fillEllipse(in: CGRect(x: 70, y: 980, width: 150, height: 150))
            }
            shape(UIColor(red: 0.94, green: 0.51, blue: 0.12, alpha: 1)) {
                g.fill(CGRect(x: 275, y: 990, width: 140, height: 140))
            }
            shape(UIColor(red: 0.59, green: 0.24, blue: 0.67, alpha: 1)) {
                g.fillEllipse(in: CGRect(x: 470, y: 980, width: 130, height: 130))
            }
            shape(UIColor(red: 0.94, green: 0.55, blue: 0.71, alpha: 1)) {
                g.fill(CGRect(x: 610, y: 990, width: 80, height: 120))
            }
        }

        return CIImage(image: rendered)
            ?? CIImage(color: CIColor(red: 0.5, green: 0.5, blue: 0.5)).cropped(to: CGRect(origin: .zero, size: size))
    }()
}
