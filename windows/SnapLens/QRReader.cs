using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
using ZXing;
using ZXing.Common;

namespace SnapLens;

/// Leitura de QR Code (e outros códigos 2D) com o ZXing.Net: roda no próprio computador.
/// O Windows não tem um leitor de códigos para imagens no sistema.
public static class QRReader
{
    public static Task<List<string>> Read(string path) => Task.Run(() =>
    {
        using var bmp = new Bitmap(path);
        var found = Decode(bmp);
        // Códigos pequenos na tela (seleção apertada, 100% de escala) leem melhor ampliados.
        if (found.Count == 0 && Math.Max(bmp.Width, bmp.Height) < 800)
        {
            using var big = new Bitmap(bmp.Width * 3, bmp.Height * 3, PixelFormat.Format32bppArgb);
            using (var g = Graphics.FromImage(big))
            {
                g.Clear(Color.White);
                g.InterpolationMode = InterpolationMode.NearestNeighbor;
                g.PixelOffsetMode = PixelOffsetMode.Half;
                g.DrawImage(bmp, 0, 0, big.Width, big.Height);
            }
            found = Decode(big);
        }
        return found;
    });

    private static List<string> Decode(Bitmap bmp)
    {
        var rect = new Rectangle(0, 0, bmp.Width, bmp.Height);
        var data = bmp.LockBits(rect, ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
        byte[] bytes;
        try
        {
            bytes = new byte[data.Stride * bmp.Height];
            Marshal.Copy(data.Scan0, bytes, 0, bytes.Length);
        }
        finally { bmp.UnlockBits(data); }
        var source = new RGBLuminanceSource(bytes, bmp.Width, bmp.Height, RGBLuminanceSource.BitmapFormat.BGRA32);
        var reader = new BarcodeReaderGeneric
        {
            AutoRotate = true,
            Options = new DecodingOptions
            {
                TryHarder = true,
                PossibleFormats = new List<BarcodeFormat> { BarcodeFormat.QR_CODE, BarcodeFormat.DATA_MATRIX, BarcodeFormat.AZTEC, BarcodeFormat.PDF_417 },
            },
        };
        var results = reader.DecodeMultiple(source) ?? Array.Empty<Result>();
        return results.Select(r => r.Text).Where(t => !string.IsNullOrEmpty(t)).Distinct().ToList();
    }
}
