Add-Type -AssemblyName System.Drawing
$im=[Drawing.Bitmap]::new(48,24)
$i=0
foreach($part in ((Get-Content -Raw "$PSScriptRoot/parts.txt") -split "\r?\n\r?\n")){
    $palette=if($i -eq 0){'2e222f 26324b 495775 ab947a fbb954'}else{'2e222f 3e3546 694f62 9e4539 cd683d e6904e fbb954'}
    $colors=$palette.Split(' ')
    $y=0
    foreach($line in ($part -split "\r?\n")){
        for($x=0;$x -lt $line.Length;$x++){
            $k='#abcdef'.IndexOf($line[$x])
            if($k -ge 0){$im.SetPixel(16*$i+$x,$y,[Drawing.ColorTranslator]::FromHtml('#'+$colors[$k]))}
        }
        $y++
    }
    $i++
}
$im.Save("$PSScriptRoot/../game/assets/parts.png",[Drawing.Imaging.ImageFormat]::Png)
$im.Dispose()