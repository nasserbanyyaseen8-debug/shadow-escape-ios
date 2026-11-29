using System.IO;
using RootedEchoes.Core;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEditor.Callbacks;
using UnityEditor.iOS.Xcode;
using UnityEngine;

namespace RootedEchoes.Editor
{
    /// <summary>Writes Nasser credit metadata and the originality notice into the generated Info.plist.</summary>
    public sealed class IOSMetadataPostProcessor : IPostprocessBuildWithReport
    {
        public int callbackOrder => 100;

        public void OnPostprocessBuild(BuildReport report)
        {
            if (report.summary.platform != BuildTarget.iOS) return;

            string plistPath = Path.Combine(report.summary.outputPath, "Info.plist");
            if (!File.Exists(plistPath))
            {
                Debug.LogWarning("Rooted Echoes: Info.plist not found at " + plistPath);
                return;
            }

            var plist = new PlistDocument();
            plist.ReadFromString(File.ReadAllText(plistPath));

            plist.root.SetString("CFBundleDisplayName", GameConstants.Product);
            plist.root.SetString("NSHumanReadableCopyright", GameConstants.CreditsLine1);
            plist.root.SetString("NasserDeveloper", "Nasser");
            plist.root.SetString("NasserCreator", "Nasser");
            plist.root.SetString("NasserDesigner", "Nasser");
            plist.root.SetString("NasserDesignerCredit", GameConstants.CreditsLine2);
            plist.root.SetString("NasserCredits", GameConstants.CreditsLine1 + " | " + GameConstants.CreditsLine2);
            plist.root.SetString("OriginalityNotice", GameConstants.OriginalityNotice);
            plist.root.SetBoolean("UIRequiresFullScreen", true);

            var iphoneOrientations = plist.root.CreateArray("UISupportedInterfaceOrientations");
            iphoneOrientations.AddString("UIInterfaceOrientationLandscapeLeft");
            iphoneOrientations.AddString("UIInterfaceOrientationLandscapeRight");
            var ipadOrientations = plist.root.CreateArray("UISupportedInterfaceOrientations~ipad");
            ipadOrientations.AddString("UIInterfaceOrientationLandscapeLeft");
            ipadOrientations.AddString("UIInterfaceOrientationLandscapeRight");

            File.WriteAllText(plistPath, plist.WriteToString());
            Debug.Log("Rooted Echoes: iOS metadata credits Nasser.");
        }
    }
}
