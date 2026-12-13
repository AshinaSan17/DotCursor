using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Reflection;
using System.Runtime.Serialization.Json;

namespace DotCursor
{
    internal enum LanguageChoice { System, Chinese, English }

    internal static class Lang
    {
        private static readonly Dictionary<string, string> English = LoadTable();
        internal static LanguageChoice Mode { get; private set; }
        internal static bool InEnglish => Resolve(Mode, CultureInfo.CurrentUICulture.Name) == LanguageChoice.English;
        internal static LanguageChoice Resolve(LanguageChoice requested, string locale)
        {
            if (requested != LanguageChoice.System) return requested;
            return locale.Split('-', '_')[0].Equals("zh", StringComparison.OrdinalIgnoreCase)
                ? LanguageChoice.Chinese : LanguageChoice.English;
        }

        private static Dictionary<string, string> LoadTable()
        {
            var reader = new DataContractJsonSerializer(typeof(Dictionary<string, string>),
                new DataContractJsonSerializerSettings { UseSimpleDictionaryFormat = true });
            using (var data = Assembly.GetExecutingAssembly().GetManifestResourceStream("en.json"))
                return (Dictionary<string, string>)reader.ReadObject(data);
        }

        internal static string T(string chinese, params object[] values)
        {
            var text = InEnglish && English.TryGetValue(chinese, out var translated) ? translated : chinese;
            return values.Length == 0 ? text : string.Format(CultureInfo.CurrentCulture, text, values);
        }

        // Language is independent of the cursor backup. Changing one never writes the other.
        internal static string Preferences => Path.Combine(
            Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "DotCursor", "Language.txt");

        internal static void Load(string path)
        {
            Mode = LanguageChoice.System;
            try
            {
                if (!File.Exists(path)) return;
                var code = File.ReadAllText(path).Trim();
                if (code == "zh-Hans") Mode = LanguageChoice.Chinese;
                else if (code == "en") Mode = LanguageChoice.English;
            }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
        }

        internal static void Select(LanguageChoice choice, string path = null)
        {
            if (path != null)
            {
                if (choice == LanguageChoice.System)
                {
                    if (File.Exists(path)) File.Delete(path);
                }
                else
                {
                    Directory.CreateDirectory(Path.GetDirectoryName(path));
                    File.WriteAllText(path, choice == LanguageChoice.English ? "en" : "zh-Hans");
                }
            }
            Mode = choice;
        }
    }
}
