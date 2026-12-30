using System.Text;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using LucidShot.Core;
using LucidShot.Windows.Native;
using LucidShot.Windows.Theme;
using Brushes = System.Windows.Media.Brushes;

namespace LucidShot.Windows.UI;

/// <summary>
/// Offline / AI OCR result viewer window on Windows.
/// </summary>
public sealed class OcrResultWindow : Window
{
    private readonly System.Windows.Controls.TextBox _textBox = new();
    private readonly TextBlock _statusLine = new();

    public OcrResultWindow(RgbaImage image, Action<RgbaImage> onTranslate, Action<RgbaImage> onAi)
    {
        Title = L10n.Tr("LucidShot · Text Recognition (OCR)");
        Width = 680;
        Height = 520;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        Win32Interop.ApplyDarkTitleBar(this);

        var p = StudioTheme.Palette();
        var root = new Grid { Background = p.CanvasBg };
        StudioTheme.ApplyDirection(root);
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });

        var top = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal, Margin = new Thickness(18, 16, 18, 12) };
        top.Children.Add(new Border
        {
            Width = 96, Height = 60, CornerRadius = new CornerRadius(8), ClipToBounds = true,
            Background = p.SurfaceWell, Margin = new Thickness(0, 0, 14, 0),
            Child = new System.Windows.Controls.Image { Source = Win32Interop.RgbaToBitmapSource(image), Stretch = Stretch.Uniform }
        });
        var meta = new StackPanel { VerticalAlignment = VerticalAlignment.Center };
        meta.Children.Add(new TextBlock { Text = L10n.Tr("Offline OCR Result"), FontSize = 16, FontWeight = FontWeights.SemiBold, Foreground = p.InkPrimary });
        _statusLine.Text = L10n.Tr("Recognizing text…");
        _statusLine.FontSize = 12;
        _statusLine.Foreground = p.InkSecondary;
        meta.Children.Add(_statusLine);
        top.Children.Add(meta);
        Grid.SetRow(top, 0);
        root.Children.Add(top);

        _textBox.AcceptsReturn = true;
        _textBox.TextWrapping = TextWrapping.Wrap;
        _textBox.VerticalScrollBarVisibility = ScrollBarVisibility.Auto;
        _textBox.FontFamily = StudioTheme.MonoFont;
        _textBox.FontSize = 13;
        _textBox.Margin = new Thickness(18, 0, 18, 12);
        _textBox.Padding = new Thickness(12);
        _textBox.Background = p.SurfaceElevated;
        _textBox.Foreground = p.InkPrimary;
        _textBox.BorderBrush = p.BorderSubtle;
        Grid.SetRow(_textBox, 1);
        root.Children.Add(_textBox);

        var footer = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal, HorizontalAlignment = System.Windows.HorizontalAlignment.Right, Margin = new Thickness(18, 0, 18, 14) };
        var trBtn = StudioTheme.SecondaryButton(p, L10n.Tr("Translate"), () => onTranslate(image), compact: true);
        trBtn.Margin = new Thickness(0, 0, 8, 0);
        var aiBtn = StudioTheme.SecondaryButton(p, L10n.Tr("AI Vision Chat"), () => onAi(image), compact: true);
        aiBtn.Margin = new Thickness(0, 0, 8, 0);
        var copyBtn = StudioTheme.PrimaryButton(p, L10n.Tr("Copy Text"), () =>
        {
            if (!string.IsNullOrEmpty(_textBox.Text)) System.Windows.Clipboard.SetText(_textBox.Text);
        }, compact: true);
        footer.Children.Add(trBtn);
        footer.Children.Add(aiBtn);
        footer.Children.Add(copyBtn);
        Grid.SetRow(footer, 2);
        root.Children.Add(footer);

        Content = root;
        Loaded += async (_, _) =>
        {
            var res = await WindowsOcrService.RecognizeAsync(image, AppSettingsStore.Shared);
            _textBox.Text = string.IsNullOrWhiteSpace(res.Text) ? res.EngineNote : res.Text;
            _statusLine.Text = $"{res.EngineNote} · {res.ElapsedMs} ms";
        };
    }
}

/// <summary>
/// Bilingual image translation window across all 10 supported target languages.
/// </summary>
public sealed class TranslationWindow : Window
{
    private readonly RgbaImage _image;
    private readonly System.Windows.Controls.ComboBox _langBox = new();
    private readonly System.Windows.Controls.TextBox _srcBox = new();
    private readonly System.Windows.Controls.TextBox _dstBox = new();
    private readonly TextBlock _status = new();

    public TranslationWindow(RgbaImage image, Action<RgbaImage> onAskAi)
    {
        _image = image;
        Title = L10n.Tr("LucidShot · Image Translation");
        Width = 860;
        Height = 560;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        Win32Interop.ApplyDarkTitleBar(this);

        var p = StudioTheme.Palette();
        var root = new Grid { Background = p.CanvasBg };
        StudioTheme.ApplyDirection(root);
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });

        var bar = new DockPanel { Margin = new Thickness(18, 14, 18, 12) };
        foreach (var opt in AppSettingsStore.TranslationTargets) _langBox.Items.Add(opt.NativeName);
        int idx = Array.FindIndex(AppSettingsStore.TranslationTargets, o => o.Code == AppSettingsStore.Shared.Data.TranslationTarget);
        _langBox.SelectedIndex = Math.Max(0, idx);
        _langBox.Width = 150;
        _langBox.SelectionChanged += async (_, _) => await RunTranslationAsync();

        var runBtn = StudioTheme.PrimaryButton(p, L10n.Tr("Translate"), async () => await RunTranslationAsync(), compact: true);
        runBtn.Margin = new Thickness(8, 0, 0, 0);
        var aiBtn = StudioTheme.SecondaryButton(p, L10n.Tr("AI Vision Chat"), () => onAskAi(_image), compact: true);
        aiBtn.Margin = new Thickness(8, 0, 0, 0);

        var leftBar = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal };
        leftBar.Children.Add(_langBox);
        leftBar.Children.Add(runBtn);
        leftBar.Children.Add(aiBtn);
        DockPanel.SetDock(leftBar, Dock.Left);
        bar.Children.Add(leftBar);

        _status.Foreground = p.InkSecondary;
        _status.FontSize = 12;
        _status.VerticalAlignment = VerticalAlignment.Center;
        _status.HorizontalAlignment = System.Windows.HorizontalAlignment.Right;
        bar.Children.Add(_status);
        Grid.SetRow(bar, 0);
        root.Children.Add(bar);

        var split = new Grid { Margin = new Thickness(18, 0, 18, 12) };
        split.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        split.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(12) });
        split.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });

        ConfigureBox(_srcBox, p);
        ConfigureBox(_dstBox, p);
        Grid.SetColumn(_srcBox, 0);
        Grid.SetColumn(_dstBox, 2);
        split.Children.Add(_srcBox);
        split.Children.Add(_dstBox);
        Grid.SetRow(split, 1);
        root.Children.Add(split);

        var footer = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal, HorizontalAlignment = System.Windows.HorizontalAlignment.Right, Margin = new Thickness(18, 0, 18, 14) };
        footer.Children.Add(StudioTheme.PrimaryButton(p, L10n.Tr("Copy Translation"), () =>
        {
            if (!string.IsNullOrEmpty(_dstBox.Text)) System.Windows.Clipboard.SetText(_dstBox.Text);
        }, compact: true));
        Grid.SetRow(footer, 2);
        root.Children.Add(footer);

        Content = root;
        Loaded += async (_, _) => await RunTranslationAsync();
    }

    private static void ConfigureBox(System.Windows.Controls.TextBox tb, StudioPalette p)
    {
        tb.AcceptsReturn = true;
        tb.TextWrapping = TextWrapping.Wrap;
        tb.VerticalScrollBarVisibility = ScrollBarVisibility.Auto;
        tb.FontSize = 13;
        tb.Padding = new Thickness(12);
        tb.Background = p.SurfaceElevated;
        tb.Foreground = p.InkPrimary;
        tb.BorderBrush = p.BorderSubtle;
    }

    private async Task RunTranslationAsync()
    {
        int i = Math.Clamp(_langBox.SelectedIndex, 0, AppSettingsStore.TranslationTargets.Length - 1);
        var target = AppSettingsStore.TranslationTargets[i];
        AppSettingsStore.Shared.Data.TranslationTarget = target.Code;
        AppSettingsStore.Shared.Save();
        _status.Text = L10n.Tr("Translating…");

        try
        {
            var client = new TranslationClient();
            if (AppSettingsStore.Shared.IsAiConfigured)
            {
                var res = await client.TranslateWithAIAsync(AppSettingsStore.Shared, _image.ToPngBytes(), target.NativeName);
                _srcBox.Text = res.OriginalText;
                _dstBox.Text = res.TranslatedText;
                _status.Text = res.EngineLabel;
            }
            else
            {
                var ocr = await WindowsOcrService.RecognizeAsync(_image, AppSettingsStore.Shared);
                _srcBox.Text = string.IsNullOrWhiteSpace(ocr.Text) ? ocr.EngineNote : ocr.Text;
                if (!string.IsNullOrWhiteSpace(ocr.Text))
                {
                    _dstBox.Text = await client.TranslateTextFastAsync(ocr.Text, target.Code);
                }
                _status.Text = L10n.Tr("Fast In-Place Translation (No Key)");
            }
        }
        catch (Exception ex)
        {
            _status.Text = ex.Message;
        }
    }
}

/// <summary>
/// Streaming multimodal AI Vision chat window (DeepSeek / Gemini / OpenAI / OpenRouter / Ollama).
/// </summary>
public sealed class AiVisionWindow : Window
{
    private readonly RgbaImage _image;
    private readonly List<AiChatMessage> _history = [];
    private readonly StackPanel _messagesPanel = new();
    private readonly ScrollViewer _scroller = new();
    private readonly System.Windows.Controls.TextBox _inputBox = new();
    private CancellationTokenSource? _cts;

    public AiVisionWindow(RgbaImage image)
    {
        _image = image;
        Title = L10n.Tr("LucidShot · AI Vision Assistant");
        Width = 760;
        Height = 640;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        Win32Interop.ApplyDarkTitleBar(this);

        var p = StudioTheme.Palette();
        var root = new Grid { Background = p.CanvasBg };
        StudioTheme.ApplyDirection(root);
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });

        var header = new StackPanel { Orientation = System.Windows.Controls.Orientation.Horizontal, Margin = new Thickness(18, 14, 18, 12) };
        header.Children.Add(new Border
        {
            Width = 96, Height = 60, CornerRadius = new CornerRadius(8), ClipToBounds = true,
            Background = p.SurfaceWell, Margin = new Thickness(0, 0, 14, 0),
            Child = new System.Windows.Controls.Image { Source = Win32Interop.RgbaToBitmapSource(image), Stretch = Stretch.Uniform }
        });
        var titleStack = new StackPanel { VerticalAlignment = VerticalAlignment.Center };
        titleStack.Children.Add(new TextBlock { Text = L10n.Tr("AI Vision Chat"), FontSize = 16, FontWeight = FontWeights.SemiBold, Foreground = p.InkPrimary });
        titleStack.Children.Add(new TextBlock { Text = AppSettingsStore.Shared.Data.AiModel, FontFamily = StudioTheme.MonoFont, FontSize = 11.5, Foreground = p.InkSecondary });
        header.Children.Add(titleStack);
        Grid.SetRow(header, 0);
        root.Children.Add(header);

        // Quick prompt chips
        var chips = new WrapPanel { Margin = new Thickness(18, 0, 18, 10) };
        (string Label, string Prompt)[] presets =
        [
            (L10n.Tr("Full Analysis"), L10n.Tr("Clearly analyze and explain the main content, key details, and takeaways in this screenshot.")),
            (L10n.Tr("Extract Table"), L10n.Tr("Extract all text, data, or tables in this image into clean Markdown.")),
            (L10n.Tr("Translate"), L10n.Tr("Translate all visible text naturally and accurately while preserving formatting and terminology.")),
            (L10n.Tr("Debug Code"), L10n.Tr("Extract the code or error message from this screenshot, explain the root cause, and provide a working fix.")),
            (L10n.Tr("Summarize"), L10n.Tr("Summarize the key conclusions of this image in 3–5 concise bullet points."))
        ];
        foreach (var (label, prompt) in presets)
        {
            var captured = prompt;
            var btn = StudioTheme.SecondaryButton(p, label, () => _ = SendAsync(captured), compact: true);
            btn.Margin = new Thickness(0, 0, 6, 6);
            chips.Children.Add(btn);
        }
        Grid.SetRow(chips, 1);
        root.Children.Add(chips);

        _messagesPanel.Margin = new Thickness(18, 4, 18, 12);
        _scroller.Content = _messagesPanel;
        _scroller.VerticalScrollBarVisibility = ScrollBarVisibility.Auto;
        Grid.SetRow(_scroller, 2);
        root.Children.Add(_scroller);

        var inputBar = new DockPanel { Margin = new Thickness(18, 8, 18, 14) };
        var sendBtn = StudioTheme.PrimaryButton(p, L10n.Tr("Send"), () => _ = SendAsync(_inputBox.Text), compact: true);
        DockPanel.SetDock(sendBtn, Dock.Right);
        inputBar.Children.Add(sendBtn);

        _inputBox.Padding = new Thickness(10, 7, 10, 7);
        _inputBox.Margin = new Thickness(0, 0, 8, 0);
        _inputBox.FontSize = 13;
        _inputBox.Background = p.SurfaceElevated;
        _inputBox.Foreground = p.InkPrimary;
        _inputBox.BorderBrush = p.BorderStrong;
        _inputBox.KeyDown += (_, e) =>
        {
            if (e.Key == System.Windows.Input.Key.Enter)
            {
                _ = SendAsync(_inputBox.Text);
                e.Handled = true;
            }
        };
        inputBar.Children.Add(_inputBox);
        Grid.SetRow(inputBar, 3);
        root.Children.Add(inputBar);

        Content = root;
        Closed += (_, _) => _cts?.Cancel();
    }

    private async Task SendAsync(string raw)
    {
        var prompt = raw.Trim();
        if (string.IsNullOrEmpty(prompt)) return;
        _inputBox.Text = "";

        var p = StudioTheme.Palette();
        _history.Add(new AiChatMessage("user", prompt));
        AddBubble(p, isUser: true, prompt);

        var answerBlock = AddBubble(p, isUser: false, "…");
        var sb = new StringBuilder();
        var reasoningSb = new StringBuilder();
        _cts?.Cancel();
        _cts = new CancellationTokenSource();

        try
        {
            var client = new AIVisionClient();
            await client.StreamChatAsync(
                AppSettingsStore.Shared,
                _image.ToPngBytes(),
                _history,
                chunk =>
                {
                    sb.Append(chunk);
                    Dispatcher.Invoke(() =>
                    {
                        answerBlock.Text = reasoningSb.Length > 0
                            ? $"[Thinking]\n{reasoningSb}\n\n{sb}"
                            : sb.ToString();
                        _scroller.ScrollToEnd();
                    });
                },
                rChunk =>
                {
                    reasoningSb.Append(rChunk);
                    Dispatcher.Invoke(() =>
                    {
                        answerBlock.Text = $"[Thinking]\n{reasoningSb}\n\n{sb}";
                        _scroller.ScrollToEnd();
                    });
                },
                _cts.Token);

            _history.Add(new AiChatMessage("assistant", sb.ToString(), reasoningSb.ToString()));
        }
        catch (Exception ex)
        {
            answerBlock.Text = ex.Message;
            answerBlock.Foreground = p.Danger;
        }
    }

    private TextBlock AddBubble(StudioPalette p, bool isUser, string text)
    {
        var tb = new TextBlock
        {
            Text = text,
            TextWrapping = TextWrapping.Wrap,
            FontFamily = StudioTheme.UiFont,
            FontSize = 13,
            Foreground = isUser ? Brushes.White : p.InkPrimary
        };
        var border = new Border
        {
            Background = isUser ? p.Accent : p.SurfaceElevated,
            BorderBrush = isUser ? p.Accent : p.BorderSubtle,
            BorderThickness = new Thickness(1),
            CornerRadius = new CornerRadius(12),
            Padding = new Thickness(12, 9, 12, 9),
            Margin = new Thickness(isUser ? 80 : 0, 0, isUser ? 0 : 40, 10),
            HorizontalAlignment = isUser ? System.Windows.HorizontalAlignment.Right : System.Windows.HorizontalAlignment.Left,
            Child = tb
        };
        _messagesPanel.Children.Add(border);
        _scroller.ScrollToEnd();
        return tb;
    }
}
