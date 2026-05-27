# Generate paradigm scaffolds (run from project root)
$paradigms = @(
  @{ id = 'gonogo'; title = 'Go/No-Go 快速刹车'; blocks = 1; trials = 80 },
  @{ id = 'flanker'; title = 'Flanker 干扰排除'; blocks = 1; trials = 72 },
  @{ id = 'wcst'; title = 'WCST 规则解码'; blocks = 1; trials = 64 },
  @{ id = 'nback'; title = 'N-back 工作记忆'; blocks = 2; trials = 60 },
  @{ id = 'swm'; title = '空间工作记忆'; blocks = 1; trials = 40 },
  @{ id = 'pal'; title = 'PAL 配对联结学习'; blocks = 1; trials = 40 },
  @{ id = 'dms'; title = '延迟匹配 DMS'; blocks = 1; trials = 48 },
  @{ id = 'dotprobe'; title = '点探测 注意偏向'; blocks = 1; trials = 80 },
  @{ id = 'tmt'; title = 'TMT 连线任务'; blocks = 1; trials = 2 },
  @{ id = 'igt'; title = 'IGT 爱荷华赌博'; blocks = 1; trials = 100 },
  @{ id = 'cgt'; title = 'CGT 剑桥赌博'; blocks = 1; trials = 60 },
  @{ id = 'rt'; title = '反应时间 RT'; blocks = 1; trials = 40 },
  @{ id = 'motor'; title = '运动控制 MOT校准'; blocks = 1; trials = 30 },
  @{ id = 'soc'; title = '剑桥袜袋 SOC'; blocks = 1; trials = 12 },
  @{ id = 'raven'; title = '瑞文矩阵'; blocks = 1; trials = 24 }
)

foreach ($p in $paradigms) {
  Write-Host "=== $($p.id) ==="
  dart run tool/new_paradigm.dart --id $p.id --title $p.title --blocks $p.blocks --trials $p.trials
}
