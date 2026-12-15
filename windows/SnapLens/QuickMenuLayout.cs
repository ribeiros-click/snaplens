using System.Drawing;

namespace SnapLens;

/// Estilo do menu rápido (atalho que abre as opções onde está o mouse). Padrão: grade.
public enum QuickMenuStyle { grid, ring, pie }

/// Geometria do menu rápido, sem tela (testável). Coordenadas de tela do Windows (y para baixo).
/// Mesmas regras do QuickMenuLayout.swift.
public static class QuickMenuLayout
{
    public static QuickMenuStyle ParseStyle(string? stored) =>
        Enum.TryParse<QuickMenuStyle>(stored, out var s) && Enum.IsDefined(s) && stored == s.ToString() ? s : QuickMenuStyle.grid;

    /// Posição do item `index` num círculo, começando no topo e seguindo no sentido horário.
    public static PointF RingPoint(int index, int count, float radius, PointF center)
    {
        var a = -Math.PI / 2 + index * 2 * Math.PI / Math.Max(count, 1);
        return new PointF(center.X + radius * (float)Math.Cos(a), center.Y + radius * (float)Math.Sin(a));
    }

    /// Fatia da pizza sob o ponto (o item 0 fica no topo, centrado), ou null fora do anel.
    public static int? PieIndex(PointF p, PointF center, float inner, float outer, int count)
    {
        if (count <= 0) return null;
        double dx = p.X - center.X, dy = p.Y - center.Y;
        var d = Math.Sqrt(dx * dx + dy * dy);
        if (d < inner || d > outer) return null;
        var step = 2 * Math.PI / count;
        var a = (Math.Atan2(dy, dx) + Math.PI / 2 + step / 2) % (2 * Math.PI);
        if (a < 0) a += 2 * Math.PI;
        return Math.Min((int)(a / step), count - 1);
    }

    /// Canto superior esquerdo do painel junto ao mouse, sem sair da área de trabalho.
    /// A grade abre com o canto superior esquerdo no mouse; anel e pizza abrem centrados no mouse.
    public static Point PanelOrigin(Point mouse, Size size, Rectangle work, bool centered)
    {
        int x = centered ? mouse.X - size.Width / 2 : mouse.X;
        int y = centered ? mouse.Y - size.Height / 2 : mouse.Y;
        x = Math.Max(work.Left, Math.Min(x, work.Right - size.Width));
        y = Math.Max(work.Top, Math.Min(y, work.Bottom - size.Height));
        return new Point(x, y);
    }

    /// Teclas 1–9 (linha de cima ou teclado numérico) escolhem o item correspondente.
    public static int? IndexForKey(int keyCode, int count)
    {
        int n = keyCode is >= 0x31 and <= 0x39 ? keyCode - 0x30 : keyCode is >= 0x61 and <= 0x69 ? keyCode - 0x60 : 0;
        return n >= 1 && n <= Math.Min(count, 9) ? n - 1 : null;
    }
}
