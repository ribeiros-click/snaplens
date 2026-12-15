import CoreGraphics

/// Estilo do menu rápido (atalho que abre as opções onde está o mouse). Padrão: grade.
enum QuickMenuStyle: String, CaseIterable, Identifiable {
    case grid, ring, pie
    var id: String { rawValue }
    static let defaultsKey = "quickMenu.style"
    static let `default`: QuickMenuStyle = .grid

    init(stored: String?) { self = stored.flatMap(QuickMenuStyle.init(rawValue:)) ?? .default }
}

/// Geometria do menu rápido, sem tela (testável). Coordenadas com y para baixo, como no SwiftUI.
enum QuickMenuLayout {
    /// Posição do item `index` num círculo, começando no topo e seguindo no sentido horário.
    static func ringPoint(index: Int, count: Int, radius: CGFloat, center: CGPoint) -> CGPoint {
        let a = -Double.pi / 2 + Double(index) * 2 * Double.pi / Double(max(count, 1))
        return CGPoint(x: center.x + radius * CGFloat(cos(a)), y: center.y + radius * CGFloat(sin(a)))
    }

    /// Fatia da pizza sob o ponto (o item 0 fica no topo, centrado), ou nil fora do anel.
    static func pieIndex(at p: CGPoint, center: CGPoint, inner: CGFloat, outer: CGFloat, count: Int) -> Int? {
        guard count > 0 else { return nil }
        let dx = Double(p.x - center.x), dy = Double(p.y - center.y)
        let d = (dx * dx + dy * dy).squareRoot()
        guard d >= Double(inner), d <= Double(outer) else { return nil }
        let step = 2 * Double.pi / Double(count)
        var a = atan2(dy, dx) + Double.pi / 2 + step / 2      // 0 = início da fatia do topo
        a = a.truncatingRemainder(dividingBy: 2 * Double.pi)
        if a < 0 { a += 2 * Double.pi }
        return min(Int(a / step), count - 1)
    }

    /// Origem (canto inferior esquerdo, coordenadas do AppKit) do painel junto ao mouse, sem sair da área visível.
    /// A grade abre com o canto superior esquerdo no mouse; anel e pizza abrem centrados no mouse.
    static func panelOrigin(mouse: CGPoint, size: CGSize, visible: CGRect, centered: Bool) -> CGPoint {
        var x = centered ? mouse.x - size.width / 2 : mouse.x
        var y = centered ? mouse.y - size.height / 2 : mouse.y - size.height
        x = min(max(x, visible.minX), visible.maxX - size.width)
        y = min(max(y, visible.minY), visible.maxY - size.height)
        return CGPoint(x: x, y: y)
    }

    /// Teclas 1–9 escolhem o item correspondente.
    static func index(forKey chars: String, count: Int) -> Int? {
        guard chars.count == 1, let n = Int(chars), n >= 1, n <= min(count, 9) else { return nil }
        return n - 1
    }
}
