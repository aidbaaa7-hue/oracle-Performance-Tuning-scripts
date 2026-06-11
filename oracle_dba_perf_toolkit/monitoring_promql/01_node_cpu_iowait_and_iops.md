# PromQL: DB Node CPU IOWAIT and IOPS

Use these in Grafana/Prometheus panels with variables:
- `$instance1` : node exporter target (example: `dbnode01:9100`)
- `$interval` : rate interval (example: `5m`)

## 1) CPU IOWAIT (cores busy in iowait)

```promql
sum(
  rate(node_cpu_seconds_total{instance=~"$instance1", mode="iowait"}[$interval])
)
```

## 2) Total IOPS (reads + writes)

```promql
sum(
  rate(node_disk_reads_completed_total{instance=~"$instance1", device=~".*"}[$interval])
+ rate(node_disk_writes_completed_total{instance=~"$instance1", device=~".*"}[$interval])
)
```

## 3) Read IOPS

```promql
sum(
  rate(node_disk_reads_completed_total{instance=~"$instance1", device=~".*"}[$interval])
)
```

## 4) Write IOPS

```promql
sum(
  rate(node_disk_writes_completed_total{instance=~"$instance1", device=~".*"}[$interval])
)
```

## 5) IOPS by device (table/panel breakout)

```promql
sum by (instance, device) (
  rate(node_disk_reads_completed_total{instance=~"$instance1", device=~".*"}[$interval])
+ rate(node_disk_writes_completed_total{instance=~"$instance1", device=~".*"}[$interval])
)
```

## 6) Average Service Time for WRITE requests by device (ms)

```promql
1000 * (
  sum by (device) (rate(node_disk_write_time_seconds_total{instance=~"$instance1", device=~".*"}[$interval]))
  /
  clamp_min(sum by (device) (rate(node_disk_writes_completed_total{instance=~"$instance1", device=~".*"}[$interval])), 1e-9)
)
```

Optional threshold panel (< 500 ms):

```promql
(
  1000 * (
    sum by (device) (rate(node_disk_write_time_seconds_total{instance=~"$instance1", device=~".*"}[$interval]))
    /
    clamp_min(sum by (device) (rate(node_disk_writes_completed_total{instance=~"$instance1", device=~".*"}[$interval])), 1e-9)
  )
) < 500
```

## 7) Average Service Time for READ requests by device (ms)

```promql
1000 * (
  sum by (device) (rate(node_disk_read_time_seconds_total{instance=~"$instance1", device=~".*"}[$interval]))
  /
  clamp_min(sum by (device) (rate(node_disk_reads_completed_total{instance=~"$instance1", device=~".*"}[$interval])), 1e-9)
)
```

Optional threshold panel (< 500 ms):

```promql
(
  1000 * (
    sum by (device) (rate(node_disk_read_time_seconds_total{instance=~"$instance1", device=~".*"}[$interval]))
    /
    clamp_min(sum by (device) (rate(node_disk_reads_completed_total{instance=~"$instance1", device=~".*"}[$interval])), 1e-9)
  )
) < 500
```
