[CmdletBinding(DefaultParameterSetName='Verify')]
param(
  [Parameter(Mandatory=$true,ParameterSetName='Capture')][switch]$Capture,
  [Parameter(Mandatory=$true)][string]$Manifest,
  [Parameter(ParameterSetName='Verify')][string[]]$AllowPath=@(),
  [string]$Root=(Split-Path -Parent $PSScriptRoot)
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$rootFull=(Get-Item -LiteralPath $Root -Force)
if(-not $rootFull.PSIsContainer -or ($rootFull.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Project root is not an ordinary folder.'}
$rootPath=$rootFull.FullName.TrimEnd([char]92,[char]47)
$prefix=$rootPath+[IO.Path]::DirectorySeparatorChar
$manifestPath=[IO.Path]::GetFullPath($Manifest)
if($manifestPath.StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase)){throw 'Keep scope manifests outside the live project.'}
$ignore=@('.godot','.git','builds','exports','user_data','PlayerData','node_modules','__pycache__')
$suffix=@('.gd','.gdshader','.gdshaderinc','.tscn','.scn','.tres','.res','.godot','.import','.uid','.cs','.glb','.gltf','.json','.cfg','.md','.txt','.tsv','.bin','.png','.jpg','.jpeg','.webp','.svg','.wav','.ogg','.mp3','.ps1','.py')
function Get-Owner([string]$relative){
 switch -Regex ($relative) {
  '^office/(motion|solo_motion_adapter)\.gd$' { return 'shared movement' }
  '^office/(round|internet|wire)\.gd$' { return 'room and network' }
  '^(office/(ui|key_prompt)\.gd|hud\.gd)$' { return 'shared presentation' }
  '^(project\.godot|office\.tscn|office/(game|chapter_picker|chapter_catalog)\.gd)$' { return 'entry and chapter routing' }
  '^(audio|sound)/' { return 'shared audio' }
  '^(docs|tests|tools)/|^AGENTS\.md$' { return 'documentation and tooling' }
  '^[^/]+/' { return ($relative -split '/')[0] }
  default { return 'project root' }
 }
}
function Get-Index {
 $index=[Collections.Generic.Dictionary[string,string]]::new([StringComparer]::OrdinalIgnoreCase)
 $directories=[Collections.Generic.Stack[string]]::new()
 $directories.Push($rootPath)
 while($directories.Count -gt 0){
  foreach($entry in (Get-ChildItem -LiteralPath $directories.Pop() -Force)){
   if($entry.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Unexpected link: $($entry.FullName)"}
   if($entry.PSIsContainer){if($entry.Name -notin $ignore){$directories.Push($entry.FullName)};continue}
   if($entry.Extension -notin $suffix){continue}
   $rel=$entry.FullName.Substring($prefix.Length).Replace([char]92,[char]47)
   $index.Add($rel,(Get-FileHash -LiteralPath $entry.FullName -Algorithm SHA256).Hash)
  }
 }
 return ,$index
}
function Get-StrictRelative([string]$path) {
 $p=$path.Replace([char]92,[char]47)
 if([string]::IsNullOrWhiteSpace($p) -or $p -match '^/|:|[\x00-\x1F\*\?\[\]]|(^|/)\.{1,2}(/|$)|//$|/$'){
  throw "Use an exact project-relative file path: $path"
 }
 if([IO.Path]::GetExtension($p) -notin $suffix){throw "Unsupported scope path (extensions are checked explicitly): $path"}
 return $p
}
$now=Get-Index
if($Capture){
 $files=[ordered]@{}
 foreach($key in ($now.Keys|Sort-Object)){$files[$key]=$now[$key]}
 $data=[ordered]@{version=1;root=$rootPath;files=$files}
 $buffer=[Text.UTF8Encoding]::new($false).GetBytes(($data|ConvertTo-Json -Depth 4))
 $parent=(Get-Item -LiteralPath (Split-Path -Parent $manifestPath) -Force)
 if(-not $parent.PSIsContainer -or ($parent.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Manifest parent is not an ordinary folder.'}
 $stream=[IO.File]::Open($manifestPath,[IO.FileMode]::CreateNew)
 try{$stream.Write($buffer,0,$buffer.Length)}finally{$stream.Dispose()}
 Write-Output "Captured $($now.Count) authored paths."
 return
}
$baseline=Get-Content -LiteralPath $manifestPath -Encoding UTF8 -Raw|ConvertFrom-Json
if($baseline.version -ne 1 -or -not [string]::Equals([string]$baseline.root,$rootPath,[StringComparison]::OrdinalIgnoreCase)){throw 'Manifest belongs to a different project or format.'}
$was=[Collections.Generic.Dictionary[string,string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach($entry in $baseline.files.PSObject.Properties){$was.Add((Get-StrictRelative $entry.Name),[string]$entry.Value)}
$allowed=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach($p in $AllowPath){[void]$allowed.Add((Get-StrictRelative $p))}
$changes=0;$blocked=0
foreach($key in ((@($now.Keys)+@($was.Keys))|Sort-Object -Unique)){
 $oldExists=$was.ContainsKey($key);$newExists=$now.ContainsKey($key)
 if($oldExists -and $newExists -and $now[$key] -eq $was[$key]){continue}
 $changes++
 $type=if(-not $oldExists){'Added'}elseif(-not $newExists){'Removed'}else{'Changed'}
 $label=if($allowed.Contains($key)){'in scope'}else{$blocked++;'OUT OF SCOPE'}
 Write-Output "$label | $type | $(Get-Owner $key) | $key"
}
if($blocked -gt 0){throw "$blocked of $changes change(s) not declared. Review them; do not automatically overwrite or revert."}
Write-Output "Scope check passed: $changes declared change(s); no files altered by this check."
