# Windows ile gelen C# derleyicisiyle VanaTL.exe üretir.
Set-Location $PSScriptRoot
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /target:winexe /out:VanaTL.exe /win32icon:src\vana.ico /r:System.Windows.Forms.dll /resource:src\UsdTl.ps1,UsdTl.ps1 /resource:src\etiket.js,etiket.js /resource:src\vana.ico,vana.ico src\Launcher.cs
