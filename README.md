# Openzer — Legal

Public legal pages for the **Openzer AI** Android app, served with GitHub Pages.

| Page | English | فارسی |
| --- | --- | --- |
| Privacy Policy | [`index.html`](index.html) | [`privacy-fa.html`](privacy-fa.html) |
| Terms of Service | [`terms.html`](terms.html) | [`terms-fa.html`](terms-fa.html) |

## Live URLs

After Pages is enabled on the `main` branch:

- Privacy Policy — `https://<user>.github.io/openzer/`
- Terms of Service — `https://<user>.github.io/openzer/terms.html`

These are the URLs to paste into **Google Play Console → App content → Privacy policy**.

## How the text is kept in sync

The pages are generated from the app's own legal strings:

- `lib/ui/terms/privacy_en.dart`, `lib/ui/terms/privacy_fa.dart`
- `lib/ui/terms/terms_en.dart`, `lib/ui/terms/terms_fa.dart`

To regenerate after a text change, from the app repository root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File site/build.ps1
```

`build.ps1` reads `site/pages.json` for per-page labels and writes the four
HTML files next to it. No external dependency or network access is needed.

The icons and the header logo are generated from the app's own brand asset
`assets/branding/logo.png`, so the site always matches the app icon:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File site/build-assets.ps1
```

## Structure

```
site/
  index.html        Privacy Policy (English)  ← Pages entry point
  terms.html        Terms of Service (English)
  privacy-fa.html   سیاست حریم خصوصی
  terms-fa.html     قوانین و مقررات
  template.html     Shared layout and styles
  pages.json        Per-page metadata
  build.ps1         Generator (source of truth: the Flutter app strings)
  build-assets.ps1  Icon generator (source: assets/branding/logo.png)
  logo.png          App logo, black glyph, for the light theme
  logo-white.png    App logo, white glyph, for the dark theme
  icon-512.png      App icon tile (manifest, og:image)
  icon-192.png      App icon tile (manifest)
  favicon-180.png   Apple touch icon
  favicon-32.png    Browser tab icon
  site.webmanifest  PWA icon and theme metadata
  .nojekyll         Serve files as-is, no Jekyll build
  robots.txt
```

## Publishing

```bash
git init -b main
git add .
git commit -m "Add Openzer privacy policy and terms pages"
git remote add origin https://github.com/<user>/openzer.git
git push -u origin main
```

Then **Settings → Pages → Source: Deploy from a branch → main → / (root) → Save**.
The HTTPS URL is ready in about a minute.

## Contact

fxgxcom@gmail.com · [Telegram](https://t.me/openzer)

© 2026 Openzer AI
