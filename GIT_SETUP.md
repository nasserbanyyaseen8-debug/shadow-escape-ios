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

No Apple certificate or provisioning profile secrets are needed. The workflow builds an **unsigned IPA**; sign it locally with your own certificate afterward. Only the Unity activation secrets above are required.

## 3. Trigger the build

```powershell
gh workflow run build-ios-ipa.yml --repo nasserbanyyaseen8-debug/shadow-escape-ios
gh run watch --repo nasserbanyyaseen8-debug/shadow-escape-ios
```

When the run finishes, open the run page and download the artifact named `RootedEchoes-unsigned-IPA`. It contains `RootedEchoes-unsigned.ipa`, ready to be signed with your own certificate.
