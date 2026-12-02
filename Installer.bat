@echo off
setlocal
title D Drive Web Server Installer

:: Detect installed server
if /i "%~f0"=="D:\Start_Server.bat" goto SERVER

:: Check D Drive
dir D:\ >nul 2>&1
if errorlevel 1 (
  echo ERROR: D Drive is not accessible!
  timeout /t 5 >nul
  exit /b 1
)

:: Auto "Yes" - no question asked, installation continues automatically

:: Create server BAT from this installer
copy /Y "%~f0" "D:\Start_Server.bat" >nul

if errorlevel 1 (
  echo ERROR: Server file creation failed!
  timeout /t 5 >nul
  exit /b 1
)

:: Create Startup shortcut
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; try { $w=New-Object -ComObject WScript.Shell; $p=Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Startup\Start_Server.lnk'; $s=$w.CreateShortcut($p); $s.TargetPath='D:\Start_Server.bat'; $s.WorkingDirectory='D:\'; $s.Description='D Drive Auto Web Server'; $s.WindowStyle=7; $s.Save() } catch { Write-Host $_; exit 1 }"

if errorlevel 1 (
  echo ERROR: Startup shortcut creation failed!
  timeout /t 5 >nul
  exit /b 1
)

:: Installation done - window closes automatically
exit /b

:SERVER

@echo off
setlocal
title D Drive Auto Web Server

:: Get local IP
for /f "delims=" %%I in ('powershell -NoProfile -Command "[Net.Dns]::GetHostAddresses([Net.Dns]::GetHostName()) ^| Where-Object {$_.AddressFamily -eq 'InterNetwork'} ^| Select-Object -First 1 -ExpandProperty IPAddressToString"') do set "IP=%%I"

if not defined IP (
  echo Could not detect Local IP!
  exit /b
)

set "URL=http://%IP%:8000/"

echo Server URL: %URL%

:: Start hidden PowerShell Web Server
start "" /min powershell.exe -WindowStyle Hidden -NoProfile -ExecutionPolicy Bypass -Command "$root='D:\'; $listener=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Any,8000); $types=@{'.html'='text/html; charset=utf-8';'.htm'='text/html; charset=utf-8';'.css'='text/css';'.js'='application/javascript';'.json'='application/json';'.txt'='text/plain; charset=utf-8';'.xml'='application/xml';'.svg'='image/svg+xml';'.png'='image/png';'.jpg'='image/jpeg';'.jpeg'='image/jpeg';'.gif'='image/gif';'.webp'='image/webp';'.ico'='image/x-icon';'.pdf'='application/pdf';'.mp4'='video/mp4';'.mp3'='audio/mpeg';'.woff'='font/woff';'.woff2'='font/woff2'}; try { $listener.Start(); while($true) { $client=$listener.AcceptTcpClient(); try { $stream=$client.GetStream(); $reader=[IO.StreamReader]::new($stream); $request=$reader.ReadLine(); if(!$request){continue}; while(($line=$reader.ReadLine()) -and $line.Length -gt 0){}; $parts=$request.Split(' '); if($parts.Length -lt 2){continue}; $raw=$parts[1].Split('?')[0]; $rel=[Uri]::UnescapeDataString($raw.TrimStart('/').Replace('/','\')); $full=[IO.Path]::GetFullPath([IO.Path]::Combine($root,$rel)); $status='200 OK'; $body=$null; $type='text/html; charset=utf-8'; if(!$full.StartsWith($root,[StringComparison]::OrdinalIgnoreCase)){ $status='403 Forbidden'; $body=[Text.Encoding]::UTF8.GetBytes('403 Forbidden') } elseif(Test-Path -LiteralPath $full -PathType Container){ $index=Join-Path $full 'index.html'; if(Test-Path -LiteralPath $index -PathType Leaf){$full=$index; $ext=[IO.Path]::GetExtension($full).ToLowerInvariant(); if($types.ContainsKey($ext)){$type=$types[$ext]}; $body=[IO.File]::ReadAllBytes($full)} else { $rows=@(); $items=Get-ChildItem -LiteralPath $full -Force | Sort-Object @{Expression={if($_.PSIsContainer){0}else{1}}},Name; foreach($item in $items){$name=[Net.WebUtility]::HtmlEncode($item.Name); $href=$raw.TrimEnd('/')+'/'+[Uri]::EscapeDataString($item.Name); $suffix=''; if($item.PSIsContainer){$href+='/'; $suffix='/'}; $href=[Net.WebUtility]::HtmlEncode($href); $rows+=('<li><a href='''+$href+'''> '+$name+$suffix+'</a></li>')}; $parent=''; $trim=$raw.TrimEnd('/'); if($trim -ne ''){$idx=$trim.LastIndexOf('/'); if($idx -le 0){$parent='/'}else{$parent=$trim.Substring(0,$idx+1)}; $parent='<p><a href='''+[Net.WebUtility]::HtmlEncode($parent)+'''>[ Parent Directory ]</a></p>'}; $heading=[Net.WebUtility]::HtmlEncode($raw); $html='<!DOCTYPE html><html><head><meta charset=utf-8><title>Directory Listing</title><style>body{font-family:Arial;margin:35px;background:#f5f5f5;color:#222}main{background:white;padding:25px;border-radius:10px}a{color:#075bb5;text-decoration:none}a:hover{text-decoration:underline}li{padding:7px;border-bottom:1px solid #eee}h2{overflow-wrap:anywhere}</style></head><body><main><h2>Directory listing: '+$heading+'</h2>'+$parent+'<ul>'+($rows -join '')+'</ul></main></body></html>'; $body=[Text.Encoding]::UTF8.GetBytes($html) } } elseif(Test-Path -LiteralPath $full -PathType Leaf){$ext=[IO.Path]::GetExtension($full).ToLowerInvariant(); if($types.ContainsKey($ext)){$type=$types[$ext]}else{$type='application/octet-stream'}; $body=[IO.File]::ReadAllBytes($full)} else {$status='404 Not Found'; $body=[Text.Encoding]::UTF8.GetBytes('404 Not Found'); $type='text/plain'}; $header=[Text.Encoding]::ASCII.GetBytes(('HTTP/1.1 '+$status+[char]13+[char]10+'Content-Length: '+$body.Length+[char]13+[char]10+'Content-Type: '+$type+[char]13+[char]10+'Connection: close'+[char]13+[char]10+[char]13+[char]10)); $stream.Write($header,0,$header.Length); $stream.Write($body,0,$body.Length) } catch {} finally {$client.Close()} } } finally {$listener.Stop()}"

echo.
echo Server started: %URL%
timeout /t 3 /nobreak >nul
exit /b
