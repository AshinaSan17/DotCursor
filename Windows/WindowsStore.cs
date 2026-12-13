using Microsoft.Win32;
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Xml.Linq;

namespace DotCursor
{
    internal sealed class WindowsStore : ICursorStore
    {
        private const string Key = @"Control Panel\Cursors";
        private readonly string root = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "DotCursor");
        private string Backup => Path.Combine(root, "Before.xml");

        [DllImport("user32.dll", CharSet = CharSet.Unicode, ExactSpelling = true, SetLastError = true)]
        private static extern IntPtr LoadCursorFromFileW(string name);
        [DllImport("user32.dll", SetLastError = true)]
        private static extern bool DestroyCursor(IntPtr cursor);
        [DllImport("user32.dll", CharSet = CharSet.Unicode, ExactSpelling = true, SetLastError = true)]
        private static extern bool SystemParametersInfoW(uint action, uint param, IntPtr value, uint flags);

        public static void Validate(string path)
        {
            IntPtr handle = LoadCursorFromFileW(path);
            if (handle == IntPtr.Zero)
            {
                int error = Marshal.GetLastWin32Error();
                throw new Win32Exception(error, Lang.T("Windows 无法载入 {0}（Win32 {1}）。", Path.GetFileName(path), error));
            }
            DestroyCursor(handle);
        }
        public void Refresh()
        {
            const uint SPI_SETCURSORS = 0x0057, SPIF_SENDCHANGE = 2;
            if (!SystemParametersInfoW(SPI_SETCURSORS, 0, IntPtr.Zero, SPIF_SENDCHANGE))
                throw new Win32Exception(Marshal.GetLastWin32Error(), Lang.T("Windows 未能重新载入指针。"));
        }

        public Value Read(string role)
        {
            using (var key = Registry.CurrentUser.OpenSubKey(Key))
            {
                if (key == null) throw new IOException(Lang.T("未找到当前用户的鼠标设置。"));
                var raw = key.GetValue(role, null, RegistryValueOptions.DoNotExpandEnvironmentNames);
                if (raw == null) return new Value(0, "");
                if (!(raw is string text)) throw new IOException(Lang.T("无法备份 {0} 的现有设置。", role));
                return new Value((int)key.GetValueKind(role), text);
            }
        }
        public void Write(string role, Value value)
        {
            if (!Artwork.Roles.Contains(role)) throw new InvalidOperationException();
            using (var key = Registry.CurrentUser.OpenSubKey(Key, true))
            {
                if (key == null) throw new IOException(Lang.T("无法保存当前用户的鼠标设置。"));
                if (value.Kind == 0) key.DeleteValue(role, false);
                else key.SetValue(role, value.Text, (RegistryValueKind)value.Kind);
            }
        }

        public Snapshot Load() => File.Exists(Backup) ? Snapshot.Parse(XElement.Load(Backup)) : new Snapshot();
        public void Save(Snapshot state)
        {
            Directory.CreateDirectory(root);
            string temp = Path.Combine(root, Guid.NewGuid().ToString("N") + ".tmp");
            try
            {
                using (var stream = new FileStream(temp, FileMode.CreateNew, FileAccess.Write, FileShare.None))
                {
                    state.ToXml().Save(stream);
                    stream.Flush(true);
                }
                Snapshot.Parse(XElement.Load(temp));
                if (File.Exists(Backup)) File.Replace(temp, Backup, null);
                else File.Move(temp, Backup);
            }
            finally { if (File.Exists(temp)) File.Delete(temp); }
        }

        public string Store(string id, byte[] bytes, bool animated)
        {
            var folder = Path.Combine(root, "Cursors");
            Directory.CreateDirectory(folder);
            string digest;
            using (var sha = SHA256.Create()) digest = BitConverter.ToString(sha.ComputeHash(bytes), 0, 12).Replace("-", "");
            var file = Path.Combine(folder, id + "-" + digest + (animated ? ".ani" : ".cur"));
            if (!File.Exists(file))
            {
                string tmp = file + "." + Guid.NewGuid().ToString("N") + ".tmp";
                try { File.WriteAllBytes(tmp, bytes); File.Move(tmp, file); }
                finally { if (File.Exists(tmp)) File.Delete(tmp); }
            }
            if (!File.ReadAllBytes(file).SequenceEqual(bytes)) throw new IOException(Lang.T("文件内容与素材不一致。"));
            Validate(file);
            return file;
        }
        public Snapshot Apply(Artwork art, Design design, Snapshot settings, bool restore)
        {
            var previous = Load();
            var targets = new Dictionary<string, string>();
            if (!restore)
            {
                foreach (string role in Artwork.Roles.Take(Artwork.Counts[settings.Scope]))
                {
                    string id = design.Key(role);
                    targets.Add(role, Store(id, art.FileBytes(id, settings.Still, settings.Edge), art.Sprites[id].Animated(settings.Still)));
                }
            }
            return Changes.Commit(this, previous, restore ? new Snapshot() : settings, targets);
        }
    }
}
