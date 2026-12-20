Add-Type -AssemblyName System.Drawing
$im=[Drawing.Bitmap]::new(60,26)
$i=0
foreach($part in ((Get-Content -Raw "$PSScriptRoot/parts.txt") -split "\r?\n\r?\n")){
    $palette=if($i -eq 0){'181d30 26324b 495775 ab947a fbb954 c7dcd0'}else{'181d30 343c51 50596d 758297 9babb2 c7dcd0 cd683d fbb954'}
    $colors=$palette.Split(' ')
    $y=0
    foreach($line in ($part -split "\r?\n")){
        for($x=0;$x -lt $line.Length;$x++){
            $k='#abcdefg'.IndexOf($line[$x])
            if($k -ge 0){$im.SetPixel(20*$i+$x,$y,[Drawing.ColorTranslator]::FromHtml('#'+$colors[$k]))}
        }
        $y++
    }
    $i++
}
$im.Save("$PSScriptRoot/../game/assets/parts.png",[Drawing.Imaging.ImageFormat]::Png)
$im.Dispose()