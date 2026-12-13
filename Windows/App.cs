using System;
using System.IO;
using System.Threading;
using System.Windows;

namespace DotCursor
{
    internal static class App
    {
        [STAThread]
        public static int Main(string[] args)
        {
            bool verify = args.Length == 1 && args[0] == "--check";
            try
            {
                using (var guard = new Mutex(true, @"Local\DotCursor.CloudPointer", out var first))
                {
                    if (!first) return 2;
                    if (!verify) Lang.Load(Lang.Preferences);
                    var app = new Application();
                    var art = new Artwork();
                    var window = new MainWindow(art, new WindowsStore(), verify);
                    if (verify)
                    {
                        // Non-interactive smoke test. Do not read or change current user settings.
                        window.VerifyLayout();
                        ValidateFiles(art);
                        app.Shutdown();
                        return 0;
                    }
                    return app.Run(window);
                }
            }
            catch (Exception e)
            {
                if (verify) { Console.Error.WriteLine(e); return 1; }
                MessageBox.Show(Lang.T("无法启动 DotCursor。") + "\n" + e.Message, "DotCursor", MessageBoxButton.OK, MessageBoxImage.Warning);
                return 1;
            }
        }

        private static void ValidateFiles(Artwork art)
        {
            string root = Path.Combine(Path.GetTempPath(), "DotCursor-Test-" + Guid.NewGuid().ToString("N"));
            Directory.CreateDirectory(root);
            try
            {
                foreach (var s in art.Sprites.Values)
                    foreach (bool still in new[] { false, true })
                        foreach (bool edge in new[] { false, true })
                        {
                            string path = Path.Combine(root, s.Id + (s.Animated(still) ? ".ani" : ".cur"));
                            File.WriteAllBytes(path, art.FileBytes(s.Id, still, edge));
                            try { WindowsStore.Validate(path); }
                            finally { File.Delete(path); }
                        }
            }
            finally { Directory.Delete(root, false); }
        }
    }
}
