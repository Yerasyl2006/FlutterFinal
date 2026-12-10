$ErrorActionPreference = 'Stop'
$issues = @()
Get-ChildItem lib/features -Recurse -Filter *.dart | ForEach-Object {
  $text = Get-Content -LiteralPath $_.FullName -Raw
  if ($text -match 'package:http' -and $_.Name -notmatch '_repository.dart$') { $issues += "HTTP outside data: $($_.FullName)" }
  if ($_.FullName -match '\\presentation\\' -and $text -match 'Http\w+Repository') { $issues += "Concrete HTTP repository in UI: $($_.FullName)" }
  if ($text -match 'catch\s*\([^)]*\)\s*\{\s*\}') { $issues += "Empty catch: $($_.FullName)" }
}
if ($issues.Count -gt 0) { $issues; exit 1 }
