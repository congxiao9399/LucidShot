using System.Text.Json;

namespace LucidShot.Core;

public sealed record PersistedHistoryEntry(
    Guid Id,
    DateTimeOffset Timestamp,
    string SourceLabel,
    string ImageFilename,
    int PixelWidth,
    int PixelHeight,
    string OcrText,
    bool OcrIndexed,
    string? SavedPath);

/// <summary>
/// Multi-token offline OCR screenshot history search & JSON persistence store.
/// </summary>
public sealed class HistoryStore
{
    private static readonly JsonSerializerOptions JsonOpts = new()
    {
        WriteIndented = true,
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase
    };

    public string HistoryDirectory { get; }
    public string IndexPath => Path.Combine(HistoryDirectory, "index.json");

    private readonly List<PersistedHistoryEntry> _entries = [];
    public IReadOnlyList<PersistedHistoryEntry> Entries => _entries;
    public event Action? Changed;

    public static HistoryStore Shared { get; } = new HistoryStore();

    public HistoryStore(string? directoryOverride = null)
    {
        HistoryDirectory = directoryOverride ?? Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
            "LucidShot",
            "History");
        Load();
    }

    public static IReadOnlyList<PersistedHistoryEntry> Filter(IEnumerable<PersistedHistoryEntry> items, string? query)
    {
        if (string.IsNullOrWhiteSpace(query)) return items.ToList();
        var tokens = query.Split(' ', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
        if (tokens.Length == 0) return items.ToList();

        return items.Where(e =>
        {
            var haystack = $"{e.SourceLabel} {e.OcrText} {e.ImageFilename} {e.SavedPath ?? ""}";
            return tokens.All(t => haystack.Contains(t, StringComparison.OrdinalIgnoreCase));
        }).ToList();
    }

    public PersistedHistoryEntry AddCapture(byte[] pngBytes, int width, int height, string label, string ocrText = "", string? savedPath = null)
    {
        Directory.CreateDirectory(HistoryDirectory);
        var id = Guid.NewGuid();
        var filename = $"cap_{DateTime.Now:yyyyMMdd_HHmmss}_{id.ToString("N")[..6]}.png";
        var fullPath = Path.Combine(HistoryDirectory, filename);
        File.WriteAllBytes(fullPath, pngBytes);

        var entry = new PersistedHistoryEntry(
            id,
            DateTimeOffset.Now,
            label,
            filename,
            width,
            height,
            ocrText,
            !string.IsNullOrWhiteSpace(ocrText),
            savedPath);

        _entries.Insert(0, entry);
        if (_entries.Count > 150)
        {
            var removed = _entries[^1];
            _entries.RemoveAt(_entries.Count - 1);
            TryDeleteFile(Path.Combine(HistoryDirectory, removed.ImageFilename));
        }

        Save();
        Changed?.Invoke();
        return entry;
    }

    public void UpdateOcrText(Guid id, string ocrText)
    {
        int idx = _entries.FindIndex(e => e.Id == id);
        if (idx < 0) return;
        _entries[idx] = _entries[idx] with { OcrText = ocrText, OcrIndexed = true };
        Save();
        Changed?.Invoke();
    }

    public void Remove(Guid id)
    {
        int idx = _entries.FindIndex(e => e.Id == id);
        if (idx < 0) return;
        var item = _entries[idx];
        _entries.RemoveAt(idx);
        TryDeleteFile(Path.Combine(HistoryDirectory, item.ImageFilename));
        Save();
        Changed?.Invoke();
    }

    public string ResolveImagePath(PersistedHistoryEntry entry) =>
        Path.Combine(HistoryDirectory, entry.ImageFilename);

    private void Load()
    {
        try
        {
            if (!File.Exists(IndexPath)) return;
            var json = File.ReadAllText(IndexPath);
            var list = JsonSerializer.Deserialize<List<PersistedHistoryEntry>>(json, JsonOpts);
            if (list is not null)
            {
                _entries.Clear();
                _entries.AddRange(list);
            }
        }
        catch
        {
            // Ignore corrupted history file
        }
    }

    private void Save()
    {
        try
        {
            Directory.CreateDirectory(HistoryDirectory);
            File.WriteAllText(IndexPath, JsonSerializer.Serialize(_entries, JsonOpts));
        }
        catch
        {
            // Non-fatal
        }
    }

    private static void TryDeleteFile(string path)
    {
        try { if (File.Exists(path)) File.Delete(path); } catch { }
    }
}
