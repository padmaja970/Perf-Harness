<#
.SYNOPSIS
  Benchmark any Ollama model's token generation speed.
.DESCRIPTION
  Sends a fixed prompt, captures eval_count / eval_duration from the
  Ollama API, and prints tokens/sec.  Run before & after tuning to see
  the difference.
.EXAMPLE
  .\bench.ps1 qwen27b-fast
  .\bench.ps1 smtek/Qwen3.8-27B:Q3_K_M
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$Model,

    [int]$NumPredict = 100,

    [string]$Prompt = "Write a Python function that returns the factorial of n. Keep it short."
)

$ErrorActionPreference = "Stop"

$body = @{
    model  = $Model
    prompt = $Prompt
    stream = $false
    options = @{ num_predict = $NumPredict }
} | ConvertTo-Json -Depth 3

Write-Host "Benchmarking: $Model" -ForegroundColor Cyan
Write-Host "Prompt:       $Prompt" -ForegroundColor DarkGray
Write-Host "num_predict:  $NumPredict`n" -ForegroundColor DarkGray

$sw = [System.Diagnostics.Stopwatch]::StartNew()
$resp = Invoke-RestMethod -Uri "http://localhost:11434/api/generate" `
                          -Method Post -Body $body -ContentType "application/json"
$sw.Stop()

$evalSec    = $resp.eval_duration / 1e9
$promptSec  = $resp.prompt_eval_duration / 1e9
$tps        = [math]::Round($resp.eval_count / $evalSec, 2)
$promptTps  = [math]::Round($resp.prompt_eval_count / $promptSec, 2)

Write-Host "=== RESULTS ==="                          -ForegroundColor Green
Write-Host ("Model:             {0}" -f $Model)
Write-Host ("Tokens generated:   {0}" -f $resp.eval_count)
Write-Host ("Gen time:          {0:F2} s" -f $evalSec)
Write-Host ("Gen speed:         {0:F2} tok/s" -f $tps)
Write-Host ("Prompt tokens:      {0}" -f $resp.prompt_eval_count)
Write-Host ("Prompt eval time:   {0:F2} s ({1:F2} tok/s)" -f $promptSec, $promptTps)
Write-Host ("Wall-clock total:   {0:F2} s" -f $sw.Elapsed.TotalSeconds)
Write-Host ""
Write-Host "Check VRAM with:  ollama ps"               -ForegroundColor DarkYellow
Write-Host "                 nvidia-smi"               -ForegroundColor DarkYellow
