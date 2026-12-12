# Builds the static legal pages published at https://<user>.github.io/openzer/
# Source of truth for the legal text stays in lib/ui/terms/*.dart, so the site
# and the in-app pages can never drift apart.
$ErrorActionPreference = 'Stop'

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Split-Path -Parent $here
$utf8 = New-Object System.Text.UTF8Encoding($false)

$template = [IO.File]::ReadAllText((Join-Path $here 'template.html'), [Text.Encoding]::UTF8)
$config = [IO.File]::ReadAllText((Join-Path $here 'pages.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json

function HtmlEscape([string]$text) {
  return $text.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;')
}

# Inline markdown links, bare URLs and e-mail addresses.
function Inline([string]$text) {
  $escaped = HtmlEscape $text
  $escaped = [regex]::Replace($escaped, '\[([^\]]+)\]\(([^)]+)\)', {
    param($m)
    '<a href="' + $m.Groups[2].Value + '" target="_blank" rel="noopener noreferrer">' + $m.Groups[1].Value + '</a>'
  })
  $escaped = [regex]::Replace($escaped, '(?<!["=>])(https?://[^\s<]+)', {
    param($m)
    '<a href="' + $m.Groups[1].Value + '" target="_blank" rel="noopener noreferrer">' + $m.Groups[1].Value + '</a>'
  })
  $escaped = [regex]::Replace($escaped, '(?<!["=>])([A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,})', {
    param($m)
    '<a href="mailto:' + $m.Groups[1].Value + '">' + $m.Groups[1].Value + '</a>'
  })
  return $escaped
}

$headingPattern = '^([0-9\u06F0-\u06F9]+)\.\s+(.+)$'
$dash = [string][char]0x2013

foreach ($page in $config.pages) {
  $sourcePath = Join-Path $root $page.source
  if (-not (Test-Path $sourcePath)) { throw "Missing source: $sourcePath" }

  $dart = [IO.File]::ReadAllText($sourcePath, [Text.Encoding]::UTF8)
  $match = [regex]::Match($dart, "'''([\s\S]*?)'''")
  if (-not $match.Success) { throw "No string literal in $sourcePath" }

  $lines = $match.Groups[1].Value.Trim() -split "`r?`n"
  $title = $lines[0].Trim()
  if ($title.Contains($dash)) { $title = $title.Split($dash)[-1].Trim() }

  $body = New-Object System.Text.StringBuilder
  $date = ''
  $inList = $false
  $section = 0

  for ($i = 0; $i -lt $lines.Count; $i++) {
    $line = $lines[$i].Trim()
    if ($line -eq '') { continue }

    if ($i -le 3 -and $date -eq '' -and $line -match '^[^:]{3,60}:') {
      $dateSep = ' ' + [string][char]0x00B7 + ' '
      $date = $line.Replace(': ', $dateSep)
      continue
    }
    if ($i -eq 0) { continue }

    if ($line -match $headingPattern) {
      if ($inList) { [void]$body.AppendLine('    </ul>'); $inList = $false }
      $section++
      $label = Inline $line
      [void]$body.AppendLine('    <h2 id="s' + $section + '">' + $label + '</h2>')
      continue
    }

    if ($line.StartsWith([string][char]0x2022)) {
      if (-not $inList) { [void]$body.AppendLine('    <ul>'); $inList = $true }
      $item = $line.Substring(1).Trim()
      [void]$body.AppendLine('      <li>' + (Inline $item) + '</li>')
      continue
    }

    if ($inList) { [void]$body.AppendLine('    </ul>'); $inList = $false }
    [void]$body.AppendLine('    <p>' + (Inline $line) + '</p>')
  }
  if ($inList) { [void]$body.AppendLine('    </ul>') }

  $html = $template
  $values = [ordered]@{
    'LANG'            = $page.lang
    'DIR'             = $page.dir
    'TITLE'           = (HtmlEscape $title)
    'DESCRIPTION'     = $page.description
    'DATE'            = (HtmlEscape $date)
    'KICKER'          = $page.kicker
    'CONTENT'         = $body.ToString().TrimEnd()
    'NOTE_TITLE'      = $page.noteTitle
    'NOTE_BODY'       = $page.noteBody
    'OTHER_HREF'      = $page.otherHref
    'OTHER_LABEL'     = $page.otherLabel
    'LANG_HREF'       = $page.langHref
    'LANG_LABEL'      = $page.langLabel
    'LANG_OTHER'      = $page.langOther
    'HOME_HREF'       = $page.homeHref
    'PRIVACY_HREF'    = $page.privacyHref
    'PRIVACY_LABEL'   = $page.privacyLabel
    'PRIVACY_CURRENT' = $page.privacyCurrent
    'TERMS_HREF'      = $page.termsHref
    'TERMS_LABEL'     = $page.termsLabel
    'TERMS_CURRENT'   = $page.termsCurrent
  }
  foreach ($key in $values.Keys) {
    $html = $html.Replace('{{' + $key + '}}', [string]$values[$key])
  }
  if ($html -match '\{\{[A-Z_]+\}\}') { throw "Unreplaced token in $($page.out)" }

  $outPath = Join-Path $here $page.out
  [IO.File]::WriteAllText($outPath, $html, $utf8)
  Write-Output ("wrote {0} ({1} bytes)" -f $page.out, (Get-Item $outPath).Length)
}
