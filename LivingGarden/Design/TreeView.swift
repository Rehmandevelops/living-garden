import SwiftUI

/// The Living Garden hero: one large tree that grows from a sapling at
/// week 4 to a full, golden, fruit-bearing tree at week 40.
///
/// - The scene is drawn in a reserved aspect-ratio box; no text ever sits
///   on top of the artwork. Controls and labels live below the scene.
/// - The first frame is already fully drawn (growth is a pure function of
///   the week), so screenshots and Reduce Motion never catch a blank or
///   half-grown tree. Week changes animate only when Reduce Motion is off.
/// - Seasons follow the trimester: spring blossom, summer green and young
///   fruit, autumn gold. Sun by day, moon and stars by night.
/// - Drag across the scene or use the slider to preview any week; the
///   week label is fixed-width so the layout never jumps while scrubbing.
struct TreeView: View {
    /// The user's actual current week (clamped to 4...40 for drawing).
    let currentWeek: Int
    var showsPreviewControls: Bool = true

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var previewWeek: Double

    init(week: Int, showsPreviewControls: Bool = true) {
        self.currentWeek = min(max(week, 4), 40)
        self.showsPreviewControls = showsPreviewControls
        _previewWeek = State(initialValue: Double(min(max(week, 4), 40)))
    }

    private var displayedWeek: Int {
        Int(previewWeek.rounded())
    }

    private var isPreviewing: Bool {
        displayedWeek != currentWeek
    }

    var body: some View {
        VStack(spacing: 10) {
            scene
            if showsPreviewControls {
                controls
            }
        }
        .onChange(of: currentWeek) { oldValue, newValue in
            // Follow the real week as it advances, unless the user is
            // deliberately previewing a different week.
            if displayedWeek == oldValue {
                previewWeek = Double(newValue)
            }
        }
    }

    // MARK: - Scene

    private var scene: some View {
        GeometryReader { geometry in
            Canvas { context, size in
                TreeScene.draw(
                    in: &context,
                    size: size,
                    week: previewWeek,
                    isNight: colorScheme == .dark
                )
            }
            .contentShape(Rectangle())
            .gesture(scrubGesture(sceneWidth: geometry.size.width))
        }
        .aspectRatio(4 / 3, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: GardenLayout.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: GardenLayout.cardRadius, style: .continuous)
                .stroke(GardenColor.border, lineWidth: 1)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
        .accessibilityHint(showsPreviewControls ? "Drag or use the slider below to preview other weeks." : "")
    }

    /// Horizontal position across the scene maps directly to weeks 4...40,
    /// so scrubbing feels like sliding along the pregnancy. The slider
    /// below remains the precise / VoiceOver-friendly control.
    private func scrubGesture(sceneWidth: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard showsPreviewControls, sceneWidth > 0 else { return }
                let fraction = min(max(Double(value.location.x / sceneWidth), 0), 1)
                setPreviewWeek(4 + fraction * 36, animated: false)
            }
    }

    private var accessibilityDescription: String {
        let season = TreeScene.seasonName(week: displayedWeek)
        return "Your garden tree at week \(displayedWeek), \(season.lowercased()). \(TreeScene.growthDescription(week: displayedWeek))"
    }

    // MARK: - Controls

    private var controls: some View {
        VStack(spacing: 6) {
            HStack(spacing: 10) {
                // Fixed width + monospaced digits: the label never shifts
                // the rest of the row while scrubbing between weeks.
                Text("Week \(displayedWeek)")
                    .font(GardenFont.headline)
                    .monospacedDigit()
                    .foregroundStyle(GardenColor.ink)
                    .frame(width: 86, alignment: .leading)

                GardenChip(
                    text: isPreviewing ? "Preview" : "Today",
                    systemImage: isPreviewing ? "eye" : "leaf.fill",
                    tint: isPreviewing ? GardenColor.clay : GardenColor.moss
                )

                Text(TreeScene.seasonName(week: displayedWeek))
                    .font(.subheadline)
                    .foregroundStyle(GardenColor.inkMuted)
                    .lineLimit(1)

                Spacer(minLength: 0)

                Button("Back to today") {
                    setPreviewWeek(Double(currentWeek), animated: true)
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(GardenColor.moss)
                .opacity(isPreviewing ? 1 : 0)
                .disabled(!isPreviewing)
                .accessibilityHidden(!isPreviewing)
            }

            HStack(spacing: 10) {
                Image(systemName: "leaf")
                    .foregroundStyle(GardenColor.sage)
                    .accessibilityHidden(true)
                Slider(value: previewBinding, in: 4...40, step: 1)
                    .tint(GardenColor.moss)
                    .accessibilityLabel("Preview week")
                    .accessibilityValue("Week \(displayedWeek)")
                Image(systemName: "tree.fill")
                    .foregroundStyle(GardenColor.moss)
                    .accessibilityHidden(true)
            }
        }
    }

    private var previewBinding: Binding<Double> {
        Binding(
            get: { previewWeek },
            set: { setPreviewWeek($0, animated: false) }
        )
    }

    private func setPreviewWeek(_ week: Double, animated: Bool) {
        let clamped = min(max(week, 4), 40)
        if animated && !reduceMotion {
            withAnimation(.easeInOut(duration: 0.45)) {
                previewWeek = clamped
            }
        } else {
            previewWeek = clamped
        }
    }
}

// MARK: - Drawing

/// Pure, deterministic scene renderer. Same week + same size always draws
/// the same tree, on the very first frame. All maths is in Double and
/// converted to CGFloat only at the CoreGraphics boundary.
enum TreeScene {
    static func seasonName(week: Int) -> String {
        switch week {
        case ..<14: return "Spring"
        case ..<28: return "Summer"
        default: return "Autumn gold"
        }
    }

    static func growthDescription(week: Int) -> String {
        switch week {
        case ..<8: return "A small sapling with its first leaves."
        case ..<14: return "A young tree covered in spring blossom."
        case ..<22: return "A fuller green canopy with young fruit forming."
        case ..<32: return "A broad summer canopy heavy with ripening fruit."
        case ..<38: return "The leaves are turning gold as the fruit ripens."
        default: return "A full golden tree, fruit ripe and ready."
        }
    }

    /// Deterministic pseudo-random in 0..<1 from an integer seed, so leaf
    /// placement is stable between renders and screenshots.
    private static func rand(_ seed: Int) -> Double {
        var x = UInt64(bitPattern: Int64(seed &* 2_654_435_761 &+ 97))
        x ^= x >> 13
        x &*= 0x5DEE_CE66_D
        x ^= x >> 17
        return Double(x % 10_000) / 10_000.0
    }

    private struct RGB {
        var r: Double
        var g: Double
        var b: Double
        func lerped(to other: RGB, amount: Double) -> RGB {
            let t = min(max(amount, 0), 1)
            return RGB(r: r + (other.r - r) * t, g: g + (other.g - g) * t, b: b + (other.b - b) * t)
        }
        var color: Color { Color(red: r, green: g, blue: b) }
        func opacity(_ value: Double) -> Color { color.opacity(value) }
    }

    private static func rgb(_ hex: UInt32) -> RGB {
        RGB(
            r: Double((hex >> 16) & 0xFF) / 255,
            g: Double((hex >> 8) & 0xFF) / 255,
            b: Double(hex & 0xFF) / 255
        )
    }

    private static func pt(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: CGFloat(x), y: CGFloat(y))
    }

    private static func ellipse(cx: Double, cy: Double, rx: Double, ry: Double) -> Path {
        Path(ellipseIn: CGRect(x: CGFloat(cx - rx), y: CGFloat(cy - ry),
                               width: CGFloat(rx * 2), height: CGFloat(ry * 2)))
    }

    static func draw(in context: inout GraphicsContext, size: CGSize, week: Double, isNight: Bool) {
        let w = Double(size.width)
        let h = Double(size.height)
        guard w > 10, h > 10 else { return }
        let t = min(max((week - 4) / 36, 0), 1) // growth 0...1

        drawSky(in: &context, size: size, w: w, h: h, isNight: isNight)
        if isNight {
            drawStarsAndMoon(in: &context, w: w, h: h)
        } else {
            drawSun(in: &context, w: w, h: h)
            drawBirds(in: &context, w: w, h: h)
        }
        drawHills(in: &context, w: w, h: h, isNight: isNight)
        drawPath(in: &context, w: w, h: h, isNight: isNight)
        drawFlowers(in: &context, w: w, h: h, growth: t, isNight: isNight)
        drawTree(in: &context, w: w, h: h, week: week, growth: t, isNight: isNight)
    }

    // MARK: Sky

    private static func drawSky(in context: inout GraphicsContext, size: CGSize, w: Double, h: Double, isNight: Bool) {
        let top = isNight ? rgb(0x10241C) : rgb(0xF7E8C8)
        let bottom = isNight ? rgb(0x1D3A2C) : rgb(0xDDEBCB)
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(colors: [top.color, bottom.color]),
                startPoint: pt(w / 2, 0),
                endPoint: pt(w / 2, h)
            )
        )
    }

    private static func drawSun(in context: inout GraphicsContext, w: Double, h: Double) {
        let cx = w * 0.84
        let cy = h * 0.16
        let radius = w * 0.055
        context.fill(ellipse(cx: cx, cy: cy, rx: radius * 2.1, ry: radius * 2.1),
                     with: .color(rgb(0xF2C14E).opacity(0.22)))
        var rays = Path()
        for i in 0..<8 {
            let angle = Double(i) * .pi / 4
            rays.move(to: pt(cx + cos(angle) * radius * 1.35, cy + sin(angle) * radius * 1.35))
            rays.addLine(to: pt(cx + cos(angle) * radius * 1.8, cy + sin(angle) * radius * 1.8))
        }
        context.stroke(rays, with: .color(rgb(0xE8A93D).opacity(0.8)),
                       style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        context.fill(ellipse(cx: cx, cy: cy, rx: radius, ry: radius),
                     with: .color(rgb(0xF6C453).color))
    }

    private static func drawStarsAndMoon(in context: inout GraphicsContext, w: Double, h: Double) {
        for i in 0..<42 {
            let x = rand(i * 7 + 1) * w
            let y = rand(i * 13 + 5) * h * 0.45
            let r = 0.8 + rand(i * 3 + 2) * 1.4
            context.fill(ellipse(cx: x, cy: y, rx: r, ry: r),
                         with: .color(Color.white.opacity(0.35 + rand(i + 40) * 0.55)))
        }
        let cx = w * 0.84
        let cy = h * 0.16
        let radius = w * 0.05
        context.fill(ellipse(cx: cx, cy: cy, rx: radius * 2, ry: radius * 2),
                     with: .color(rgb(0xF3EDDC).opacity(0.14)))
        context.fill(ellipse(cx: cx, cy: cy, rx: radius, ry: radius),
                     with: .color(rgb(0xF3EDDC).color))
        // Crescent shadow in the sky's top colour.
        context.fill(ellipse(cx: cx + radius * 0.75, cy: cy - radius * 0.15, rx: radius, ry: radius),
                     with: .color(rgb(0x12281F).color))
    }

    private static func drawBirds(in context: inout GraphicsContext, w: Double, h: Double) {
        let ink = rgb(0x3E5C4B).opacity(0.55)
        for (i, spot) in [(0.16, 0.14), (0.26, 0.20), (0.68, 0.10)].enumerated() {
            let cx = w * spot.0
            let cy = h * spot.1
            let s = w * (0.016 + Double(i) * 0.003)
            var bird = Path()
            bird.move(to: pt(cx - s, cy))
            bird.addQuadCurve(to: pt(cx, cy - s * 0.55), control: pt(cx - s * 0.5, cy - s * 0.7))
            bird.addQuadCurve(to: pt(cx + s, cy), control: pt(cx + s * 0.5, cy - s * 0.7))
            context.stroke(bird, with: .color(ink), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }
    }

    // MARK: Land

    private static func hillPath(w: Double, h: Double, baseY: Double, crest: Double, phase: Double) -> Path {
        var path = Path()
        path.move(to: pt(0, h))
        path.addLine(to: pt(0, baseY))
        path.addCurve(
            to: pt(w * 0.55, baseY - crest),
            control1: pt(w * (0.18 + phase), baseY - crest * 0.9),
            control2: pt(w * 0.38, baseY - crest * 1.05)
        )
        path.addCurve(
            to: pt(w, baseY - crest * 0.35),
            control1: pt(w * 0.74, baseY - crest * 0.95),
            control2: pt(w * 0.88, baseY - crest * 0.55)
        )
        path.addLine(to: pt(w, h))
        path.closeSubpath()
        return path
    }

    private static func drawHills(in context: inout GraphicsContext, w: Double, h: Double, isNight: Bool) {
        let layers: [(base: Double, crest: Double, phase: Double, day: UInt32, night: UInt32)] = [
            (0.66, 0.10, 0.00, 0xB9D3A4, 0x24402F),
            (0.76, 0.09, 0.06, 0x8FBF7E, 0x1D3828),
            (0.88, 0.07, -0.04, 0x6FA85F, 0x17301F),
        ]
        for layer in layers {
            let path = hillPath(w: w, h: h, baseY: h * layer.base, crest: h * layer.crest, phase: layer.phase)
            context.fill(path, with: .color(rgb(isNight ? layer.night : layer.day).color))
        }
    }

    private static func drawPath(in context: inout GraphicsContext, w: Double, h: Double, isNight: Bool) {
        // Winding garden path from the bottom edge up to the tree's roots.
        var path = Path()
        path.move(to: pt(w * 0.40, h))
        path.addCurve(to: pt(w * 0.485, h * 0.865),
                      control1: pt(w * 0.44, h * 0.95),
                      control2: pt(w * 0.40, h * 0.90))
        path.addLine(to: pt(w * 0.525, h * 0.865))
        path.addCurve(to: pt(w * 0.62, h),
                      control1: pt(w * 0.56, h * 0.91),
                      control2: pt(w * 0.58, h * 0.96))
        path.closeSubpath()
        context.fill(path, with: .color(rgb(isNight ? 0x3A4A3C : 0xEAD9B0).color))

        // Stepping stones along the path.
        for i in 0..<4 {
            let f = Double(i) / 3
            let cx = w * (0.51 - 0.015 * sin(f * .pi))
            let cy = h * (0.885 + f * 0.10)
            let rw = w * (0.020 + f * 0.020)
            context.fill(ellipse(cx: cx, cy: cy, rx: rw, ry: rw * 0.32),
                         with: .color(rgb(isNight ? 0x55665A : 0xD8C294).color))
        }
    }

    private static func drawFlowers(in context: inout GraphicsContext, w: Double, h: Double, growth: Double, isNight: Bool) {
        let count = Int(14 + growth * 46)
        let petalColors: [UInt32] = [0xE5A3B4, 0xF2C14E, 0xFFF6E0, 0xC0563B, 0xB79CED]
        for i in 0..<count {
            let x = rand(i * 31 + 7) * w
            if abs(x - w * 0.51) < w * 0.055 { continue } // keep off the path
            let y = h * (0.80 + rand(i * 17 + 3) * 0.185)
            let r = 1.6 + rand(i * 5 + 11) * 2.2
            context.fill(ellipse(cx: x, cy: y, rx: r, ry: r),
                         with: .color(rgb(petalColors[i % petalColors.count]).opacity(isNight ? 0.55 : 0.9)))
            context.fill(ellipse(cx: x, cy: y, rx: r * 0.35, ry: r * 0.35),
                         with: .color(rgb(0xFFF3C4).opacity(isNight ? 0.5 : 0.95)))
        }
        var grass = Path()
        for i in 0..<36 {
            let x = rand(i * 41 + 19) * w
            let y = h * (0.82 + rand(i * 23 + 2) * 0.16)
            let blade = h * 0.016
            grass.move(to: pt(x, y))
            grass.addLine(to: pt(x - blade * 0.35, y - blade))
            grass.move(to: pt(x + 2, y))
            grass.addLine(to: pt(x + 2 + blade * 0.3, y - blade * 0.85))
        }
        context.stroke(grass, with: .color(rgb(isNight ? 0x2C5238 : 0x4E8A4A).opacity(0.7)),
                       style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
    }

    // MARK: Tree

    private static func drawTree(in context: inout GraphicsContext, w: Double, h: Double, week: Double, growth t: Double, isNight: Bool) {
        let baseX = w * 0.5
        let baseY = h * 0.87
        let trunkHeight = h * (0.15 + 0.25 * t)
        let trunkTopY = baseY - trunkHeight
        let trunkHalfBase = w * (0.012 + 0.030 * t)
        let trunkHalfTop = trunkHalfBase * 0.45
        let canopyRX = w * (0.085 + 0.235 * t)
        let canopyRY = canopyRX * 0.74
        let canopyCX = baseX
        let canopyCY = trunkTopY - canopyRY * 0.42

        let bark = rgb(isNight ? 0x4A3826 : 0x7A5230)
        let barkDark = rgb(isNight ? 0x382A1C : 0x5E3F24)

        // Ground shadow.
        context.fill(ellipse(cx: baseX, cy: baseY, rx: canopyRX * 0.85, ry: h * 0.018),
                     with: .color(Color.black.opacity(isNight ? 0.28 : 0.14)))

        // Branches first (behind canopy, in front of sky).
        var branches = Path()
        let branchCount = 5
        for i in 0..<branchCount {
            let f = Double(i) / Double(branchCount - 1) // 0...1 left to right
            let angle = Double.pi * (0.15 + 0.7 * f)
            let reach = canopyRX * (0.55 + 0.35 * rand(i * 9 + 4)) * (0.35 + 0.65 * t)
            let startY = trunkTopY + trunkHeight * 0.18 * abs(f - 0.5) * 2
            let endX = baseX + cos(angle) * reach * (f < 0.5 ? -1 : 1) * 0.9
            let endY = canopyCY + canopyRY * 0.25 - sin(angle) * reach * 0.45
            branches.move(to: pt(baseX, startY))
            branches.addQuadCurve(
                to: pt(endX, endY),
                control: pt(baseX + (endX - baseX) * 0.35, startY - trunkHeight * 0.22)
            )
        }
        context.stroke(branches, with: .color(bark.color),
                       style: StrokeStyle(lineWidth: CGFloat(max(2, w * (0.006 + 0.012 * t))), lineCap: .round))

        // Trunk: tapered, slightly curved, with root flare.
        var trunk = Path()
        trunk.move(to: pt(baseX - trunkHalfBase * 1.7, baseY))
        trunk.addQuadCurve(to: pt(baseX - trunkHalfTop, trunkTopY),
                           control: pt(baseX - trunkHalfBase, baseY - trunkHeight * 0.55))
        trunk.addLine(to: pt(baseX + trunkHalfTop, trunkTopY))
        trunk.addQuadCurve(to: pt(baseX + trunkHalfBase * 1.7, baseY),
                           control: pt(baseX + trunkHalfBase, baseY - trunkHeight * 0.55))
        trunk.closeSubpath()
        context.fill(trunk, with: .color(bark.color))

        // Bark lines.
        var barkLines = Path()
        for i in -1...1 {
            let offset = Double(i) * trunkHalfBase * 0.55
            barkLines.move(to: pt(baseX + offset, baseY - trunkHeight * 0.08))
            barkLines.addQuadCurve(
                to: pt(baseX + offset * 0.4, trunkTopY + trunkHeight * 0.15),
                control: pt(baseX + offset * 0.8, baseY - trunkHeight * 0.5)
            )
        }
        context.stroke(barkLines, with: .color(barkDark.opacity(0.65)),
                       style: StrokeStyle(lineWidth: 1.4, lineCap: .round))

        // Canopy base blob so gaps between leaves still read as foliage.
        let golden = min(max((week - 31) / 9, 0), 1) // autumn turn, weeks 31-40
        let canopyBase = rgb(isNight ? 0x1E4028 : 0x4E8A4A)
            .lerped(to: rgb(isNight ? 0x5C4A1E : 0xC9972F), amount: golden * 0.75)
        context.fill(ellipse(cx: canopyCX, cy: canopyCY, rx: canopyRX, ry: canopyRY),
                     with: .color(canopyBase.color))

        // Leaves: deterministic scatter inside the canopy ellipse.
        let leafGreens: [UInt32] = isNight
            ? [0x2C5A38, 0x35704A, 0x24502F, 0x3E7C4F]
            : [0x5FA85C, 0x74BC6B, 0x4E9450, 0x8CC97E, 0x3E7C4F]
        let leafGolds: [UInt32] = isNight
            ? [0x8A6A28, 0xA87F30, 0x75551F]
            : [0xE3B95C, 0xD9A441, 0xEFC979, 0xC98A2F]
        let leafCount = Int(30 + t * 170)
        for i in 0..<leafCount {
            let angle = rand(i * 37 + 1) * 2 * Double.pi
            let radius = sqrt(rand(i * 53 + 9))
            let x = canopyCX + cos(angle) * radius * canopyRX * 0.96
            let y = canopyCY + sin(angle) * radius * canopyRY * 0.96
            let leafR = w * (0.016 + rand(i * 7 + 3) * 0.020) * (0.55 + 0.45 * t)
            let palette = rand(i * 91 + 6) < golden ? leafGolds : leafGreens
            context.fill(ellipse(cx: x, cy: y, rx: leafR, ry: leafR * 0.78),
                         with: .color(rgb(palette[i % palette.count]).opacity(isNight ? 0.92 : 0.95)))
        }

        // Spring blossom: arrives early, peaks around weeks 10-17, fades
        // as summer fruit takes over.
        let blossom = blossomAmount(week: week)
        if blossom > 0.02 {
            for i in 0..<Int(blossom * 70) {
                let angle = rand(i * 61 + 21) * 2 * Double.pi
                let radius = 0.35 + 0.65 * sqrt(rand(i * 43 + 8))
                let x = canopyCX + cos(angle) * radius * canopyRX
                let y = canopyCY + sin(angle) * radius * canopyRY
                let r = w * (0.008 + rand(i * 11 + 2) * 0.008)
                context.fill(ellipse(cx: x, cy: y, rx: r, ry: r),
                             with: .color(rgb(i % 3 == 0 ? 0xFFF0F3 : 0xF2B8C6).opacity(0.95)))
            }
        }

        // Fruit: small and green in summer, ripening to red-gold by week 40.
        let fruitAmount = min(max((week - 19) / 12, 0), 1)
        if fruitAmount > 0.02 {
            let ripe = min(max((week - 28) / 12, 0), 1)
            let fruitColor = rgb(0xA8C256).lerped(to: rgb(0xC93B2E), amount: ripe)
            for i in 0..<Int(4 + fruitAmount * 18) {
                let angle = rand(i * 71 + 31) * 2 * Double.pi
                let radius = 0.45 + 0.55 * sqrt(rand(i * 29 + 14))
                let x = canopyCX + cos(angle) * radius * canopyRX * 0.94
                let y = canopyCY + abs(sin(angle)) * radius * canopyRY * 0.8 + canopyRY * 0.08
                let r = w * (0.010 + fruitAmount * 0.010) * (0.8 + rand(i * 3 + 1) * 0.45)
                context.fill(ellipse(cx: x, cy: y, rx: r, ry: r), with: .color(fruitColor.color))
                context.fill(ellipse(cx: x - r * 0.2, cy: y - r * 0.28, rx: r * 0.28, ry: r * 0.28),
                             with: .color(Color.white.opacity(0.55)))
            }
        }

        // Drifting petals / golden leaves, frozen in place so the scene is
        // identical with Reduce Motion on.
        let driftAmount = max(blossom, golden)
        if driftAmount > 0.05 {
            let driftColor = golden > blossom ? rgb(0xE3B95C) : rgb(0xF2B8C6)
            for i in 0..<Int(driftAmount * 14) {
                let x = baseX + (rand(i * 83 + 17) - 0.5) * canopyRX * 2.5
                let y = canopyCY + canopyRY * (0.4 + rand(i * 47 + 5) * 1.5)
                let r = w * 0.008
                context.fill(ellipse(cx: x, cy: y, rx: r, ry: r * 0.6),
                             with: .color(driftColor.opacity(0.8)))
            }
        }
    }

    private static func blossomAmount(week: Double) -> Double {
        // Rises weeks 6-11, full bloom 11-17, gone by week 24.
        switch week {
        case ..<6: return 0
        case ..<11: return (week - 6) / 5
        case ..<17: return 1
        case ..<24: return 1 - (week - 17) / 7
        default: return 0
        }
    }
}
