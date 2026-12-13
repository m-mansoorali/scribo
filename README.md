# Gemini Writing Assistant for macOS

A lightweight, keyboard-driven grammar correction, polishing, and translation tool built with [Hammerspoon](https://www.hammerspoon.org/) and the Gemini API. Select text in a macOS application, press **Ctrl+Shift+G**, choose an action, review the AI output, and confirm replacement.

## Features

- **Grammar:** Correct spelling, grammar, and punctuation.
- **Polish:** Rewrite text clearly and professionally.
- **Translate:** Enter a target language (French is the default).
- **Keyboard menu:** Arrow keys and Enter via Hammerspoon chooser.
- **Preview:** Review or edit before replacing.
- **Async requests:** Hammerspoon stays responsive while Gemini processes.
- **Retry handling:** Up to three attempts on HTTP 429, 408, 5xx, and connection failures; bounded backoff.
- **No local model required.**

## Requirements

- macOS and [Hammerspoon](https://www.hammerspoon.org/), with Accessibility permissions.
- `bash`, `curl`, and `jq` (`brew install jq`).
- Gemini API key from [Google AI Studio](https://aistudio.google.com/).
- An eligible free-tier Gemini API project. **Free-tier limits and model eligibility can change.**

## Installation

```bash
# After cloning this repository:
cd grammar-gemini
bash install.sh
```

The installer **backs up existing** `~/.hammerspoon/init.lua` and `~/scripts/fix-grammar.sh` before installing. If you have other Hammerspoon customizations, **merge** `hammerspoon/init.lua` instead of replacing your config.

Set your API key locally (never commit it):

```bash
mkdir -p ~/.config/fix-grammar
chmod 700 ~/.config/fix-grammar
nano ~/.config/fix-grammar/gemini.env
```

File contents:

```bash
GEMINI_API_KEY="your_api_key_here"
```

Then:

```bash
chmod 600 ~/.config/fix-grammar/gemini.env
```

Reload Hammerspoon from its menu, or run `hs -c 'hs.reload()'` if the Hammerspoon CLI is installed.

## Usage

1. Select text in TextEdit or another app that supports standard copy/paste.
2. Press **Ctrl+Shift+G**.
3. Choose **Fix grammar**, **Polish**, or **Translate**.
4. For Translate, enter a language such as Spanish.
5. Review the result and click **Replace** or **Cancel**.

Test the backend independently:

```bash
~/scripts/fix-grammar.sh grammar "He dont knows Kubernetes"
~/scripts/fix-grammar.sh polish "i need discuss the deployment"
TARGET_LANGUAGE=Spanish ~/scripts/fix-grammar.sh translate "Hello world"
```

## Configuration

- `GEMINI_MODEL` defaults to `gemini-3.5-flash-lite`.
- `GEMINI_MAX_ATTEMPTS` defaults to 3 (maximum 5).
- `TARGET_LANGUAGE` defaults to English when calling the script directly.

## How it works

Selected text -> Hammerspoon chooser -> Bash script -> Gemini API -> editable preview -> optional paste.

The Bash script sends text as JSON with `jq`, and prints only model output to stdout. Errors and retry messages go to stderr. API calls use `curl` with connection and overall timeouts. The Lua integration uses `hs.task` so rate-limit delays do not block the Hammerspoon UI.

## Privacy and limitations

- Selected text is sent to Google's Gemini API. Avoid confidential, sensitive, or organizational text unless your data-handling policies allow it.
- Free-tier data handling and quotas are governed by Google's current terms.
- A 429 may mean a daily quota is exhausted; retries cannot bypass a hard quota.
- Text replacement depends on the target app retaining its selection while the preview is open. Test in TextEdit first.
- Clipboard restoration is best-effort and may not preserve rich clipboard formats or changes made by other apps during processing.
- The preview uses a standard macOS dialog; multiline editing behavior may vary.
- The installer replaces the Hammerspoon init file after making a backup. Merge manually if you already use other hotkeys.

## Troubleshooting

- **No text selected:** Confirm text is selected and the app supports Cmd+C.
- **API key missing:** Check `~/.config/fix-grammar/gemini.env` and permissions.
- **404 model unavailable:** Run `GET https://generativelanguage.googleapis.com/v1beta/models` with your key to list supported models, then set `GEMINI_MODEL` accordingly.
- **429:** Wait for quota reset or review rate limits in Google AI Studio.
- **Hammerspoon error:** Open Hammerspoon Console and check the printed stderr.
- **Nothing pasted:** Check macOS Accessibility permission for Hammerspoon and ensure the original selection still exists.

## Publish to GitHub

```bash
git init
git add .
git commit -m "Initial release: Gemini writing assistant"
git branch -M main
# Create an empty repository on GitHub named grammar-gemini, then:
git remote add origin https://github.com/YOUR_USERNAME/grammar-gemini.git
git push -u origin main
```

Or with GitHub CLI: `gh repo create grammar-gemini --public --source=. --remote=origin --push` after committing.

**Security check before publishing:** `git diff --cached` and `git status` to verify that no API keys, personal files, or logs are included.

## License

Apache. See [LICENSE](LICENSE).
