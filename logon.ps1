# 分析最近一次启动后，前 2 分钟内的服务启动事件
$bootTime = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime
$endTime = $bootTime.AddMinutes(2)

# 获取系统日志中服务状态变化事件 (ID 7036)
$events = Get-WinEvent -LogName System | 
    Where-Object {($_.Id -eq 7036) -and ($_.TimeCreated -ge $bootTime) -and ($_.TimeCreated -le $endTime)}

# 解析事件，提取服务名和状态
$serviceEvents = $events | ForEach-Object {
    if ($_.Message -match "服务.*?(?<name>.+?) 服务已进入 (?<state>正在运行|已停止) 状态") {
        [PSCustomObject]@{
            Time      = $_.TimeCreated
            Service   = $matches['name']
            State     = $matches['state']
        }
    }
}

# 计算每个服务从启动到运行的时间
$serviceStartTimes = @{}
$serviceEvents | ForEach-Object {
    if ($_.State -eq '正在运行') {
        # 找到对应的启动记录（已停止 -> 正在运行）
        $startTime = ($serviceEvents | Where-Object { $_.Service -eq $_.Service -and $_.State -eq '已停止' } | Sort-Object Time -Descending | Select-Object -First 1).Time
        if ($startTime) {
            $duration = ($_.Time - $startTime).TotalSeconds
            $serviceStartTimes[$_.Service] = $duration
        }
    }
}

# 输出按耗时排序的前 15 项
$serviceStartTimes.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 15 |
Format-Table Name, Value -AutoSize

