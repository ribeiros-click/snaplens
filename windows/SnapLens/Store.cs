using System.Drawing.Imaging;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace SnapLens;

[JsonConverter(typeof(JsonStringEnumConverter<ItemKind>))]
public enum ItemKind { screenshot, clipboardImage, clipboardText, ocr, ai, video }

public static class ItemKindExt
{
    public static bool IsImage(this ItemKind k) => k is ItemKind.screenshot or ItemKind.clipboardImage;
    public static bool IsText(this ItemKind k) => k is ItemKind.clipboardText or ItemKind.ocr or ItemKind.ai;
}

public sealed class Item
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public DateTime Date { get; set; } = DateTime.Now;
    public ItemKind Kind { get; set; }
    public string? Text { get; set; }
    public string? File { get; set; }
    public string? Source { get; set; }
    public double? Duration { get; set; }
    // Link público (lens.ribeiros.click)
    public string? ShareID { get; set; }
    public string? ShareURL { get; set; }
    public DateTime? ShareExpires { get; set; }
    public string? ShareToken { get; set; }
    public bool? ShareOnce { get; set; }
    /// "onedrive" / "gdrive" quando o link é de um arquivo no Drive do usuário; null = servidor SnapLens.
    public string? ShareDrive { get; set; }
    /// Backup automático: id do arquivo em cada Drive ("onedrive"/"gdrive" → id).
    public Dictionary<string, string>? Backups { get; set; }
    /// Sincronização entre dispositivos: id do arquivo na pasta "SnapLens Sync" do Google Drive.
    public string? SyncId { get; set; }
    /// Nome do computador de origem, quando o item veio de outro dispositivo (null = criado aqui).
    public string? Device { get; set; }
    public Item Copy() { var copy = (Item)MemberwiseClone(); copy.Backups = Backups == null ? null : new(Backups); return copy; }
}

/// Biblioteca: screenshots, vídeos e textos em %APPDATA%\SnapLens (history.json + images\ + videos\).
public sealed class Store
{
    public static Store Shared { get; } = new();
    public const int MaxItems = 500;

    public event Action? Changed;
    /// Disparado a cada item novo, para o backup automático.
    public event Action<Item>? Inserted;
    public List<Item> Items { get; private set; } = new();

    public string Dir { get; }
    public string ImagesDir { get; }
    public string VideosDir { get; }
    private string IndexPath => Path.Combine(Dir, "history.json");
    private string DismissedPath => Path.Combine(Dir, "sync-dismissed.json");
    /// Itens vindos de outro dispositivo que foram apagados aqui (id → data do item), para a sincronização não os trazer de volta.
    public Dictionary<Guid, DateTime> DismissedSync { get; private set; } = new();
    private static readonly JsonSerializerOptions Json = new() { PropertyNamingPolicy = JsonNamingPolicy.CamelCase, DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull };

    public Store(string? customDir = null)
    {
        Dir = customDir ?? Settings.Dir;
        ImagesDir = Path.Combine(Dir, "images");
        VideosDir = Path.Combine(Dir, "videos");
        Directory.CreateDirectory(ImagesDir);
        Directory.CreateDirectory(VideosDir);
        try
        {
            if (System.IO.File.Exists(IndexPath))
                Items = JsonSerializer.Deserialize<List<Item>>(System.IO.File.ReadAllText(IndexPath), Json) ?? new();
        }
        catch (Exception e) { Trace.Log("store: índice ilegível: " + e.Message); }
        try
        {
            if (System.IO.File.Exists(DismissedPath))
                DismissedSync = JsonSerializer.Deserialize<Dictionary<Guid, DateTime>>(System.IO.File.ReadAllText(DismissedPath), Json) ?? new();
        }
        catch (Exception e) { Trace.Log("store: lista de apagados ilegível: " + e.Message); }
    }

    /// Ids que a sincronização não deve baixar: os que já estão aqui e os recebidos que foram apagados.
    public HashSet<Guid> SyncKnownIds()
    {
        var ids = Items.Select(i => i.Id).ToHashSet();
        ids.UnionWith(DismissedSync.Keys);
        return ids;
    }

    public void PruneDismissed(DateTime date)
    {
        var next = DismissedSync.Where(kv => kv.Value >= date).ToDictionary(kv => kv.Key, kv => kv.Value);
        if (next.Count == DismissedSync.Count) return;
        WriteJson(DismissedPath, next);
        DismissedSync = next;
    }

    public string? PathFor(Item item) =>
        item.File == null ? null : Path.Combine(item.Kind == ItemKind.video ? VideosDir : ImagesDir, item.File);

    public Item AddImage(byte[] png, ItemKind kind, string? text = null)
    {
        var name = Guid.NewGuid().ToString().ToUpperInvariant() + ".png";
        var path = Path.Combine(ImagesDir, name);
        System.IO.File.WriteAllBytes(path, png);
        try { return Insert(new Item { Kind = kind, Text = text, File = name }); }
        catch { System.IO.File.Delete(path); throw; }
    }

    public Item AddText(string text, ItemKind kind, string? source = null) =>
        Insert(new Item { Kind = kind, Text = text, Source = source });

    public Item AddVideo(string file, double duration, string? source) =>
        Insert(new Item { Kind = ItemKind.video, File = file, Duration = duration, Source = source });

    private Item Insert(Item item)
    {
        var next = new List<Item>(Items);
        next.Insert(0, item);
        CommitWithLimit(next);
        Inserted?.Invoke(item);
        return item;
    }

    public Item? Find(Guid id) => Items.FirstOrDefault(i => i.Id == id);

    public void ImportSynced(Item item, byte[]? data)
    {
        if (SyncKnownIds().Contains(item.Id)) return;
        var path = PathFor(item);
        if (data != null && path != null) System.IO.File.WriteAllBytes(path, data);
        var next = new List<Item>(Items);
        int at = next.FindIndex(i => i.Date < item.Date);
        next.Insert(at < 0 ? next.Count : at, item);
        try { CommitWithLimit(next); }
        catch { if (path != null) System.IO.File.Delete(path); throw; }
    }

    public void Update(Item item)
    {
        int at = Items.FindIndex(i => i.Id == item.Id);
        if (at < 0) return;
        var next = new List<Item>(Items);
        next[at] = item;
        Commit(next);
    }

    public Item? Update(Guid id, Action<Item> mutate)
    {
        if (Find(id) is not Item item) return null;
        var current = item.Copy();
        mutate(current);
        Update(current);
        return current;
    }

    public void Remove(Item item) => RemoveItems(Items.Where(i => i.Id == item.Id).ToList());
    public void Clear(Func<ItemKind, bool> match) => RemoveItems(Items.Where(i => match(i.Kind)).ToList());

    private void RemoveItems(List<Item> removed)
    {
        var ids = removed.Select(i => i.Id).ToHashSet();
        Dismiss(removed);
        Commit(Items.Where(i => !ids.Contains(i.Id)).ToList());
        foreach (var item in removed) DeleteFile(item);
    }

    private void CommitWithLimit(List<Item> next)
    {
        var removed = new List<Item>();
        while (next.Count(i => i.Kind != ItemKind.video) > MaxItems)
        {
            var last = next.Last(i => i.Kind != ItemKind.video);
            next.Remove(last);
            removed.Add(last);
        }
        Dismiss(removed);
        Commit(next);
        foreach (var item in removed) DeleteFile(item);
    }

    private void DeleteFile(Item item)
    {
        if (PathFor(item) is not string path) return;
        try { System.IO.File.Delete(path); }
        catch (Exception e) { Trace.Log("store: falha ao apagar: " + e.Message); }
    }

    private void Dismiss(IEnumerable<Item> removed)
    {
        var next = new Dictionary<Guid, DateTime>(DismissedSync);
        foreach (var item in removed.Where(i => i.Device != null)) next[item.Id] = item.Date;
        if (next.Count == DismissedSync.Count) return;
        WriteJson(DismissedPath, next);
        DismissedSync = next;
    }

    private static void WriteJson<T>(string path, T value)
    {
        var tmp = path + ".tmp";
        System.IO.File.WriteAllText(tmp, JsonSerializer.Serialize(value, Json));
        System.IO.File.Move(tmp, path, true);
    }

    private void Commit(List<Item> next)
    {
        WriteJson(IndexPath, next);
        Items = next;
        Changed?.Invoke();
    }

    public bool Try(Action operation)
    {
        try { operation(); return true; }
        catch (Exception e)
        {
            Trace.Log("store: " + e.Message);
            Toast.Show(Loc.L("Não foi possível salvar a Biblioteca: %@", e.Message), Icons.Warning);
            return false;
        }
    }

}

public static class Images
{
    public static byte[] ToPng(Image img)
    {
        using var ms = new MemoryStream();
        img.Save(ms, ImageFormat.Png);
        return ms.ToArray();
    }

    /// Carrega sem manter o arquivo bloqueado (o GDI+ trava o arquivo enquanto a imagem vive).
    public static Bitmap? Load(string path)
    {
        try
        {
            using var ms = new MemoryStream(System.IO.File.ReadAllBytes(path));
            using var img = Image.FromStream(ms);
            return new Bitmap(img);
        }
        catch { return null; }
    }

    public static Bitmap? Load(byte[] data)
    {
        try
        {
            using var ms = new MemoryStream(data);
            using var img = Image.FromStream(ms);
            return new Bitmap(img);
        }
        catch { return null; }
    }

    public static Bitmap Thumbnail(Image src, int maxSize)
    {
        double scale = Math.Min(1.0, (double)maxSize / Math.Max(src.Width, src.Height));
        int w = Math.Max(1, (int)Math.Round(src.Width * scale)), h = Math.Max(1, (int)Math.Round(src.Height * scale));
        var bmp = new Bitmap(w, h);
        using var g = Graphics.FromImage(bmp);
        g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
        g.DrawImage(src, 0, 0, w, h);
        return bmp;
    }

    public static Bitmap? LoadThumbnail(string path, int maxSize = 480)
    {
        using var img = Load(path);
        return img == null ? null : Thumbnail(img, maxSize);
    }
}

public static class Format
{
    public static string Duration(double t)
    {
        int s = (int)Math.Round(t);
        return s >= 3600 ? $"{s / 3600}:{s % 3600 / 60:00}:{s % 60:00}" : $"{s / 60}:{s % 60:00}";
    }

    public static string Stamp(DateTime d) => d.ToString("yyyy-MM-dd HH.mm.ss");
    public static string Time(DateTime d) => d.ToString("t", L10n.Culture);
    public static string DateTimeShort(DateTime d) => d.ToString("g", L10n.Culture);
}
