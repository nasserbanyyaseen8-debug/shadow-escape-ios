# Git setup — Rooted Echoes (Unity 2D URP)

This repository replaces the previous point-and-click build with the original 5-chapter URP puzzle game.

The project root is this folder (`UnityDreamEscapeURP`). Heavy generated folders are excluded by `.gitignore`:

- `Library/`
- `Temp/`
- `Obj/`
- `Build/`
- `Builds/`
- `Logs/`
- `UserSettings/`

## 1. Initialise and replace the repository contents

Run these commands from PowerShell inside this folder:

```powershell
cd "C:\Users\lenovo\Documents\Default Project\UnityDreamEscapeURP"

git init -b main
git remote add origin https://github.com/nasserbanyyaseen8-debug/shadow-escape-ios.git

git add .
git status

git commit -m "Replace project with original 5-chapter Unity 2D URP puzzle game"
git push -u origin main --force
```

`--force` is intentional: it replaces the obsolete 6-chapter / 300-level build with the new URP campaign.

If `main` already exists remotely and you prefer to keep a backup branch first:

```powershell
git branch backup-old-build origin/main
git push origin backup-old-build
```

## 2. Set GitHub Actions secrets

Install/login to GitHub CLI:

```powershell
gh auth login
```

Set Unity activation secrets (use **one** of these options):

```powershell
# Option A — Unity license file contents
gh secret set UNITY_LICENSE --repo nasserbanyyaseen8-debug/shadow-escape-ios --body "$(Get-Content .\unity.ulf -Raw)"

# Option B — Unity account email/password
gh secret set UNITY_EMAIL --repo nasserbanyyaseen8-debug/shadow-escape-ios
gh secret set UNITY_PASSWORD --repo nasserbanyyaseen8-debug/shadow-escape-ios
```

Do **not** paste passwords into chat, source files, README, or workflow YAML.

Set iOS signing secrets:

```powershell
gh secret set BUILD_CERTIFICATE_BASE64 --repo nasserbanyyaseen8-debug/shadow-escape-ios
gh secret set P12_PASSWORD --repo nasserbanyyaseen8-debug/shadow-escape-ios
gh secret set MOBILEPROVISION_BASE64 --repo nasserbanyyaseen8-debug/shadow-escape-ios
gh secret set KEYCHAIN_PASSWORD --repo nasserbanyyaseen8-debug/shadow-escape-ios

# Optional but recommended for manual signing/export
gh secret set IOS_TEAM_ID --repo nasserbanyyaseen8-debug/shadow-escape-ios
gh secret set IOS_PROVISIONING_PROFILE_NAME --repo nasserbanyyaseen8-debug/shadow-escape-ios
gh secret set IOS_CODE_SIGN_IDENTITY --repo nasserbanyyaseen8-debug/shadow-escape-ios
gh secret set IOS_BUNDLE_ID --repo nasserbanyyaseen8-debug/shadow-escape-ios
```

Generate the two base64 values on macOS or PowerShell:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\path\to\cert.p12"))
[Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\path\to\profile.mobileprovision"))
```

## 3. Trigger the build

```powershell
gh workflow run build-ios-ipa.yml --repo nasserbanyyaseen8-debug/shadow-escape-ios
gh run watch --repo nasserbanyyaseen8-debug/shadow-escape-ios
```

When the run finishes, open the run page and download the artifact named `RootedEchoes-iOS-IPA`. It contains a standalone signed `.ipa`.
