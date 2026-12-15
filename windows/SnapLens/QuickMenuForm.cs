using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.Runtime.InteropServices;
using static SnapLens.Loc;

namespace SnapLens;

/// Menu flutuante aberto por atalho no ponto do mouse (equivalente ao QuickMenu.swift).
/// Janela em camadas (transparência por pixel) para o anel e a pizza terem bordas suaves.
/// Teclas 1–9 escolhem, Enter escolhe a primeira opção, Esc ou clique fora fecha.
public sealed class QuickMenuForm : Form
{
    private static QuickMenuForm? current;
    public static bool IsOpen => current != null;

    public static void Toggle(bool recording, Action<ShortcutAction> onPick)
    {
        if (current != null) { current.Close(); return; }
        var style = QuickMenuLayout.ParseStyle(Settings.Data.QuickMenu);
        var f = new QuickMenuForm(style, recording, onPick);
        current = f;
        f.FormClosed += (_, _) => { if (current == f) current = null; };
        f.Show();
        f.Activate();
        OverlayForm.SetForegroundWindow(f.Handle);
        Trace.Log($"quickMenu: aberto estilo={style}");
    }

    public static string ShortTitle(ShortcutAction a, bool recording) => a switch
    {
        ShortcutAction.region => L("Seleção"),
        ShortcutAction.anonymous => L("Anônimo"),
        ShortcutAction.full => L("Tela inteira"),
        ShortcutAction.ocr => L("Copiar texto"),
        ShortcutAction.describe => L("Descrever"),
        ShortcutAction.lens => L("Google Lens"),
        ShortcutAction.qr => L("QR Code"),
        ShortcutAction.record => recording ? L("Parar") : L("Gravar"),
        ShortcutAction.history => L("Biblioteca"),
        _ => L("Menu rápido"),
    };

    private static string Glyph(ShortcutAction a, bool recording) => a switch
    {
        ShortcutAction.region => Icons.Select,
        ShortcutAction.anonymous => Icons.Eye,
        ShortcutAction.full => Icons.Screen,
        ShortcutAction.ocr => Icons.Text,
        ShortcutAction.describe => Icons.Sparkle,
        ShortcutAction.lens => Icons.Search,
        ShortcutAction.qr => "",                     // QRCode
        ShortcutAction.record => recording ? "" : Icons.Record, // Stop
        ShortcutAction.history => "",                // Library
        _ => Icons.Settings,
    };

    // Tamanhos lógicos (96 dpi); multiplicados pela escala do monitor.
    private const float CellW = 100, CellH = 70, GridPad = 10, GridHeader = 22, Gap = 4;
    private const float RingSize = 330, RingRadius = 118, Bubble = 50;
    private const float PieOuter = 140, PieInner = 50;

    private readonly QuickMenuStyle style;
    private readonly bool recording;
    private readonly Action<ShortcutAction> onPick;
    private readonly ShortcutAction[] items = Shortcuts.QuickMenuItems;
    private readonly bool dark = Icons.AppsAreDark();
    private readonly float scale;
    private readonly SizeF logical;
    private int? hovered;
    private bool picked;

    private QuickMenuForm(QuickMenuStyle style, bool recording, Action<ShortcutAction> onPick)
    {
        this.style = style;
        this.recording = recording;
        this.onPick = onPick;
        FormBorderStyle = FormBorderStyle.None;
        ShowInTaskbar = false;
        StartPosition = FormStartPosition.Manual;
        TopMost = true;
        KeyPreview = true;

        var mouse = Cursor.Position;
        var screen = Screen.FromPoint(mouse);
        scale = MonitorScale(mouse);
        logical = style switch
        {
            QuickMenuStyle.grid => new SizeF(GridPad * 2 + CellW * 3 + Gap * 2, GridPad * 2 + GridHeader + CellH * 3 + Gap * 2),
            QuickMenuStyle.ring => new SizeF(RingSize, RingSize),
            _ => new SizeF(PieOuter * 2 + 2, PieOuter * 2 + 2),
        };
        var size = new Size((int)Math.Ceiling(logical.Width * scale), (int)Math.Ceiling(logical.Height * scale));
        Bounds = new Rectangle(QuickMenuLayout.PanelOrigin(mouse, size, screen.WorkingArea, style != QuickMenuStyle.grid), size);
    }

    protected override CreateParams CreateParams
    {
        get
        {
            var cp = base.CreateParams;
            cp.ExStyle |= 0x00080000 /* WS_EX_LAYERED */ | 0x00000080 /* WS_EX_TOOLWINDOW */;
            return cp;
        }
    }

    protected override void OnShown(EventArgs e) { base.OnShown(e); Render(); }
    protected override void OnDeactivate(EventArgs e) { base.OnDeactivate(e); if (!picked) Close(); }

    protected override void OnKeyDown(KeyEventArgs e)
    {
        if (e.KeyCode == Keys.Escape) { Close(); return; }
        if (e.KeyCode == Keys.Enter) { Pick(0); return; }
        if (QuickMenuLayout.IndexForKey(e.KeyValue, items.Length) is int i) Pick(i);
    }

    protected override void OnMouseMove(MouseEventArgs e)
    {
        var h = HitTest(e.Location);
        var next = h is >= 0 ? h : null;
        if (next != hovered) { hovered = next; Render(); }
        Cursor = next != null || h == -1 ? Cursors.Hand : Cursors.Default;
    }

    protected override void OnMouseLeave(EventArgs e) { if (hovered != null) { hovered = null; Render(); } }

    protected override void OnMouseClick(MouseEventArgs e)
    {
        var h = HitTest(e.Location);
        if (h is int i && i >= 0) Pick(i);
        else if (h == -1 || style != QuickMenuStyle.grid) Close();
    }

    private void Pick(int i)
    {
        if (picked || i < 0 || i >= items.Length) return;
        picked = true;
        var action = items[i];
        Trace.Log($"quickMenu: {action}");
        Close();
        // Espera o menu sumir para ele não aparecer na captura.
        var t = new System.Windows.Forms.Timer { Interval = 120 };
        t.Tick += (_, _) => { t.Stop(); t.Dispose(); onPick(action); };
        t.Start();
    }

    /// Índice do item sob o ponto (pixels da janela); -1 = botão de fechar do anel; null = nada.
    private int? HitTest(Point px)
    {
        var p = new PointF(px.X / scale, px.Y / scale);
        switch (style)
        {
            case QuickMenuStyle.grid:
                for (int i = 0; i < items.Length; i++) if (GridCell(i).Contains(p)) return i;
                return null;
            case QuickMenuStyle.ring:
                var c = new PointF(RingSize / 2, RingSize / 2);
                if (Dist(p, c) <= 18) return -1;
                for (int i = 0; i < items.Length; i++)
                {
                    var b = QuickMenuLayout.RingPoint(i, items.Length, RingRadius, c);
                    if (Dist(p, b) <= Bubble / 2 + 2 || new RectangleF(b.X - 44, b.Y + Bubble / 2, 88, 22).Contains(p)) return i;
                }
                return null;
            default:
                return QuickMenuLayout.PieIndex(p, new PointF(PieOuter + 1, PieOuter + 1), PieInner, PieOuter, items.Length);
        }
    }

    private static float Dist(PointF a, PointF b) => (float)Math.Sqrt((a.X - b.X) * (a.X - b.X) + (a.Y - b.Y) * (a.Y - b.Y));

    private RectangleF GridCell(int i) =>
        new(GridPad + (i % 3) * (CellW + Gap), GridPad + GridHeader + (i / 3) * (CellH + Gap), CellW, CellH);

    // MARK: Desenho

    private Color Fg => dark ? Color.FromArgb(240, 240, 240) : Color.FromArgb(28, 28, 30);
    private Color Muted => dark ? Color.FromArgb(160, 160, 165) : Color.FromArgb(120, 120, 125);
    private Color Surface => dark ? Color.FromArgb(246, 44, 44, 46) : Color.FromArgb(246, 250, 250, 250);
    private Color Stroke => dark ? Color.FromArgb(70, 255, 255, 255) : Color.FromArgb(40, 0, 0, 0);

    private void Render()
    {
        if (!IsHandleCreated || Width <= 0 || Height <= 0) return;
        using var bmp = new Bitmap(Width, Height, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(bmp))
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            g.Clear(Color.Transparent);
            g.ScaleTransform(scale, scale);
            switch (style)
            {
                case QuickMenuStyle.grid: DrawGrid(g); break;
                case QuickMenuStyle.ring: DrawRing(g); break;
                default: DrawPie(g); break;
            }
        }
        Apply(bmp);
    }

    private void DrawGrid(Graphics g)
    {
        var panel = new RectangleF(0.5f, 0.5f, logical.Width - 1, logical.Height - 1);
        using (var path = Rounded(panel, 12))
        using (var b = new SolidBrush(Surface))
        using (var pen = new Pen(Stroke, 1))
        {
            g.FillPath(b, path);
            g.DrawPath(pen, path);
        }
        using var small = new Font("Segoe UI", 8f, GraphicsUnit.Point);
        using var label = new Font("Segoe UI", 8.5f, GraphicsUnit.Point);
        DrawLabel(g, "SnapLens", small, Muted, new RectangleF(GridPad + 4, GridPad, 200, GridHeader - 4), StringAlignment.Near);
        for (int i = 0; i < items.Length; i++)
        {
            var r = GridCell(i);
            var on = hovered == i;
            if (on)
            {
                using var path = Rounded(r, 8);
                using var hb = new SolidBrush(Color.FromArgb(dark ? 70 : 40, Ui.Accent));
                g.FillPath(hb, path);
            }
            var color = on ? (dark ? Color.FromArgb(120, 180, 255) : Ui.Accent) : Fg;
            DrawItemGlyph(g, items[i], new RectangleF(r.X, r.Y + 8, r.Width, 30), color, 22);
            DrawLabel(g, ShortTitle(items[i], recording), label, color, new RectangleF(r.X + 2, r.Y + 42, r.Width - 4, 20), StringAlignment.Center);
            DrawLabel(g, (i + 1).ToString(), small, Muted, new RectangleF(r.Right - 18, r.Y + 3, 14, 14), StringAlignment.Center);
        }
    }

    private void DrawRing(Graphics g)
    {
        var c = new PointF(RingSize / 2, RingSize / 2);
        using var label = new Font("Segoe UI", 8.5f, GraphicsUnit.Point);
        using var surface = new SolidBrush(Surface);
        using var pen = new Pen(Stroke, 1);
        g.FillEllipse(surface, c.X - 17, c.Y - 17, 34, 34);
        g.DrawEllipse(pen, c.X - 17, c.Y - 17, 34, 34);
        Icons.DrawGlyph(g, Icons.Cancel, new RectangleF(c.X - 17, c.Y - 17, 34, 34), Muted, 12);
        for (int i = 0; i < items.Length; i++)
        {
            var on = hovered == i;
            var p = QuickMenuLayout.RingPoint(i, items.Length, RingRadius, c);
            var d = on ? Bubble * 1.1f : Bubble;
            var circle = new RectangleF(p.X - d / 2, p.Y - d / 2, d, d);
            using (var fill = new SolidBrush(on ? Ui.Accent : Surface)) g.FillEllipse(fill, circle);
            g.DrawEllipse(pen, circle);
            DrawItemGlyph(g, items[i], circle, on ? Color.White : Fg, 21);

            var text = ShortTitle(items[i], recording);
            var w = Math.Min(g.MeasureString(text, label).Width + 10, 92);
            var pill = new RectangleF(p.X - w / 2, p.Y + Bubble / 2 + 4, w, 18);
            using (var path = Rounded(pill, 9)) { g.FillPath(surface, path); g.DrawPath(pen, path); }
            DrawLabel(g, text, label, Fg, pill, StringAlignment.Center);
        }
    }

    private void DrawPie(Graphics g)
    {
        var c = new PointF(PieOuter + 1, PieOuter + 1);
        int n = items.Length;
        float step = 360f / n, gap = 0.8f;
        using var surface = new SolidBrush(Surface);
        using var pen = new Pen(Stroke, 1);
        for (int i = 0; i < n; i++)
        {
            var on = hovered == i;
            float start = -90 + i * step - step / 2 + gap, sweep = step - 2 * gap;
            using var path = new GraphicsPath();
            path.AddArc(c.X - PieOuter, c.Y - PieOuter, PieOuter * 2, PieOuter * 2, start, sweep);
            path.AddArc(c.X - PieInner, c.Y - PieInner, PieInner * 2, PieInner * 2, start + sweep, -sweep);
            path.CloseFigure();
            using (var fill = new SolidBrush(on ? Ui.Accent : Surface)) g.FillPath(fill, path);
            g.DrawPath(pen, path);
            var p = QuickMenuLayout.RingPoint(i, n, (PieInner + PieOuter) / 2, c);
            DrawItemGlyph(g, items[i], new RectangleF(p.X - 16, p.Y - 16, 32, 32), on ? Color.White : Fg, 20);
        }
        var inner = PieInner - 4;
        g.FillEllipse(surface, c.X - inner, c.Y - inner, inner * 2, inner * 2);
        g.DrawEllipse(pen, c.X - inner, c.Y - inner, inner * 2, inner * 2);
        using var label = new Font("Segoe UI", 8.5f, hovered == null ? FontStyle.Regular : FontStyle.Bold, GraphicsUnit.Point);
        var text = hovered is int h ? ShortTitle(items[h], recording) : L("Escolha");
        DrawLabel(g, text, label, hovered == null ? Muted : Fg, new RectangleF(c.X - inner + 4, c.Y - 20, inner * 2 - 8, 40), StringAlignment.Center);
    }

    private void DrawItemGlyph(Graphics g, ShortcutAction a, RectangleF r, Color color, float size)
    {
        Icons.DrawGlyph(g, Glyph(a, recording), r, color, size);
        if (a == ShortcutAction.anonymous)
        {
            // Olho riscado: a fonte de ícones não tem o mesmo glifo no Windows 10 e no 11.
            using var pen = new Pen(color, 1.8f) { StartCap = LineCap.Round, EndCap = LineCap.Round };
            float cx = r.X + r.Width / 2, cy = r.Y + r.Height / 2, k = size * 0.45f;
            g.DrawLine(pen, cx - k, cy - k, cx + k, cy + k);
        }
    }

    private static void DrawLabel(Graphics g, string s, Font f, Color color, RectangleF r, StringAlignment align)
    {
        using var b = new SolidBrush(color);
        using var fmt = new StringFormat { Alignment = align, LineAlignment = StringAlignment.Center, Trimming = StringTrimming.EllipsisCharacter, FormatFlags = StringFormatFlags.NoWrap };
        g.DrawString(s, f, b, r, fmt);
    }

    private static GraphicsPath Rounded(RectangleF r, float radius)
    {
        var d = radius * 2;
        var p = new GraphicsPath();
        p.AddArc(r.X, r.Y, d, d, 180, 90);
        p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
        p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
        p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
        p.CloseFigure();
        return p;
    }

    // MARK: Janela em camadas

    private void Apply(Bitmap bmp)
    {
        IntPtr screenDc = GetDC(IntPtr.Zero), memDc = CreateCompatibleDC(screenDc), hBitmap = IntPtr.Zero, old = IntPtr.Zero;
        try
        {
            hBitmap = bmp.GetHbitmap(Color.FromArgb(0));
            old = SelectObject(memDc, hBitmap);
            var size = new SIZE { cx = bmp.Width, cy = bmp.Height };
            var src = new POINT();
            var dst = new POINT { x = Left, y = Top };
            var blend = new BLENDFUNCTION { BlendOp = 0, BlendFlags = 0, SourceConstantAlpha = 255, AlphaFormat = 1 /* AC_SRC_ALPHA */ };
            UpdateLayeredWindow(Handle, screenDc, ref dst, ref size, memDc, ref src, 0, ref blend, 2 /* ULW_ALPHA */);
        }
        finally
        {
            ReleaseDC(IntPtr.Zero, screenDc);
            if (hBitmap != IntPtr.Zero) { SelectObject(memDc, old); DeleteObject(hBitmap); }
            DeleteDC(memDc);
        }
    }

    private static float MonitorScale(Point p)
    {
        try
        {
            var mon = MonitorFromPoint(new POINT { x = p.X, y = p.Y }, 2 /* MONITOR_DEFAULTTONEAREST */);
            if (GetDpiForMonitor(mon, 0, out var dpiX, out _) == 0 && dpiX > 0) return dpiX / 96f;
        }
        catch (Exception) { }
        return 1f;
    }

    [StructLayout(LayoutKind.Sequential)] private struct POINT { public int x, y; }
    [StructLayout(LayoutKind.Sequential)] private struct SIZE { public int cx, cy; }
    [StructLayout(LayoutKind.Sequential, Pack = 1)] private struct BLENDFUNCTION { public byte BlendOp, BlendFlags, SourceConstantAlpha, AlphaFormat; }

    [DllImport("user32.dll", SetLastError = true)]
    private static extern bool UpdateLayeredWindow(IntPtr hwnd, IntPtr hdcDst, ref POINT pptDst, ref SIZE psize, IntPtr hdcSrc, ref POINT pprSrc, int crKey, ref BLENDFUNCTION pblend, int dwFlags);
    [DllImport("user32.dll")] private static extern IntPtr GetDC(IntPtr hWnd);
    [DllImport("user32.dll")] private static extern int ReleaseDC(IntPtr hWnd, IntPtr hDC);
    [DllImport("gdi32.dll")] private static extern IntPtr CreateCompatibleDC(IntPtr hDC);
    [DllImport("gdi32.dll")] private static extern bool DeleteDC(IntPtr hdc);
    [DllImport("gdi32.dll")] private static extern IntPtr SelectObject(IntPtr hDC, IntPtr hObject);
    [DllImport("gdi32.dll")] private static extern bool DeleteObject(IntPtr hObject);
    [DllImport("user32.dll")] private static extern IntPtr MonitorFromPoint(POINT pt, uint dwFlags);
    [DllImport("shcore.dll")] private static extern int GetDpiForMonitor(IntPtr hmonitor, int dpiType, out uint dpiX, out uint dpiY);
}
