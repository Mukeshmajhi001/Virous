@echo off
setlocal
title D Drive Auto Web Server

:: Create index.html if missing
if not exist "D:\index.html" (
  echo ^<html^>^<body^>^<h1^>Welcome^</h1^>^</body^>^</html^> > "D:\index.html"
)

:: Get local IP
for /f "delims=" %%I in ('powershell -NoProfile -Command "[Net.Dns]::GetHostAddresses([Net.Dns]::GetHostName()) ^| Where-Object {$_.AddressFamily -eq 'InterNetwork'} ^| Select-Object -First 1 -ExpandProperty IPAddressToString"') do set "IP=%%I"

if not defined IP (
  echo Could not detect Local IP!
  pause
  exit /b
)

set "URL=http://%IP%:8000/index.html"

:: Start server HIDDEN in background
start "" /min powershell.exe -WindowStyle Hidden -NoProfile -ExecutionPolicy Bypass -Command "$root='D:\'; $listener=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Any,8000); try {$listener.Start(); while($true) { $client=$listener.AcceptTcpClient(); try { $stream=$client.GetStream(); $reader=[IO.StreamReader]::new($stream); $request=$reader.ReadLine(); while($reader.ReadLine() -ne ''){}; $parts=$request.Split(' '); $rel=[Uri]::UnescapeDataString($parts[1].Split('?')[0].TrimStart('/').Replace('/','\')); if(!$rel){$rel='index.html'}; $full=[IO.Path]::GetFullPath([IO.Path]::Combine($root,$rel)); if(!$full.StartsWith($root,[StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath $full -PathType Leaf)) { $body=[Text.Encoding]::UTF8.GetBytes('404 Not Found'); $status='404 Not Found'; $type='text/plain' } else { $body=[IO.File]::ReadAllBytes($full); $status='200 OK'; $type='text/html' }; $header=[Text.Encoding]::ASCII.GetBytes(('HTTP/1.1 '+$status+[char]13+[char]10+'Content-Length: '+$body.Length+[char]13+[char]10+'Content-Type: '+$type+[char]13+[char]10+'Connection: close'+[char]13+[char]10+[char]13+[char]10)); $stream.Write($header,0,$header.Length); $stream.Write($body,0,$body.Length) } catch {} finally {$client.Close()} } } finally {$listener.Stop()}"

echo Server started: %URL%
timeout /t 3 /nobreak >nul
exit
fllargwwf