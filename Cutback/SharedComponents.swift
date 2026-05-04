import SwiftUI

enum HabitKind: String, Codable {
    case cigarettes
    case coffee
}

struct CutbackLogoBadge: View {
    let size: CGFloat
    let backgroundColors: [Color]

    var body: some View {
        Image("Cutback logo")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .shadow(color: .black.opacity(0.14), radius: 14, y: 8)
    }
}

struct BrandMark: View {
    var foreground: Color = .black
    var accent: Color = .cbCoffeeAmber
    var size: CGFloat = 30

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.14, style: .continuous)
                .stroke(foreground.opacity(0.28), lineWidth: size * 0.08)
                .frame(width: size * 0.9, height: size * 0.9)

            ForEach(0..<4, id: \.self) { index in
                RoundedRectangle(cornerRadius: size * 0.1, style: .continuous)
                    .fill(index == 3 ? accent : foreground)
                    .frame(width: size * 0.22, height: size * 0.22)
                    .rotationEffect(.degrees(45))
                    .offset(position(for: index))
            }
        }
        .frame(width: size, height: size)
    }

    private func position(for index: Int) -> CGSize {
        switch index {
        case 0:
            return CGSize(width: -size * 0.18, height: -size * 0.18)
        case 1:
            return CGSize(width: size * 0.18, height: -size * 0.18)
        case 2:
            return CGSize(width: -size * 0.18, height: size * 0.18)
        default:
            return CGSize(width: size * 0.18, height: size * 0.18)
        }
    }
}

struct HabitIcon: View {
    let kind: HabitKind
    var foreground: Color = .black
    var size: CGFloat = 22

    var body: some View {
        ZStack {
            switch kind {
            case .cigarettes:
                cigaretteShape
            case .coffee:
                coffeeShape
            }
        }
        .frame(width: size, height: size)
        .foregroundStyle(foreground)
    }

    private var cigaretteShape: some View {
        ZStack(alignment: .trailing) {
            RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
                .fill(foreground)
                .frame(width: size * 0.86, height: size * 0.26)

            RoundedRectangle(cornerRadius: size * 0.12, style: .continuous)
                .fill(Color.cbCigaretteCoral.opacity(0.95))
                .frame(width: size * 0.18, height: size * 0.26)
                .offset(x: size * 0.02)

            Rectangle()
                .fill(Color(hex: "F4D7B8"))
                .frame(width: size * 0.09, height: size * 0.26)
                .offset(x: -size * 0.08)

            Rectangle()
                .fill(Color(hex: "E9B38E"))
                .frame(width: size * 0.03, height: size * 0.26)
                .offset(x: -size * 0.13)
        }
        .rotationEffect(.degrees(-10))
    }

    private var coffeeShape: some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: size * 0.16, style: .continuous)
                .stroke(foreground, lineWidth: size * 0.12)
                .frame(width: size * 0.62, height: size * 0.46)
                .offset(y: size * 0.04)

            Circle()
                .stroke(foreground, lineWidth: size * 0.1)
                .frame(width: size * 0.22, height: size * 0.22)
                .offset(x: size * 0.31, y: size * 0.02)

            RoundedRectangle(cornerRadius: size * 0.08, style: .continuous)
                .fill(foreground)
                .frame(width: size * 0.78, height: size * 0.08)
                .offset(y: size * 0.34)

            HStack(spacing: size * 0.08) {
                Capsule().fill(foreground).frame(width: size * 0.08, height: size * 0.28)
                Capsule().fill(foreground).frame(width: size * 0.08, height: size * 0.36)
                Capsule().fill(foreground).frame(width: size * 0.08, height: size * 0.24)
            }
            .offset(y: -size * 0.22)
            .opacity(0.9)
        }
    }
}

struct AppBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "F7F4EE"), Color(hex: "F4EFE5"), Color(hex: "EEF4ED")],
                startPoint: .top,
                endPoint: .bottom
            )

            Circle()
                .fill(Color.cbBrandPurple.opacity(0.16))
                .frame(width: 320, height: 320)
                .blur(radius: 55)
                .offset(x: 150, y: -280)

            Circle()
                .fill(Color.cbBrandBlue.opacity(0.12))
                .frame(width: 360, height: 360)
                .blur(radius: 60)
                .offset(x: -150, y: 350)

            Circle()
                .fill(Color.cbCoffeeAmber.opacity(0.12))
                .frame(width: 240, height: 240)
                .blur(radius: 45)
                .offset(x: 170, y: 240)

            VStack(spacing: 28) {
                ForEach(0..<16, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 999, style: .continuous)
                        .fill(.white.opacity(0.22))
                        .frame(height: 1)
                }
            }
            .padding(.horizontal, 24)
            .rotationEffect(.degrees(-8))
            .blendMode(.softLight)
        }
    }
}

struct BrandHero: View {
    let symbol: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 14) {
            if symbol == "brand.mark" {
                Image("Cutback logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 96, height: 96)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: .black.opacity(0.18), radius: 24, y: 12)
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [.cbBrandPurple, .cbBrandPink],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 96, height: 96)

                    Image(systemName: symbol)
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(.black)
                }
                .shadow(color: .purple.opacity(0.24), radius: 24, y: 12)
            }

            Text(title)
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
                .foregroundStyle(.black)

            Text(subtitle)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 10)
    }
}

struct FeatureCard: View {
    let icon: String
    let colors: [Color]
    let title: String
    let subtitle: String

    var body: some View {
        SurfaceCard(shadowColor: colors.first?.opacity(0.12) ?? Color.black.opacity(0.08)) {
            HStack(alignment: .top, spacing: 16) {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 56, height: 56)
                    .overlay {
                        Image(systemName: icon)
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(.black)
                    }

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 17, weight: .semibold))
                    Text(subtitle)
                        .font(.system(size: 14, weight: .regular))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()
            }
        }
    }
}

struct TrackingOptionCard: View {
    let title: String
    let subtitle: String
    let habit: HabitKind
    let colors: [Color]
    let isSelected: Bool
    var compact: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: compact ? 12 : 14) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(isSelected ? Color.white.opacity(0.26) : Color.gray.opacity(0.1))
                    .frame(width: compact ? 64 : 74, height: compact ? 64 : 74)
                    .overlay {
                        HabitIcon(
                            kind: habit,
                            foreground: isSelected ? .black : (colors.first ?? .primary),
                            size: compact ? 26 : 30
                        )
                    }

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: compact ? 18 : 19, weight: .bold))
                    Text(subtitle)
                        .font(.system(size: compact ? 14 : 15, weight: .semibold))
                        .foregroundStyle(isSelected ? .black.opacity(0.8) : .secondary)
                }

                Spacer()

                Circle()
                    .fill(isSelected ? .white : Color.gray.opacity(0.18))
                    .frame(width: compact ? 34 : 38, height: compact ? 34 : 38)
                    .overlay {
                        if isSelected {
                            Image(systemName: "checkmark")
                                .font(.system(size: compact ? 16 : 18, weight: .bold))
                                .foregroundStyle(.black)
                        }
                    }
            }
            .padding(compact ? 16 : 20)
            .background(
                RoundedRectangle(cornerRadius: compact ? 24 : 28, style: .continuous)
                    .fill(
                        isSelected
                        ? AnyShapeStyle(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                        : AnyShapeStyle(Color.white)
                    )
            )
            .overlay {
                RoundedRectangle(cornerRadius: compact ? 24 : 28, style: .continuous)
                    .stroke(isSelected ? Color.clear : Color.gray.opacity(0.12), lineWidth: 1.5)
            }
            .shadow(color: .black.opacity(0.08), radius: 20, y: 8)
        }
        .buttonStyle(.plain)
    }
}

struct GoalEditorCard: View {
    let title: String
    let subtitle: String
    let habit: HabitKind
    @Binding var value: Int
    let accent: Color
    let range: ClosedRange<Int>

    var body: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(accent.gradient)
                        .frame(width: 48, height: 48)
                        .overlay {
                            HabitIcon(kind: habit, size: 24)
                        }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 18, weight: .bold))
                        Text(subtitle)
                            .font(.system(size: 13, weight: .regular))
                            .foregroundStyle(.secondary)
                    }
                }

                HStack {
                    stepperButton(symbol: "minus", enabled: value > range.lowerBound) {
                        value = max(range.lowerBound, value - 1)
                    }

                    Spacer()

                    Text("\(value)")
                        .font(.system(size: 48, weight: .black))
                        .foregroundStyle(accent)

                    Spacer()

                    stepperButton(symbol: "plus", enabled: value < range.upperBound, filled: true) {
                        value = min(range.upperBound, value + 1)
                    }
                }
            }
        }
    }

    private func stepperButton(symbol: String, enabled: Bool, filled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.black)
                .frame(width: 50, height: 50)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(filled ? AnyShapeStyle(accent.gradient) : AnyShapeStyle(Color.gray.opacity(0.1)))
                )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
    }
}

struct HabitDashboardCard: View {
    let title: String
    let habit: HabitKind
    let count: Int
    let goal: Int
    let lifetimeTotal: Int
    let weekTotal: Int
    let weekAverage: Double
    let gradient: [Color]
    let textColor: Color
    let onAdd: () -> Void
    var unitPriceLabel: String? = nil
    var weekSpendingLabel: String? = nil
    var averageSpendingLabel: String? = nil
    var totalSpendingLabel: String? = nil

    private var cardHeight: CGFloat {
        hasSpendingMetrics ? 360 : 300
    }

    private var hasSpendingMetrics: Bool {
        unitPriceLabel != nil || weekSpendingLabel != nil || averageSpendingLabel != nil || totalSpendingLabel != nil
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(gradient.count > 1 ? gradient[1] : (gradient.first ?? .clear))

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [textColor == .white ? .white.opacity(0.14) : .white.opacity(0.08), .clear],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                )

            patternView

            HStack(alignment: .top, spacing: 20) {
                VStack(alignment: .leading, spacing: 18) {
                    Text(title)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(textColor)

                    HStack(alignment: .lastTextBaseline, spacing: 6) {
                        Text("\(count)")
                            .font(.system(size: 64, weight: .black))
                            .foregroundStyle(textColor)
                        Text("/\(goal)")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(textColor.opacity(0.7))
                    }

                    Text(progressLabel)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(textColor.opacity(0.95))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(textColor.opacity(0.12), in: Capsule())

                    HStack(spacing: 10) {
                        weeklyChip(
                            label: "Week",
                            value: "\(weekTotal)"
                        )
                        weeklyChip(
                            label: "Avg",
                            value: weekAverage.formatted(.number.precision(.fractionLength(1)))
                        )
                        weeklyChip(
                            label: "Total",
                            value: "\(lifetimeTotal)"
                        )
                    }

                }

                Spacer(minLength: 0)
            }
            .padding(24)

            VStack {
                Spacer()
                HStack {
                    Spacer()
                    VStack(alignment: .trailing, spacing: 12) {
                        if hasSpendingMetrics {
                            spendingMetricsGrid
                        }

                        progressUnitGrid

                        SmallGlassButton(systemImage: "plus", action: onAdd)
                    }
                }
                .padding(.trailing, 24)
                .padding(.bottom, 24)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: cardHeight)
    }

    private var spendingMetricItems: [(label: String, value: String)] {
        var items: [(label: String, value: String)] = []
        if let unitPriceLabel {
            items.append((label: "Price", value: unitPriceLabel))
        }
        if let weekSpendingLabel {
            items.append((label: "Week Spent", value: weekSpendingLabel))
        }
        if let averageSpendingLabel {
            items.append((label: "Avg Spend", value: averageSpendingLabel))
        }
        if let totalSpendingLabel {
            items.append((label: "Total Spent", value: totalSpendingLabel))
        }
        return items
    }

    private var spendingMetricsGrid: some View {
        LazyVGrid(
            columns: [
                GridItem(.fixed(92), spacing: 8),
                GridItem(.fixed(92), spacing: 8)
            ],
            alignment: .trailing,
            spacing: 8
        ) {
            ForEach(Array(spendingMetricItems.enumerated()), id: \.offset) { _, item in
                weeklyChip(label: item.label, value: item.value)
            }
        }
        .frame(width: 192, alignment: .trailing)
    }

    @ViewBuilder
    private var patternView: some View {
        switch habit {
        case .cigarettes:
            ZStack(alignment: .topLeading) {
                Circle()
                    .strokeBorder(textColor.opacity(0.18), lineWidth: 6)
                    .frame(width: 170, height: 170)
                    .offset(x: -48, y: 64)

                Capsule()
                    .fill(textColor.opacity(0.10))
                    .frame(width: 164, height: 40)
                    .rotationEffect(.degrees(-16))
                    .offset(x: 150, y: 44)

                Capsule()
                    .fill(textColor.opacity(0.08))
                    .frame(width: 126, height: 28)
                    .rotationEffect(.degrees(-16))
                    .offset(x: 168, y: 88)

                HStack(spacing: 10) {
                    Capsule().fill(textColor.opacity(0.10)).frame(width: 40, height: 10)
                    Capsule().fill(textColor.opacity(0.08)).frame(width: 28, height: 10)
                    Capsule().fill(textColor.opacity(0.10)).frame(width: 36, height: 10)
                }
                .rotationEffect(.degrees(-16))
                .offset(x: 170, y: 132)
            }
        case .coffee:
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 44, style: .continuous)
                    .strokeBorder(textColor.opacity(0.16), lineWidth: 5)
                    .frame(width: 136, height: 168)
                    .rotationEffect(.degrees(-10))
                    .offset(x: -16, y: 92)

                VStack(spacing: 12) {
                    Capsule().fill(textColor.opacity(0.12)).frame(width: 80, height: 10)
                    Capsule().fill(textColor.opacity(0.10)).frame(width: 58, height: 10)
                    Capsule().fill(textColor.opacity(0.08)).frame(width: 72, height: 10)
                }
                .rotationEffect(.degrees(-22))
                .offset(x: 164, y: 50)

                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(textColor.opacity(0.08))
                    .frame(width: 92, height: 54)
                    .offset(x: 182, y: 118)
            }
        }
    }

    @ViewBuilder
    private var progressUnitGrid: some View {
        switch habit {
        case .cigarettes:
            LazyVGrid(
                columns: [
                    GridItem(.fixed(44), spacing: 8),
                    GridItem(.fixed(44), spacing: 8),
                    GridItem(.fixed(44), spacing: 8)
                ],
                alignment: .trailing,
                spacing: 8
            ) {
                ForEach(0..<goal, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(textColor.opacity(index < count ? 0.18 : 0.08))
                        .frame(width: 44, height: 36)
                        .overlay {
                            HabitIcon(
                                kind: .cigarettes,
                                foreground: textColor,
                                size: 24
                            )
                            .opacity(index < count ? 1 : 0.48)
                        }
                }
            }
            .frame(width: 148)
        case .coffee:
            LazyVGrid(
                columns: [
                    GridItem(.fixed(40), spacing: 8),
                    GridItem(.fixed(40), spacing: 8),
                    GridItem(.fixed(40), spacing: 8)
                ],
                alignment: .trailing,
                spacing: 8
            ) {
                ForEach(0..<goal, id: \.self) { index in
                    Circle()
                        .fill(textColor.opacity(index < count ? 0.18 : 0.08))
                        .frame(width: 40, height: 40)
                        .overlay {
                            HabitIcon(
                                kind: .coffee,
                                foreground: textColor,
                                size: 21
                            )
                            .opacity(index < count ? 1 : 0.48)
                        }
                }
            }
            .frame(width: 136)
        }
    }

    private func weeklyChip(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .opacity(0.72)
            Text(value)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .monospacedDigit()
        }
        .foregroundStyle(textColor)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(textColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var progressLabel: String {
        switch Double(count) / Double(max(goal, 1)) {
        case 0:
            return "Fresh start"
        case ..<0.5:
            return "Within target"
        case ..<1:
            return "Approaching limit"
        case 1:
            return "At daily limit"
        default:
            return "Limit exceeded"
        }
    }
}

struct MenuRow: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let colors: [Color]
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SurfaceCard {
                HStack(spacing: 14) {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 48, height: 48)
                        .overlay {
                            Image(systemName: systemImage)
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(.black)
                        }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(title)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.primary)
                        Text(subtitle)
                            .font(.system(size: 13, weight: .regular))
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.black)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

struct PremiumBadge: View {
    var small = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "crown.fill")
                .font(.system(size: small ? 9 : 11, weight: .bold))
            if !small {
                Text("PRO")
                    .font(.system(size: 10, weight: .heavy))
            }
        }
        .foregroundStyle(Color(hex: "A26C1A"))
        .padding(.horizontal, small ? 6 : 8)
        .padding(.vertical, small ? 4 : 5)
        .background(Color(hex: "FFE680").opacity(0.6), in: Capsule())
    }
}

struct SurfaceCard<Content: View>: View {
    var background: AnyShapeStyle = AnyShapeStyle(
        LinearGradient(colors: [Color.white, Color.white.opacity(0.95)], startPoint: .top, endPoint: .bottom)
    )
    var borderColor: Color = Color.white.opacity(0.8)
    var shadowColor: Color = Color.black.opacity(0.08)
    @ViewBuilder let content: Content

    init(
        background: AnyShapeStyle = AnyShapeStyle(
            LinearGradient(colors: [Color.white, Color.white.opacity(0.95)], startPoint: .top, endPoint: .bottom)
        ),
        borderColor: Color = Color.white.opacity(0.8),
        shadowColor: Color = Color.black.opacity(0.08),
        @ViewBuilder content: () -> Content
    ) {
        self.background = background
        self.borderColor = borderColor
        self.shadowColor = shadowColor
        self.content = content()
    }

    var body: some View {
        content
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            }
            .shadow(color: shadowColor, radius: 22, y: 10)
    }
}

struct EdgeSection<Content: View>: View {
    var background: AnyShapeStyle = AnyShapeStyle(
        LinearGradient(colors: [Color.white, Color.white.opacity(0.96)], startPoint: .top, endPoint: .bottom)
    )
    var dividerColor: Color = Color.black.opacity(0.06)
    var contentPadding = EdgeInsets(top: 22, leading: 20, bottom: 22, trailing: 20)
    @ViewBuilder let content: Content

    init(
        background: AnyShapeStyle = AnyShapeStyle(
            LinearGradient(colors: [Color.white, Color.white.opacity(0.96)], startPoint: .top, endPoint: .bottom)
        ),
        dividerColor: Color = Color.black.opacity(0.06),
        contentPadding: EdgeInsets = EdgeInsets(top: 22, leading: 20, bottom: 22, trailing: 20),
        @ViewBuilder content: () -> Content
    ) {
        self.background = background
        self.dividerColor = dividerColor
        self.contentPadding = contentPadding
        self.content = content()
    }

    var body: some View {
        content
            .padding(contentPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background, in: Rectangle())
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(dividerColor)
                    .frame(height: 1)
            }
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(dividerColor)
                    .frame(height: 1)
            }
    }
}

struct ReadableContent<Content: View>: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    let maxWidth: CGFloat
    var alignment: Alignment = .leading
    @ViewBuilder let content: Content

    init(maxWidth: CGFloat, alignment: Alignment = .leading, @ViewBuilder content: () -> Content) {
        self.maxWidth = maxWidth
        self.alignment = alignment
        self.content = content()
    }

    var body: some View {
        content
            .frame(
                maxWidth: horizontalSizeClass == .regular ? maxWidth : .infinity,
                alignment: alignment
            )
            .frame(maxWidth: .infinity, alignment: .center)
    }
}

struct SmallGlassButton: View {
    let systemImage: String
    var action: () -> Void = {}

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.primary)
                .frame(width: 42, height: 42)
                .background(.white.opacity(0.95), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: .black.opacity(0.12), radius: 10, y: 5)
        }
        .buttonStyle(.plain)
    }
}

struct PrimaryButton: View {
    let title: String
    let systemImage: String
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(title)
                Image(systemName: systemImage)
            }
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                LinearGradient(
                    colors: isEnabled
                        ? [Color(hex: "202428"), Color(hex: "101214")]
                        : [Color.gray.opacity(0.42), Color.gray.opacity(0.36)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
            .overlay(alignment: .top) {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [.white.opacity(0.12), .clear],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
                    .padding(1)
            }
            .shadow(color: isEnabled ? .black.opacity(0.18) : .clear, radius: 18, y: 8)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.7)
    }
}

struct SecondaryTextButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(.black.opacity(0.42))
            .buttonStyle(.plain)
    }
}
