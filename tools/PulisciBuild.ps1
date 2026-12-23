# Rimuove soltanto la cartella temporanea appena creata da una compilazione.
param([Parameter(Mandatory)][string]$Lavoro)
$dir=Get-Item -LiteralPath $Lavoro -Force -ErrorAction Stop
$base=(Get-Item -LiteralPath "$PSScriptRoot/.." -Force).FullName
$ammesse=@((Join-Path $base 'android/out'),(Join-Path $base 'tv/out'))
if (!$dir.PSIsContainer -or $dir.Name -notmatch '^[a-f0-9]{32}$' -or
    $dir.Parent.FullName -notin $ammesse -or $dir.LinkType -or $dir.Parent.LinkTarget -or
    $dir.Parent.Parent.LinkTarget -or (Get-ChildItem -LiteralPath $dir.FullName -Recurse -Force -Attributes ReparsePoint)) {
    throw 'Cartella di compilazione non confermata.'
}
Remove-Item -LiteralPath $dir.FullName -Recurse -Force -ErrorAction Stop
