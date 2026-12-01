$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$jsonPath = Join-Path $PSScriptRoot 'personal_calib_audio_texts.json'
$outDir = Join-Path $root 'assets\sounds\personal_calib\zh-CN\v1'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$data = Get-Content -Raw -Encoding UTF8 $jsonPath | ConvertFrom-Json
Add-Type -AssemblyName System.Speech
foreach ($prop in $data.PSObject.Properties) {
  $path = Join-Path $outDir ($prop.Name + '.wav')
  $synth = New-Object System.Speech.Synthesis.SpeechSynthesizer
  $synth.Rate = 0
  $synth.SetOutputToWaveFile($path)
  $synth.Speak($prop.Value)
  $synth.Dispose()
  Write-Host "Wrote $path"
}
