import SwiftUI

struct ArcticBackgroundView: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Image("arctic_bg")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()

                // Subtle animated falling pixel snow overlay
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                    let time = timeline.date.timeIntervalSinceReferenceDate
                    Canvas { context, size in
                        let w = size.width
                        let h = size.height
                        for i in 0..<24 {
                            let seed = Double(i) * 41.3
                            let xBase = (sin(seed) * 0.5 + 0.5) * Double(w)
                            let drift = sin(time * 0.85 + seed) * 14.0
                            let speed = 15.0 + Double(i % 5) * 5.5
                            let yPos = (time * speed + seed * 23.0).truncatingRemainder(dividingBy: Double(h * 0.88))
                            let flakeSize: CGFloat = (i % 3 == 0) ? 2.8 : 1.8
                            let rect = CGRect(
                                x: CGFloat(xBase + drift),
                                y: CGFloat(yPos),
                                width: flakeSize,
                                height: flakeSize
                            )
                            context.fill(Path(rect), with: .color(Color.white.opacity(0.45)))
                        }
                    }
                }
                .allowsHitTesting(false)
            }
        }
        .ignoresSafeArea()
    }
}
