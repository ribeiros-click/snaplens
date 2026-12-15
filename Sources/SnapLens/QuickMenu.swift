import SwiftUI
import AppKit

extension QuickMenuStyle {
    var title: String {
        switch self {
        case .grid: return L("Grade")
        case .ring: return L("Anel")
        case .pie: return L("Pizza")
        }
    }
}

extension ShortcutAction {
    /// Itens do menu rápido, na ordem das teclas 1–9.
    static let quickMenuItems: [ShortcutAction] = [.region, .anonymous, .full, .ocr, .describe, .lens, .qr, .record, .history]

    func shortTitle(recording: Bool) -> String {
        switch self {
        case .region: return L("Seleção")
        case .anonymous: return L("Anônimo")
        case .full: return L("Tela inteira")
        case .ocr: return L("Copiar texto")
        case .describe: return L("Descrever")
        case .lens: return L("Google Lens")
        case .qr: return L("QR Code")
        case .record: return recording ? L("Parar") : L("Gravar")
        case .history: return L("Biblioteca")
        case .menu: return L("Menu rápido")
        }
    }

    func symbol(recording: Bool) -> String {
        switch self {
        case .region: return "crop"
        case .anonymous: return "eye.slash"
        case .full: return "display"
        case .ocr: return "text.viewfinder"
        case .describe: return "sparkles"
        case .lens: return "magnifyingglass"
        case .qr: return "qrcode.viewfinder"
        case .record: return recording ? "stop.circle" : "record.circle"
        case .history: return "books.vertical"
        case .menu: return "circle.grid.3x3"
        }
    }
}

private final class QuickMenuPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

/// Menu flutuante aberto por atalho no ponto do mouse. Teclas 1–9 escolhem, Esc ou clique fora fecha.
@MainActor
enum QuickMenu {
    private static var panel: NSPanel?
    private static var monitors: [Any] = []
    private static var resignToken: NSObjectProtocol?

    static var isOpen: Bool { panel != nil }
    static var style: QuickMenuStyle { QuickMenuStyle(stored: UserDefaults.standard.string(forKey: QuickMenuStyle.defaultsKey)) }

    static func toggle(recording: Bool, onPick: @escaping (ShortcutAction) -> Void) {
        if isOpen { close(); return }
        show(recording: recording, onPick: onPick)
    }

    static func show(recording: Bool, onPick: @escaping (ShortcutAction) -> Void) {
        close()
        let items = ShortcutAction.quickMenuItems
        let style = self.style
        let pick: (ShortcutAction) -> Void = { action in
            close()
            Trace.log("quickMenu: \(action.rawValue)")
            // Espera o painel sumir para ele não aparecer na captura.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { onPick(action) }
        }
        let view = QuickMenuView(style: style, items: items, recording: recording, onPick: pick, onCancel: close)
        let host = NSHostingView(rootView: view)
        let size = host.fittingSize
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main ?? NSScreen.screens[0]
        let origin = QuickMenuLayout.panelOrigin(mouse: mouse, size: size, visible: screen.visibleFrame, centered: style != .grid)

        let p = QuickMenuPanel(contentRect: NSRect(origin: origin, size: size),
                               styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = style == .grid
        p.level = .popUpMenu
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        p.isReleasedWhenClosed = false
        p.contentView = host
        panel = p
        p.makeKeyAndOrderFront(nil)
        Trace.log("quickMenu: aberto estilo=\(style.rawValue)")

        monitors.append(NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            guard panel != nil else { return event }
            if event.keyCode == 53 { close(); return nil } // Esc
            if event.keyCode == 36 || event.keyCode == 76 { pick(items[0]); return nil } // Return: primeira opção
            if let i = QuickMenuLayout.index(forKey: event.charactersIgnoringModifiers ?? "", count: items.count) {
                pick(items[i]); return nil
            }
            return event
        } as Any)
        monitors.append(NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { _ in
            MainActor.assumeIsolated { close() }
        } as Any)
        resignToken = NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification, object: p, queue: .main) { _ in
            MainActor.assumeIsolated { close() }
        }
    }

    static func close() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors.removeAll()
        if let t = resignToken { NotificationCenter.default.removeObserver(t); resignToken = nil }
        guard let p = panel else { return }
        panel = nil
        p.orderOut(nil)
    }
}

struct QuickMenuView: View {
    let style: QuickMenuStyle
    let items: [ShortcutAction]
    let recording: Bool
    var onPick: (ShortcutAction) -> Void
    var onCancel: () -> Void
    @State private var hovered: Int?

    var body: some View {
        switch style {
        case .grid: grid
        case .ring: ring
        case .pie: pie
        }
    }

    // MARK: Grade (padrão)

    private var grid: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("SnapLens").font(.caption).foregroundStyle(.secondary).padding(.leading, 4)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(100), spacing: 4), count: 3), spacing: 4) {
                ForEach(Array(items.enumerated()), id: \.offset) { i, a in
                    Button { onPick(a) } label: {
                        VStack(spacing: 6) {
                            Image(systemName: a.symbol(recording: recording)).font(.system(size: 22))
                            Text(a.shortTitle(recording: recording)).font(.system(size: 11)).lineLimit(1)
                        }
                        .frame(width: 100, height: 70)
                        .background(RoundedRectangle(cornerRadius: 8).fill(hovered == i ? Color.accentColor.opacity(0.18) : .clear))
                        .overlay(alignment: .topTrailing) {
                            Text("\(i + 1)").font(.system(size: 10)).foregroundStyle(.tertiary).padding(5)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(hovered == i ? Color.accentColor : .primary)
                    .onHover { hovered = $0 ? i : (hovered == i ? nil : hovered) }
                    .help(a.title)
                }
            }
        }
        .padding(10)
        .background(VisualEffect().clipShape(RoundedRectangle(cornerRadius: 14)))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.primary.opacity(0.12), lineWidth: 0.5))
    }

    // MARK: Anel

    private static let ringSize: CGFloat = 330, ringRadius: CGFloat = 118

    private var ring: some View {
        let c = CGPoint(x: Self.ringSize / 2, y: Self.ringSize / 2)
        return ZStack {
            Button(action: onCancel) {
                Image(systemName: "xmark").font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
                    .frame(width: 34, height: 34).background(Circle().fill(.regularMaterial))
            }
            .buttonStyle(.plain).position(c)
            ForEach(Array(items.enumerated()), id: \.offset) { i, a in
                let p = QuickMenuLayout.ringPoint(index: i, count: items.count, radius: Self.ringRadius, center: c)
                Button { onPick(a) } label: {
                    VStack(spacing: 4) {
                        Image(systemName: a.symbol(recording: recording)).font(.system(size: 21))
                            .frame(width: 50, height: 50)
                            .background(Circle().fill(hovered == i ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.regularMaterial)))
                            .overlay(Circle().stroke(Color.primary.opacity(0.15), lineWidth: 0.5))
                            .foregroundStyle(hovered == i ? Color.white : .primary)
                            .scaleEffect(hovered == i ? 1.1 : 1)
                        Text(a.shortTitle(recording: recording)).font(.system(size: 11)).lineLimit(1)
                            .padding(.horizontal, 6).padding(.vertical, 1)
                            .background(Capsule().fill(.regularMaterial))
                    }
                    .frame(width: 92)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .onHover { hovered = $0 ? i : (hovered == i ? nil : hovered) }
                .position(x: p.x, y: p.y + 9)
                .help(a.title)
            }
        }
        .frame(width: Self.ringSize, height: Self.ringSize)
        .animation(.easeOut(duration: 0.1), value: hovered)
    }

    // MARK: Pizza

    private static let pieOuter: CGFloat = 140, pieInner: CGFloat = 50

    private var pie: some View {
        let size = Self.pieOuter * 2
        let c = CGPoint(x: Self.pieOuter, y: Self.pieOuter)
        let n = items.count
        return ZStack {
            ForEach(0..<n, id: \.self) { i in
                PieSlice(index: i, count: n, inner: Self.pieInner, outer: Self.pieOuter)
                    .fill(hovered == i ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.regularMaterial))
                PieSlice(index: i, count: n, inner: Self.pieInner, outer: Self.pieOuter)
                    .stroke(Color.primary.opacity(0.12), lineWidth: 0.5)
                let p = QuickMenuLayout.ringPoint(index: i, count: n, radius: (Self.pieInner + Self.pieOuter) / 2, center: c)
                Image(systemName: items[i].symbol(recording: recording)).font(.system(size: 20))
                    .foregroundStyle(hovered == i ? Color.white : .primary)
                    .position(p)
            }
            Circle().fill(.regularMaterial).frame(width: Self.pieInner * 2 - 8, height: Self.pieInner * 2 - 8)
                .overlay(
                    Text(hovered.map { items[$0].shortTitle(recording: recording) } ?? L("Escolha"))
                        .font(.system(size: 11, weight: hovered == nil ? .regular : .medium))
                        .foregroundStyle(hovered == nil ? .secondary : .primary)
                        .multilineTextAlignment(.center).padding(4)
                )
        }
        .frame(width: size, height: size)
        .contentShape(Circle())
        .onContinuousHover { phase in
            switch phase {
            case .active(let pt): hovered = QuickMenuLayout.pieIndex(at: pt, center: c, inner: Self.pieInner, outer: Self.pieOuter, count: n)
            case .ended: hovered = nil
            }
        }
        .onTapGesture { location in
            if let i = QuickMenuLayout.pieIndex(at: location, center: c, inner: Self.pieInner, outer: Self.pieOuter, count: n) {
                onPick(items[i])
            } else { onCancel() }
        }
    }
}

private struct PieSlice: Shape {
    let index: Int, count: Int
    let inner: CGFloat, outer: CGFloat

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let step = 360.0 / Double(count), gap = 0.8
        let start = Angle(degrees: -90 + Double(index) * step - step / 2 + gap)
        let end = Angle(degrees: -90 + Double(index) * step + step / 2 - gap)
        var p = Path()
        p.addArc(center: c, radius: outer, startAngle: start, endAngle: end, clockwise: false)
        p.addArc(center: c, radius: inner, startAngle: end, endAngle: start, clockwise: true)
        p.closeSubpath()
        return p
    }
}

private struct VisualEffect: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = .popover
        v.state = .active
        v.blendingMode = .behindWindow
        return v
    }
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
