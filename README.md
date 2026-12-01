# Linux System Check

A Bash script for basic Linux system diagnostics. It checks CPU and memory usage, root filesystem disk usage, and the number of items in a specified directory.

## Features

- **CPU usage** — measures CPU utilization using two snapshots of `/proc/stat`.
- **Memory usage** — calculates memory usage based on total and available memory.
- **Disk usage** — checks the usage of the root filesystem (`/`).
- **Directory statistics** — counts files and directories at the first level of a specified directory, including hidden items.
- **System information** — displays the current user, kernel version, and date.
- **Overall status** — combines individual check results into one status.

## Status Levels

The script uses four status levels:

| Status | Description |
|---|---|
| NORMAL | Resource usage is within normal limits. |
| WARNING | Resource usage is above the warning threshold. |
| CRITICAL | Resource usage has reached the critical threshold. |
| UNKNOWN | A metric could not be collected or validated. |

### Thresholds

| Metric | WARNING | CRITICAL |
|---|---:|---:|
| CPU | > 70% | >= 85% |
| Memory | > 80% | >= 90% |
| Disk | > 80% | >= 90% |

## Requirements

- Linux
- Bash 4.3 or newer
- GNU Findutils (`find` with `-printf` support)
- Standard Linux utilities: `awk`, `df`, `free`, `sed`, `sleep`, `uname`, `whoami`, and `date`
- Access to `/proc/stat`

## Installation

Clone the repository:

```bash
git clone https://github.com/itzjackkkk/linux-system-check.git
cd linux-system-check
```

Make the script executable:

```bash
chmod +x system_check.sh
```

## Usage

Run the script using the default directory (`$HOME`):

```bash
./system_check.sh
```

You can also specify a directory:

```bash
./system_check.sh /var/log
```

The directory argument affects only the directory statistics check. Disk usage always refers to the root filesystem (`/`).

## Example Output

```text
System Information
------------------
User:       example
Kernel:     6.x.x
Date:       Mon Dec 1 12:00:00 UTC 2026
Directory:  /home/example
Items:      15

Resource Usage
--------------
Disk:       45% [NORMAL]
Memory:     62% [NORMAL]
CPU:        12.50% [NORMAL]

Overall Status: NORMAL
```

*The values above are illustrative and may differ on your system.*

## How It Works

### CPU

The script reads CPU counters from `/proc/stat`, waits one second, and reads them again. It calculates CPU utilization from the difference between the two measurements. Idle time includes both idle and I/O wait counters.

### Memory

The script uses the `free` command to get total and available memory. Memory usage is calculated as:

```text
(total memory - available memory) / total memory * 100
```

### Disk

The script uses `df` to check the percentage of used space on the root filesystem (`/`).

### Directory Statistics

The script uses `find` to count files and directories located directly inside the specified directory. It does not count nested contents recursively.

## Error Handling

If a metric cannot be collected or contains invalid data, its status is set to `UNKNOWN`.

The script also validates its input:
- More than one argument is not allowed.
- The specified directory must exist and be accessible.

## Exit Codes

- `0` — successful execution.
- `1` — invalid arguments or invalid directory.

## Limitations

- Disk usage is checked only for the root filesystem (`/`).
- Directory statistics include only the first level of the specified directory.
- CPU usage is measured over approximately one second.
- The script depends on Linux-specific interfaces such as `/proc/stat`.

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.
