# PromQL: Disk Bottleneck Narrow-Down (DB Node)

Use these Grafana variables:
- `$instance1` : node exporter target (example: `dbnode01:9100`)
- `$interval` : range rate interval (example: `5m`)

Recommended device filter to remove pseudo devices:
- `device!~"^(loop|ram|fd|sr|md|dm-.*)$"`

## 1) CPU IOWAIT %

```promql
100 *
sum(rate(node_cpu_seconds_total{instance=~"$instance1", mode="iowait"}[$interval]))
/
clamp_min(sum(rate(node_cpu_seconds_total{instance=~"$instance1"}[$interval])), 1e-9)
```

## 2) Total IOPS (node)

```promql
sum(
  rate(node_disk_reads_completed_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
+ rate(node_disk_writes_completed_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
)
```

## 3) IOPS by Device (top offenders)

```promql
topk(
  10,
  sum by (device) (
    rate(node_disk_reads_completed_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
  + rate(node_disk_writes_completed_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
  )
)
```

## 4) Throughput MB/s by Device (read + write)

```promql
topk(
  10,
  sum by (device) (
    rate(node_disk_read_bytes_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
  + rate(node_disk_written_bytes_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
  ) / 1024 / 1024
)
```

## 5) Read Service Time by Device (ms)

```promql
1000 *
(
  sum by (device) (
    rate(node_disk_read_time_seconds_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
  )
  /
  clamp_min(
    sum by (device) (
      rate(node_disk_reads_completed_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
    ),
    1e-9
  )
)
```

## 6) Write Service Time by Device (ms)

```promql
1000 *
(
  sum by (device) (
    rate(node_disk_write_time_seconds_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
  )
  /
  clamp_min(
    sum by (device) (
      rate(node_disk_writes_completed_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
    ),
    1e-9
  )
)
```

## 7) Disk Utilization % by Device (busy time)

```promql
100 *
sum by (device) (
  rate(node_disk_io_time_seconds_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
)
```

## 8) Queue Pressure by Device (weighted queue time / sec)

```promql
sum by (device) (
  rate(node_disk_io_time_weighted_seconds_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
)
```

## 9) Avg Request Size (KB/op) by Device

```promql
(
  sum by (device) (
    rate(node_disk_read_bytes_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
  + rate(node_disk_written_bytes_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
  )
  /
  clamp_min(
    sum by (device) (
      rate(node_disk_reads_completed_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
    + rate(node_disk_writes_completed_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
    ),
    1e-9
  )
) / 1024
```

## 10) Read/Write Mix %

Read %:

```promql
100 *
sum(rate(node_disk_reads_completed_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval]))
/
clamp_min(
  sum(
    rate(node_disk_reads_completed_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
  + rate(node_disk_writes_completed_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
  ),
  1e-9
)
```

Write %:

```promql
100 *
sum(rate(node_disk_writes_completed_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval]))
/
clamp_min(
  sum(
    rate(node_disk_reads_completed_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
  + rate(node_disk_writes_completed_total{instance=~"$instance1", device!~"^(loop|ram|fd|sr|md|dm-.*)$"}[$interval])
  ),
  1e-9
)
```

## Fast triage rule-of-thumb
- High `IOWAIT%` + high disk `util%` + rising read/write service time => storage bottleneck likely.
- High `IOWAIT%` but low disk util => often upstream lock/contention/CPU scheduling, not raw disk.
