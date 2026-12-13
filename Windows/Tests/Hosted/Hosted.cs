using System;
using System.IO;
using System.Linq;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;

namespace DotCursor
{
    // Integration test for a disposable Windows VM only. Never ship it with the app.
    internal static class Hosted
    {
        private static void Require(bool ok, string name)
        {
            if (!ok) throw new InvalidDataException(name);
        }

        // Render only our own WPF visual tree. No screen or other windows are captured.
        private static void Preview(Artwork art, WindowsStore store)
        {
            Lang.Select(LanguageChoice.English);
            var app = new Application();
            var window = new MainWindow(art, store, true);
            var view = (FrameworkElement)window.Content;
            view.Measure(new Size(double.PositiveInfinity, double.PositiveInfinity));
            var rect = new Rect(view.DesiredSize);
            view.Arrange(rect);
            view.UpdateLayout();
            var visual = new DrawingVisual();
            using (var context = visual.RenderOpen())
            {
                context.DrawRectangle(window.Background, null, rect);
            }
            var image = new RenderTargetBitmap((int)Math.Ceiling(rect.Width * 2),
                (int)Math.Ceiling(rect.Height * 2), 192, 192, PixelFormats.Pbgra32);
            image.Render(visual);
            image.Render(view);
            var encoder = new PngBitmapEncoder();
            encoder.Frames.Add(BitmapFrame.Create(image));
            using (var output = File.Create("Windows/bin/Release/net48/Preview.png"))
                encoder.Save(output);
            app.Shutdown();
        }

        [STAThread]
        public static void Main()
        {
            Require(Environment.GetEnvironmentVariable("GITHUB_ACTIONS") == "true"
                && Environment.GetEnvironmentVariable("RUNNER_ENVIRONMENT") == "github-hosted"
                && Environment.GetEnvironmentVariable("RUNNER_OS") == "Windows",
                "Only run on a GitHub-hosted Windows VM.");
            var store = new WindowsStore();
            Require(store.Load().Entries.Count == 0, "Expected a fresh user profile.");
            var art = new Artwork();
            Preview(art, store);
            var before = Artwork.Roles.Concat(new[] { "Wait", "NWPen", "UpArrow" })
                .ToDictionary(role => role, store.Read);
            try
            {
                foreach (var scope in new[] { 2, 1, 0 })
                {
                    var design = art.Designs[scope];
                    var settings = new Snapshot { Choice = design.Id, Scope = scope, Still = scope == 1, Edge = scope == 0 };
                    store.Apply(art, design, settings, false);
                    var saved = store.Load();
                    Require(saved.Entries.Count == Artwork.Counts[scope], "Unexpected backup size");
                    foreach (var pair in before)
                    {
                        var current = store.Read(pair.Key);
                        if (saved.Entries.TryGetValue(pair.Key, out var entry))
                        {
                            Require(entry.Owns(current) && entry.Original.Same(pair.Value), "Invalid backup for " + pair.Key);
                            Require(Path.GetExtension(current.Text) == (settings.Still ? ".cur" : ".ani"), "File format");
                            WindowsStore.Validate(current.Text);
                        }
                        else Require(current.Same(pair.Value), "Unrelated setting changed: " + pair.Key);
                    }
                    Console.WriteLine("Applied and reloaded {0} Windows cursors.", saved.Entries.Count);
                }
            }
            finally
            {
                store.Apply(art, art.Designs[0], new Snapshot(), true);
                Require(store.Load().Entries.Count == 0 && before.All(p => p.Value.Same(store.Read(p.Key))),
                    "A Windows cursor did not return to its original state.");
                Console.WriteLine("Verified exact restoration of the original registry types and values.");
            }
        }
    }
}
