using static SnapLens.Loc;

namespace SnapLens;

/// Resultado da leitura de QR Code: tipo, campos e conteúdo; "Abrir" só com clique (nunca abre sozinho).
public sealed class QrResultForm : Form
{
    private static QrResultForm? current;

    public static void ShowResult(IReadOnlyList<QRPayload> payloads, Action<string> onCopy)
    {
        current?.Close();
        current = new QrResultForm(payloads, onCopy);
        current.FormClosed += (_, _) => current = null;
        current.Show();
        current.Activate();
        OverlayForm.SetForegroundWindow(current.Handle);
    }

    private QrResultForm(IReadOnlyList<QRPayload> payloads, Action<string> onCopy)
    {
        Ui.Window(this, L("Leitura de QR Code"), 560, 420);
        TopMost = true;
        MinimumSize = new Size(440, 260);

        var list = new FlowLayoutPanel { Dock = DockStyle.Fill, FlowDirection = FlowDirection.TopDown, WrapContents = false, AutoScroll = true, Padding = new Padding(14) };
        Controls.Add(list);
        int width = 500;
        var header = new FlowLayoutPanel { AutoSize = true, WrapContents = false, Margin = new Padding(0, 0, 0, 6) };
        header.Controls.Add(Ui.Label(payloads.Count > 1 ? L("%@ códigos encontrados", payloads.Count) : L("QR Code"), Ui.Bold));
        header.Controls.Add(Ui.Label(L("Já copiado para a área de transferência"), Ui.Small, Ui.Secondary));
        list.Controls.Add(header);

        foreach (var p in payloads)
        {
            var card = new FlowLayoutPanel { FlowDirection = FlowDirection.TopDown, WrapContents = false, AutoSize = true, BorderStyle = BorderStyle.FixedSingle, Padding = new Padding(10), Margin = new Padding(0, 0, 0, 10), MinimumSize = new Size(width, 0) };
            card.Controls.Add(Ui.Label(p.Kind.Title(), Ui.Bold));
            foreach (var (label, value) in p.Fields)
            {
                var row = new FlowLayoutPanel { AutoSize = true, WrapContents = false, Margin = new Padding(0) };
                var name = Ui.Label(label, null, Ui.Secondary);
                name.AutoSize = false; name.Width = 90; name.Height = 22;
                row.Controls.Add(name);
                row.Controls.Add(new TextBox { Text = value, ReadOnly = true, BorderStyle = BorderStyle.None, Width = width - 110, Font = Ui.Body, Margin = new Padding(0, 6, 0, 2), BackColor = BackColor });
                card.Controls.Add(row);
            }
            card.Controls.Add(new TextBox
            {
                Text = p.Raw, ReadOnly = true, Multiline = true, WordWrap = true, Font = Ui.Mono,
                Width = width - 22, Height = p.Kind is QRKind.text or QRKind.contact ? 110 : 54, ScrollBars = ScrollBars.Vertical,
                Margin = new Padding(0, 6, 0, 6),
            });
            var actions = new FlowLayoutPanel { AutoSize = true, WrapContents = false, Margin = new Padding(0) };
            var raw = p.Raw;
            actions.Controls.Add(Ui.Button(L("Copiar"), () => onCopy(raw)));
            if (p.OpenUrl is Uri url)
                actions.Controls.Add(Ui.Button(L("Abrir %@", url.Host.Length > 0 ? url.Host : url.ToString()), () =>
                {
                    try { System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo(url.AbsoluteUri) { UseShellExecute = true }); }
                    catch (Exception e) { Trace.Log("qr abrir: " + e.Message); }
                    Close();
                }));
            card.Controls.Add(actions);
            list.Controls.Add(card);
        }
    }
}
