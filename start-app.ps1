$ErrorActionPreference = "Stop"
$root = [System.IO.Path]::GetFullPath($PSScriptRoot)
$listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 8766)
$types = @{
  ".html" = "text/html; charset=utf-8"
  ".css" = "text/css; charset=utf-8"
  ".js" = "text/javascript; charset=utf-8"
  ".json" = "application/json; charset=utf-8"
  ".webmanifest" = "application/manifest+json; charset=utf-8"
  ".svg" = "image/svg+xml"
  ".png" = "image/png"
  ".jpg" = "image/jpeg"
  ".jpeg" = "image/jpeg"
}
$listener.Start()
Write-Host "Souq Alkhair is running at http://127.0.0.1:8766"
Write-Host "Keep this window open while using the app. Press Ctrl+C to stop."
Start-Process "http://127.0.0.1:8766"
try {
  while ($true) {
    $client = $listener.AcceptTcpClient()
    try {
      $stream = $client.GetStream()
      $reader = [System.IO.StreamReader]::new($stream, [System.Text.Encoding]::ASCII, $false, 1024, $true)
      $request = $reader.ReadLine()
      while ($true) {
        $headerLine = $reader.ReadLine()
        if ([System.String]::IsNullOrEmpty($headerLine)) { break }
      }
      if ($request -and $request.StartsWith("GET ")) {
        $urlPath = $request.Split(" ")[1].Split("?")[0]
        if ($urlPath -eq "/") { $urlPath = "/index.html" }
        $relative = [System.Uri]::UnescapeDataString($urlPath.TrimStart("/").Replace("/", [System.IO.Path]::DirectorySeparatorChar))
        $file = [System.IO.Path]::GetFullPath([System.IO.Path]::Combine($root, $relative))
        if (-not $file.StartsWith($root + [System.IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase)) {
          $status = "403 Forbidden"; $body = [System.Text.Encoding]::UTF8.GetBytes("Forbidden"); $type = "text/plain; charset=utf-8"
        } elseif (-not [System.IO.File]::Exists($file)) {
          $status = "404 Not Found"; $body = [System.Text.Encoding]::UTF8.GetBytes("Not found"); $type = "text/plain; charset=utf-8"
        } else {
          $status = "200 OK"; $body = [System.IO.File]::ReadAllBytes($file)
          $extension = [System.IO.Path]::GetExtension($file).ToLowerInvariant()
          if ($types.ContainsKey($extension)) { $type = $types[$extension] } else { $type = "application/octet-stream" }
        }
      } else {
        $status = "400 Bad Request"; $body = [System.Text.Encoding]::UTF8.GetBytes("Bad request"); $type = "text/plain; charset=utf-8"
      }
      $response = "HTTP/1.1 {0}`r`nContent-Type: {1}`r`nContent-Length: {2}`r`nCache-Control: no-cache`r`nConnection: close`r`n`r`n" -f $status, $type, $body.Length
      $head = [System.Text.Encoding]::ASCII.GetBytes($response)
      $stream.Write($head, 0, $head.Length)
      $stream.Write($body, 0, $body.Length)
      $stream.Flush()
    } catch {
      Write-Host $_.Exception.Message
    } finally {
      $client.Close()
    }
  }
} finally {
  $listener.Stop()
}
