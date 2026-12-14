using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Automation;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;
using static DotCursor.Lang;

namespace DotCursor
{
    internal sealed class MainWindow : Window
    {
        private static readonly Brush Ink = Paint(0x1E2C48), Blue = Paint(0x455EC9), Muted = Paint(0x566683);
        private static readonly Brush Line = Paint(0xDDE5F4), Tint = Paint(0xE1ECFF);
        private static readonly Brush White = Brushes.White;
        private static readonly ControlTemplate Rounded = ButtonFace();

        private readonly Artwork art;
        private readonly WindowsStore store;
        private readonly StackPanel page = new StackPanel { Width = 820, Margin = new Thickness(26, 20, 26, 20) };
        private readonly TextBlock active = Label("", 13, Muted), note = Label("", 13, Muted);
        private readonly TextBlock name = Label("", 19, Ink, true), cycle = Label("", 12, Muted);
        private readonly TextBlock status = Label("", 13, Muted);
        private readonly Dictionary<TextBlock, string> captions = new Dictionary<TextBlock, string>();
        private readonly TextBlock languageCaption = Label("", 13, Blue);
        private readonly bool verifying;
        private Snapshot lastApplied;
        private string statusKey = "仅修改当前用户的指针，退出后仍然生效。";
        private void SetStatus(string key) { statusKey = key; status.Text = T(key); }
        private readonly UniformGrid tabs = Row(6), designs = Row(4), roles = Row(6), scopes = Row(3);
        private readonly CheckBox edge = new CheckBox { FontSize = 14, Foreground = Ink };
        private readonly CheckBox still = new CheckBox { FontSize = 14, Foreground = Ink };
        private readonly Border backdrop = new Border { Height = 245, CornerRadius = new CornerRadius(19) };
        private readonly Image image = new Image { Stretch = Stretch.Uniform, SnapsToDevicePixels = true };
        private readonly DispatcherTimer timer = new DispatcherTimer(DispatcherPriority.Render);
        private readonly string[] scopeLabels = { "仅箭头", "常用", "全套" };
        private readonly TextBlock scopeHint = Label("", 13, Muted);
        private readonly Dictionary<string, BitmapSource> posters = new Dictionary<string, BitmapSource>();
        private readonly List<BitmapSource> film = new List<BitmapSource>();
        private Design choice;
        private int scope, role, frame;
        private Sprite sprite;
        private bool dark, actual, busy;
        private Button sizeButton, darkButton, restoreButton;

        public MainWindow(Artwork artwork, WindowsStore windows, bool verify)
        {
            art = artwork; store = windows; verifying = verify;
            var saved = verify ? new Snapshot() : store.Load();
            choice = art.Designs.Find(d => d.Id == saved.Choice) ?? art.Designs[0];
            scope = saved.Scope;
            edge.IsChecked = saved.Edge;
            still.IsChecked = saved.Entries.Count == 0 ? !verify && !SystemParameters.ClientAreaAnimation : saved.Still;
            Title = "DotCursor";
            WindowStartupLocation = WindowStartupLocation.CenterScreen;
            SizeToContent = SizeToContent.WidthAndHeight;
            MaxWidth = Math.Max(400, SystemParameters.WorkArea.Width - 28);
            MaxHeight = Math.Max(300, SystemParameters.WorkArea.Height - 36);
            ResizeMode = ResizeMode.CanMinimize;
            FontFamily = new FontFamily("Microsoft YaHei UI, Segoe UI");
            Background = Gradient(0xF9FCFF, 0xF1F4FF);
            UseLayoutRounding = true;
            TextOptions.SetTextFormattingMode(this, TextFormattingMode.Display);
            var logo = new BitmapImage();
            using (var m = new MemoryStream(art.Logo))
            {
                logo.BeginInit(); logo.CacheOption = BitmapCacheOption.OnLoad; logo.StreamSource = m; logo.EndInit(); logo.Freeze();
            }
            var header = Horizontal();
            header.Children.Add(new Image { Source = logo, Width = 42, Height = 42, Margin = new Thickness(0, 0, 10, 0) });
            header.Children.Add(Label("DotCursor", 27, Ink, true));
            var badges = Horizontal();
            badges.Children.Add(active); active.Margin = new Thickness(0, 0, 14, 0);
            var languages = Clicker(languageCaption, ShowLanguages, false, 100, 33);
            languages.ToolTip = "Language · 简体中文 / English";
            languages.Margin = new Thickness(0, 0, 8, 0);
            languages.ContextMenu = new ContextMenu { PlacementTarget = languages, Placement = PlacementMode.Bottom };
            languageButton = languages;
            languages.ContextMenuOpening += (o, e) => PopulateLanguages(languages.ContextMenu);
            badges.Children.Add(languages);
            badges.Children.Add(Clicker(Caption("使用说明", 13, Blue), Help, false, 75, 33));
            page.Children.Add(Pair(header, badges));
            var main = Horizontal();
            main.Margin = new Thickness(0, 19, 0, 22);
            main.Children.Add(LeftPane());
            main.Children.Add(new Border { Width = 1, Background = Line, Margin = new Thickness(20, 1, 20, 1) });
            main.Children.Add(RightPane());
            page.Children.Add(main);
            page.Children.Add(new Border { Height = 1, Background = Line, Margin = new Thickness(0, 0, 0, 18) });
            var footer = Horizontal();
            restoreButton = Clicker(Caption("恢复原指针", 14, Ink, true), () => Change(true), false, 142, 40);
            footer.Children.Add(restoreButton);
            var apply = Clicker(Caption("应用指针", 14, White, true), () => Change(false), false, 132, 40);
            apply.Background = Blue; apply.BorderBrush = Blue; apply.Margin = new Thickness(10, 0, 0, 0);
            footer.Children.Add(apply);
            status.MaxWidth = 517; status.TextWrapping = TextWrapping.Wrap;
            page.Children.Add(Pair(status, footer));
            Content = new Viewbox { Stretch = Stretch.Uniform, StretchDirection = StretchDirection.DownOnly, Child = page };
            timer.Tick += (o, e) => AdvanceFrame();
            StateChanged += (o, e) =>
            {
                if (WindowState == WindowState.Minimized) timer.Stop();
                else if (film.Count > 1) timer.Start();
            };
            still.Click += (o, e) => RefreshPreview();
            edge.Click += (o, e) => RefreshPreview();
            KeyDown += (o, e) => { if (e.Key == Key.R && Keyboard.Modifiers == ModifierKeys.Control && restoreButton.IsEnabled) Change(true); };
            Closing += (o, e) => { if (busy) e.Cancel = true; else timer.Stop(); };
            lastApplied = saved;
            Localize();
        }

        private readonly Button languageButton;
        private TextBlock Caption(string key, double size, Brush brush, bool bold = false)
        {
            var label = Label(T(key), size, brush, bold);
            captions.Add(label, key);
            return label;
        }

        private void ShowLanguages()
        {
            PopulateLanguages(languageButton.ContextMenu);
            languageButton.ContextMenu.IsOpen = true;
        }

        private void PopulateLanguages(ContextMenu menu)
        {
            menu.Items.Clear();
            foreach (LanguageChoice option in Enum.GetValues(typeof(LanguageChoice)))
            {
                var item = new MenuItem
                {
                    Header = option == LanguageChoice.System ? T("跟随系统") :
                        (option == LanguageChoice.Chinese ? "简体中文" : "English"),
                    IsChecked = option == Lang.Mode
                };
                item.Click += (o, e) => SelectLanguage(option);
                menu.Items.Add(item);
            }
        }

        private void SelectLanguage(LanguageChoice option)
        {
            if (busy || Lang.Mode == option) return;
            try { Lang.Select(option, verifying ? null : Lang.Preferences); }
            catch (Exception e) when (e is IOException || e is UnauthorizedAccessException)
            {
                SetStatus("无法保存语言偏好。");
                return;
            }
            Localize();
        }

        private void Localize()
        {
            FontFamily = new FontFamily(InEnglish ? "Segoe UI, Microsoft YaHei UI" : "Microsoft YaHei UI, Segoe UI");
            foreach (var item in captions) item.Key.Text = T(item.Value);
            languageCaption.Text = InEnglish ? "English  ▾" : "简体中文  ▾";
            AutomationProperties.SetName(languageButton, T("语言"));
            edge.Content = T("浅色描边");
            still.Content = T("关闭动画");
            SetStatus(statusKey);
            ShowActive(lastApplied);
            SetBackground();
            Redraw();
        }

        private FrameworkElement LeftPane()
        {
            var left = new StackPanel { Width = 320 };
            var preview = new Grid();
            preview.Children.Add(image);
            var controls = Horizontal();
            sizeButton = Clicker(Label("", 12, Ink), () => { actual = !actual; RefreshPreview(); }, false, 78, 30);
            darkButton = Clicker(Label("", 12, Ink), () => { dark = !dark; SetBackground(); }, false, 53, 30);
            darkButton.Margin = new Thickness(7, 0, 0, 0);
            controls.Children.Add(sizeButton); controls.Children.Add(darkButton);
            var top = Pair(name, controls); top.VerticalAlignment = VerticalAlignment.Top; top.Margin = new Thickness(14);
            preview.Children.Add(top);
            cycle.VerticalAlignment = VerticalAlignment.Bottom; cycle.HorizontalAlignment = HorizontalAlignment.Right;
            cycle.Margin = new Thickness(16);
            preview.Children.Add(cycle);
            backdrop.Child = preview; left.Children.Add(backdrop); SetBackground();
            var scopeTitle = Caption("应用范围", 16, Ink, true);
            scopeTitle.Margin = new Thickness(0, 20, 0, 10);
            left.Children.Add(scopeTitle); left.Children.Add(scopes);
            scopeHint.TextWrapping = TextWrapping.Wrap; scopeHint.LineHeight = 20;
            scopeHint.Height = 47; scopeHint.Margin = new Thickness(2, 9, 2, 6);
            left.Children.Add(scopeHint);
            var check = Pair(edge, still);
            check.Margin = new Thickness(3, 6, 4, 0);
            left.Children.Add(check);
            return left;
        }

        private FrameworkElement RightPane()
        {
            var right = new StackPanel { Width = 459 };
            right.Children.Add(Pair(Caption("白云动效", 17, Ink, true), Caption("6 个系列   ·   24 款", 13, Muted)));
            tabs.Margin = new Thickness(-3, 12, -3, 11); right.Children.Add(tabs);
            designs.Margin = new Thickness(-3, 0, -3, 0); right.Children.Add(designs);
            note.Margin = new Thickness(1, 11, 0, 15); right.Children.Add(note);
            right.Children.Add(new Border { Height = 1, Background = Line, Margin = new Thickness(0, 0, 0, 14) });
            right.Children.Add(Pair(Caption("指针预览", 16, Ink, true), Caption("点选图标查看动作", 12, Muted)));
            roles.Margin = new Thickness(-3, 10, -3, -3); right.Children.Add(roles);
            return right;
        }

        private void Redraw()
        {
            tabs.Children.Clear(); designs.Children.Clear(); roles.Children.Clear(); scopes.Children.Clear();
            foreach (var group in art.Designs.GroupBy(d => d.Group))
            {
                bool selected = group.Key == choice.Group;
                tabs.Children.Add(Clicker(Label(T(group.Key), InEnglish ? 13 : 14, selected ? Blue : Ink, selected),
                    () => Choose(group.First()), selected, 0, 35));
            }
            foreach (var d in art.Designs.Where(d => d.Group == choice.Group))
            {
                var b = Clicker(Card(d.Id, T(d.Title), d.Poster, 63, d == choice), () => Choose(d), choice == d, 0, 103);
                b.ToolTip = T(d.Note); designs.Children.Add(b);
            }
            for (int i = 0; i < 3; i++)
            {
                int index = i;
                scopes.Children.Add(Clicker(Label(T(scopeLabels[i]), 14, i == scope ? Blue : Ink, i == scope), () =>
                {
                    scope = index; if (role >= Artwork.Counts[scope]) role = 0; Redraw();
                }, scope == i, 0, 36));
            }
            scopeHint.Text = T(new[] {"只替换普通箭头，保留其他指针。","替换箭头、链接、禁止、加载和帮助，保留系统文本和绘图指针。",
                "替换 12 种指针，保留系统忙碌和手写指针。"}[scope]);
            for (int i = 0; i < Artwork.Roles.Length; i++)
            {
                int index = i;
                string id = choice.Key(Artwork.Roles[i]);
                var b = Clicker(Card(id, T(Artwork.Names[i]), i == 0 ? choice.Poster : 0, 39, role == i),
                    () => { role = index; Redraw(); }, i == role, 0, 73);
                b.IsEnabled = i < Artwork.Counts[scope]; b.Opacity = b.IsEnabled ? 1 : .4;
                roles.Children.Add(b);
            }
            RefreshPreview();
        }

        private void Choose(Design selected) { choice = selected; role = 0; Redraw(); }
        private FrameworkElement Card(string id, string title, int poster, double size, bool on)
        {
            var card = new StackPanel { VerticalAlignment = VerticalAlignment.Center };
            if (!posters.TryGetValue(id, out var thumb)) posters.Add(id, thumb = Picture(id, poster, false));
            card.Children.Add(new Image { Source = thumb, Width = size, Height = size, Margin = new Thickness(0, 0, 0, 4) });
            var label = Label(title, size > 40 ? 14 : 12, on ? Blue : Ink, on);
            label.HorizontalAlignment = HorizontalAlignment.Center; card.Children.Add(label); return card;
        }
        private BitmapSource Picture(string id, int i, bool outline)
        {
            var data = new byte[Sprite.Bytes];
            Buffer.BlockCopy(art.Pixels(id), i * Sprite.Bytes, data, 0, data.Length);
            if (outline) CursorEncoder.Outline(data, Sprite.Side);
            var b = BitmapSource.Create(Sprite.Side, Sprite.Side, 96, 96, PixelFormats.Pbgra32, null, data, Sprite.Side * 4);
            b.Freeze(); return b;
        }
        private void RefreshPreview()
        {
            timer.Stop(); film.Clear(); frame = 0;
            sprite = art.Sprites[choice.Key(Artwork.Roles[role])];
            int count = still.IsChecked == true ? 1 : sprite.Count;
            for (int i = 0; i < count; i++) film.Add(Picture(sprite.Id, i, edge.IsChecked == true));
            image.Height = image.Width = actual ? 32 : 154;
            ((TextBlock)sizeButton.Content).Text = T(actual ? "放大预览" : "原尺寸");
            name.Text = T(role == 0 ? choice.Title : Artwork.Names[role]);
            cycle.Text = count == 1 ? T("静态") : T("{0} 秒循环", (sprite.Ticks / 60.0).ToString("0.00"));
            string motion = role == 0 ? choice.Note : art.RoleNotes[Artwork.Roles[role]];
            note.Text = T(still.IsChecked == true ? "已关闭动画，所有选中的指针均显示为静态。" : motion);
            ShowFrame(); if (count > 1) timer.Start();
        }
        private void AdvanceFrame()
        {
            frame = (frame + 1) % film.Count;
            ShowFrame();
        }
        private void ShowFrame()
        {
            image.Source = film[frame];
            timer.Interval = TimeSpan.FromSeconds(Math.Max(1, sprite.Duration(frame)) / 60.0);
        }
        private void SetBackground()
        {
            backdrop.Background = dark ? Gradient(0x364362, 0x1D2439) : Gradient(0xD5EFFF, 0xDCD8FF);
            name.Foreground = dark ? White : Ink; cycle.Foreground = dark ? White : Muted;
            ((TextBlock)darkButton.Content).Text = T(dark ? "浅色" : "深色");
        }
        private void ShowActive(Snapshot state)
        {
            lastApplied = state;
            Design d = art.Designs.Find(s => s.Id == state.Choice);
            active.Text = state.Entries.Count > 0 && d != null ? T("上次应用 · {0} / {1}", T(d.Title), T(scopeLabels[state.Scope])) : T("尚未应用");
            restoreButton.IsEnabled = state.Entries.Count > 0;
            restoreButton.Opacity = state.Entries.Count > 0 ? 1 : 0.55;
        }
        private async void Change(bool restore)
        {
            if (busy) return;
            busy = true; page.IsEnabled = false;
            SetStatus(restore ? "正在恢复…" : "正在准备指针…");
            var options = new Snapshot { Choice = choice.Id, Scope = scope, Edge = edge.IsChecked == true, Still = still.IsChecked == true };
            var selected = choice;
            try
            {
                Snapshot result = await Task.Run(() => store.Apply(art, selected, options, restore));
                ShowActive(result);
                SetStatus(restore ? "已恢复 DotCursor 改过的指针。" : "已应用 · 关闭窗口后仍然有效。");
            }
            catch (Exception ex)
            {
                SetStatus("指针更改未完成");
                try { ShowActive(store.Load()); } catch (Exception) { SetStatus("无法读取备份，请保留原文件。"); }
                MessageBox.Show(this, ex.Message, "DotCursor", MessageBoxButton.OK, MessageBoxImage.Warning);
            }
            finally { busy = false; page.IsEnabled = true; }
        }
        private void Help()
        {
            var instructions = new[] {
                T("选一朵云，再点下方图标预览不同状态。点“应用指针”后才会修改当前用户的设置。"),
                T("原尺寸按默认指针大小预览，实际大小受 Windows 设置影响。"),
                T("按 Ctrl+R 可恢复原指针。卸载前先恢复，再删除应用及 {0} 文件夹。", @"%LOCALAPPDATA%\DotCursor"),
                T("如果 Windows 主题或其他应用改过指针，恢复时会跳过这些改动。")
            };
            MessageBox.Show(this, string.Join("\n\n", instructions), "DotCursor · " + T("使用说明"));
        }
        internal void VerifyLayout()
        {
            foreach (LanguageChoice mode in new[] { LanguageChoice.Chinese, LanguageChoice.English })
            {
                var menu = languageButton.ContextMenu;
                PopulateLanguages(menu);
                ((MenuItem)menu.Items[(int)mode]).RaiseEvent(new RoutedEventArgs(MenuItem.ClickEvent));
                if (Lang.Mode != mode || T("应用指针") != (mode == LanguageChoice.English ? "Apply pointers" : "应用指针"))
                    throw new InvalidDataException("The language menu did not switch the interface.");
                VerifyDesigns();
                for (role = 1; role < Artwork.Roles.Length; role++)
                {
                    RefreshPreview();
                    string motion = art.RoleNotes[Artwork.Roles[role]];
                    if (film.Count != 24 || note.Text != T(motion) || (InEnglish && note.Text == motion))
                        throw new InvalidDataException("Missing role preview: " + Artwork.Roles[role]);
                }
                var previous = choice;
                role = 6; dark = true; actual = true; edge.IsChecked = true; still.IsChecked = true;
                SelectLanguage(LanguageChoice.System);
                if (choice != previous || role != 6 || !dark || !actual || edge.IsChecked != true ||
                    still.IsChecked != true || film.Count != 1 || scope != 2)
                    throw new InvalidDataException("A language change affected the selected pointer.");
                dark = actual = false; edge.IsChecked = still.IsChecked = false;
            }
            timer.Stop();
        }

        private void VerifyDesigns()
        {
            foreach (var d in art.Designs)
            {
                Choose(d);
                if (name.Text != T(d.Title) || note.Text != T(d.Note) ||
                    (InEnglish && (name.Text == d.Title || note.Text == d.Note || T(d.Group) == d.Group)))
                    throw new InvalidDataException("Untranslated style: " + d.Id);
                if (film.Count != art.Sprites[d.Id].Count || timer.IsEnabled != (film.Count > 1))
                    throw new InvalidDataException("Unexpected animation state: " + d.Id);
                for (int i = 0; i < film.Count; i++)
                {
                    AdvanceFrame();
                    if (image.Source != film[(i + 1) % film.Count]) throw new InvalidDataException("Animation frame did not advance.");
                }
                if (designs.Children.Count != 4 || roles.Children.Count != 12) throw new InvalidDataException(d.Id);
                page.Measure(new Size(872, 600)); page.Arrange(new Rect(page.DesiredSize)); page.UpdateLayout();
                if (image.Source == null || image.ActualWidth <= 0 || ((Button)designs.Children[0]).ActualWidth <= 0)
                    throw new InvalidDataException("Preview did not render.");
            }
            timer.Stop();
        }

        private static FrameworkElement Pair(FrameworkElement a, FrameworkElement b)
        {
            var box = new DockPanel(); DockPanel.SetDock(b, Dock.Right); box.Children.Add(b); box.Children.Add(a); return box;
        }
        private static StackPanel Horizontal() => new StackPanel { Orientation = Orientation.Horizontal };
        private static UniformGrid Row(int columns) => new UniformGrid { Columns = columns };
        private static TextBlock Label(string text, double size, Brush brush, bool bold = false) => new TextBlock
        {
            Text = text,
            FontSize = size,
            Foreground = brush,
            FontWeight = bold ? FontWeights.SemiBold : FontWeights.Normal,
            VerticalAlignment = VerticalAlignment.Center
        };
        private static Color ColorOf(int hex) => Color.FromRgb((byte)(hex >> 16), (byte)(hex >> 8), (byte)hex);
        private static Brush Paint(int hex) => new SolidColorBrush(ColorOf(hex));
        private static Brush Gradient(int start, int end) => new LinearGradientBrush(ColorOf(start), ColorOf(end), 42);
        private static ControlTemplate ButtonFace()
        {
            var border = new FrameworkElementFactory(typeof(Border));
            border.SetValue(Border.CornerRadiusProperty, new CornerRadius(11));
            border.SetValue(Border.BackgroundProperty, new TemplateBindingExtension(Control.BackgroundProperty));
            border.SetValue(Border.BorderBrushProperty, new TemplateBindingExtension(Control.BorderBrushProperty));
            border.SetValue(Border.BorderThicknessProperty, new TemplateBindingExtension(Control.BorderThicknessProperty));
            var child = new FrameworkElementFactory(typeof(ContentPresenter));
            child.SetValue(ContentPresenter.ContentProperty, new TemplateBindingExtension(ContentControl.ContentProperty));
            child.SetValue(FrameworkElement.HorizontalAlignmentProperty, HorizontalAlignment.Center);
            child.SetValue(FrameworkElement.VerticalAlignmentProperty, VerticalAlignment.Center);
            border.AppendChild(child);
            return new ControlTemplate(typeof(Button)) { VisualTree = border };
        }
        private static Button Clicker(FrameworkElement content, Action action, bool on, double width, double height)
        {
            var b = new Button
            {
                Content = content,
                Height = height,
                Template = Rounded,
                Cursor = Cursors.Hand,
                Background = on ? Tint : White,
                BorderBrush = on ? Blue : Line,
                BorderThickness = new Thickness(on ? 1.7 : 1),
                Margin = width == 0 ? new Thickness(3) : new Thickness(0)
            };
            if (content is StackPanel card && card.Children.OfType<TextBlock>().FirstOrDefault() is TextBlock caption)
                AutomationProperties.SetName(b, caption.Text);
            if (width > 0) b.Width = width;
            b.Click += (o, e) => action();
            b.MouseEnter += (o, e) => b.BorderBrush = Blue;
            b.MouseLeave += (o, e) => b.BorderBrush = (on || b.Background == Blue) ? Blue : Line;
            return b;
        }
    }
}
