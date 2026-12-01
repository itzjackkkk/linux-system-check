#!/usr/bin/env bash
set -o pipefail

curr_user=""
kernel_ver=""
curr_date=""
items_count=0

disk_usage=""
disk_usage_status="UNKNOWN"

memory_usage=""
memory_usage_status="UNKNOWN"

cpu_usage="UNKNOWN"
cpu_usage_status="UNKNOWN"

overall_status="UNKNOWN"


if [ "$#" -gt 1 ]; then
    echo "Передано слишком много аргументов" >&2
    exit 1
fi
if [ "$#" -lt 1 ]; then
    directory="$HOME"
    echo "Аргумент не передан, значение по умолчанию - $directory"
else
    directory="$1"
fi

if [ -z "$directory" ]; then
    echo "В качестве аргумента передана пустая строка" >&2
    exit 1
fi
if [ -d "$directory" ]; then
    echo "Каталог '$directory' существует"
else
    echo "Каталог '$directory' не существует" >&2
    exit 1
fi

check_disk() {
    if [ "$#" -ne 2 ]; then
        echo "Ошибка! Некорректное количество аргументов" >&2
        return 1
    fi
    if [ -z "$1" ] || [ -z "$2" ]; then
        echo "В качестве аргумента передана пустая строка" >&2
        return 1
    fi
    if [[ "$1" =~ ^[a-zA-Z_][a-zA-Z_0-9]*$ && "$2" =~ ^[a-zA-Z_][a-zA-Z_0-9]*$ ]]; then
        local -n _disk_usage=$1
        local -n _disk_usage_status=$2
    else
        echo "Неверный формат аргумента" >&2
        return 1
    fi

    if _disk_usage="$(df -h / | awk 'NR==2 {print $5}' | sed 's/%//')"; then
        if [[ "$_disk_usage" =~ ^[0-9]+$ ]]; then
            if [ "$_disk_usage" -ge 90 ]; then
                _disk_usage_status="CRITICAL"
            elif [ "$_disk_usage" -gt 80 ]; then
                _disk_usage_status="WARNING"
            else
                _disk_usage_status="NORMAL"
            fi
        else
            _disk_usage_status="UNKNOWN"
            _disk_usage="UNKNOWN"
            echo "Не удалось получить данные об использовании диска" >&2
        fi
    else
        _disk_usage_status="UNKNOWN"
        _disk_usage="UNKNOWN"
        echo "Попытка получения данных об использовании диска завершилась ошибкой" >&2
    fi
}

if ! check_disk disk_usage disk_usage_status; then
    echo "Не удалось проверить диск" >&2
    exit 1
fi

get_system_info(){
    if [ "$#" -ne 3 ]; then
        echo "Количество аргументов не равно трём" >&2
        return 1
    fi
    if [ -z "$1" ] || [ -z "$2" ] || [ -z "$3" ]; then
        echo "Ошибка! Пустая строка вместо аргумента" >&2
        return 1
    fi
    if [[ "$1" =~ ^[a-zA-Z_][a-zA-Z_0-9]*$ && 
          "$2" =~ ^[a-zA-Z_][a-zA-Z_0-9]*$ &&
          "$3" =~ ^[a-zA-Z_][a-zA-Z_0-9]*$ ]]; then
        local -n _curr_user=$1
        local -n _kernel_ver=$2
        local -n _curr_date=$3
    else
        echo "Неверный формат аргументов" >&2
        return 1
    fi
    if ! _curr_user="$(whoami)"; then
        echo "Ошибка! Данные о пользователе не обработаны" >&2
        return 1
    fi

    if ! _kernel_ver="$(uname -r)"; then
        echo "Ошибка! Данные о версии ядра не обработаны" >&2
        return 1
    fi
    if ! _curr_date="$(date)"; then
        echo "Ошибка! Данные о текущей дате не обработаны" >&2
        return 1
    fi
}

if ! get_system_info curr_user kernel_ver curr_date; then
    echo "Не удалось получить системную информацию" >&2
    exit 1
fi

get_items_count(){
    if [ "$#" -ne 2 ]; then
        echo "Количество аргументов не равно 2" >&2
        return 1
    fi
    if [ -z "$1" ] || [ -z "$2" ]; then
        echo "Ошибка! Пустой аргумент" >&2
        return 1
    fi
    if [[ "$2" =~ ^[a-zA-Z_][a-zA-Z_0-9]*$ ]]; then
        local -n _items_count="$2"
    else
        echo "Некорректный формат аргумента" >&2
        return 1
    fi

    if ! _items_count="$(find "$1" -mindepth 1 -maxdepth 1 -printf '.' | wc -c)"; then
        echo "Ошибка! Данные о количестве объектов в директории не получены." >&2
        return 1
    fi
}

if ! get_items_count "$directory" items_count; then
    echo "Не удалось посчитать объекты каталога" >&2
    exit 1
fi

check_memory(){
    if [ "$#" -ne 2 ]; then
        echo "Ошибка! Некорректное количество аргументов" >&2
        return 1
    fi
    if [ -z "$1" ] || [ -z "$2" ]; then
        echo "Ошибка! Пустой аргумент" >&2
        return 1
    fi
    if [[ "$1" =~ ^[a-zA-Z_][a-zA-Z_0-9]*$ && "$2" =~ ^[a-zA-Z_][a-zA-Z_0-9]*$ ]]; then
        local -n _memory_usage="$1"
        local -n _memory_usage_status="$2"
    else
        echo "Ошибка! Неверный формат" >&2
        return 1
    fi
    local memory_data
    if memory_data=$(free -b | awk  '$1 == "Mem:" {print $2, $7}'); then
        read -r total_ram available_ram <<< "$memory_data"
        if [[ "$total_ram" =~ ^[0-9]+$ && "$available_ram" =~ ^[0-9]+$ ]] && [ "$total_ram" -gt 0 ] && [ "$available_ram" -le "$total_ram" ]; then
            _memory_usage="$(( ( total_ram - available_ram ) * 100 / total_ram ))"
            if [ "$_memory_usage" -ge 90 ]; then
                _memory_usage_status="CRITICAL"
            elif [ "$_memory_usage" -gt 80 ]; then
                _memory_usage_status="WARNING"
            else
                _memory_usage_status="NORMAL"
            fi
        else
            _memory_usage="UNKNOWN"
            _memory_usage_status="UNKNOWN"
        fi
    else
        _memory_usage="UNKNOWN"
        _memory_usage_status="UNKNOWN"
    fi

}

if ! check_memory memory_usage memory_usage_status; then
    echo "Ошибка! Не удалось получить данные об использовании RAM" >&2
    exit 1
fi

check_cpu(){
    if [ "$#" -eq 2 ]; then
        if [[ "$1" =~ ^[a-zA-Z_][a-zA-Z_0-9]*$ && "$2" =~ ^[a-zA-Z_][a-zA-Z_0-9]*$ ]]; then
            local -n _cpu_usage="$1"
            local -n _cpu_usage_status="$2"
        else
            echo "Ошибка! Неверный формат аргументов" >&2
            return 1
        fi
    else
        echo "Ошибка! Некорректное количество аргументов" >&2
        return 1
    fi
    _cpu_usage="UNKNOWN"
    _cpu_usage_status="UNKNOWN"

    local total_1
    local idle_1
    local total_2
    local idle_2
    local delta_total
    local delta_idle
    local cpu_usage_int

    total_1="$(grep '^cpu ' /proc/stat | awk '{sum=0; for (i=2; i<=9; i++) sum+=$i; print sum}' )"
    idle_1="$(grep '^cpu ' /proc/stat | awk '{print $5+$6}')"
    sleep 1
    total_2="$(grep '^cpu ' /proc/stat | awk '{sum=0; for (i=2; i<=9; i++) sum+=$i; print sum}' )"
    idle_2="$(grep '^cpu ' /proc/stat | awk '{print $5+$6}')"

    if [[ ! "$total_1" =~ ^[0-9]+$ ||
      ! "$idle_1" =~ ^[0-9]+$ ||
      ! "$total_2" =~ ^[0-9]+$ ||
      ! "$idle_2" =~ ^[0-9]+$ ]]; then

        echo "Не удалось получить корректные данные CPU" >&2
        _cpu_usage="UNKNOWN"
        _cpu_usage_status="UNKNOWN"
        return 0
    fi

    delta_total="$((total_2 - total_1))"
    delta_idle="$((idle_2 - idle_1))"
    if [ "$delta_total" -le 0 ] || [ "$delta_idle" -lt 0 ] || [ "$delta_idle" -gt "$delta_total" ]; then
        _cpu_usage="UNKNOWN"
    else
        _cpu_usage="$(awk -v total="$delta_total" -v idle="$delta_idle" \
            'BEGIN { printf "%.2f", (total - idle) / total * 100 }')"
    fi

    cpu_usage_int="UNKNOWN"
    if [ "$_cpu_usage" = "UNKNOWN" ]; then
        _cpu_usage_status="UNKNOWN"
    elif [[ "$_cpu_usage" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
        cpu_usage_int=$(awk -v usage="$_cpu_usage" 'BEGIN { printf "%.0f", int(usage * 100) }')
        if [ "$cpu_usage_int" -ge 8500 ]; then
            _cpu_usage_status="CRITICAL"
        elif [ "$cpu_usage_int" -gt 7000 ]; then
            _cpu_usage_status="WARNING"
        else
            _cpu_usage_status="NORMAL"
        fi
    else
        _cpu_usage="UNKNOWN"
        _cpu_usage_status="UNKNOWN"
    fi
}

if ! check_cpu cpu_usage cpu_usage_status; then
    echo "Ошибка! Не удалось выполнить проверку CPU" >&2
    exit 1
fi

get_overall_status(){

    if [ "$#" -eq 4 ]; then
        if [[ "$1" =~ ^[a-zA-Z_][a-zA-Z_0-9]*$ && "$2" =~ ^[a-zA-Z_][a-zA-Z_0-9]*$ && "$3" =~ ^[a-zA-Z_][a-zA-Z_0-9]*$ && "$4" =~ ^[a-zA-Z_][a-zA-Z_0-9]*$ ]]; then
            local -n _disk_usage_status="$1"
            local -n _memory_usage_status="$2"
            local -n _cpu_usage_status="$3"
            local -n _overall_status="$4"
        else
            echo "Ошибка! Неверный формат аргументов" >&2
            return 1
        fi
    else
        echo "Ошибка! Некорректное количество аргументов" >&2
        return 1
    fi

    case "$_disk_usage_status" in
        NORMAL|WARNING|CRITICAL|UNKNOWN)
            ;;
        *)
            echo "Некорректный статус диска" >&2
            return 1
            ;;
    esac

    case "$_memory_usage_status" in
        NORMAL|WARNING|CRITICAL|UNKNOWN)
            ;;
        *)
            echo "Некорректный статус памяти" >&2
            return 1
            ;;
    esac

    case "$_cpu_usage_status" in
        NORMAL|WARNING|CRITICAL|UNKNOWN)
            ;;
        *)
            echo "Некорректный статус CPU" >&2
            return 1
            ;;
    esac

    if [ "$_disk_usage_status" = "CRITICAL" ] || [ "$_memory_usage_status" = "CRITICAL" ] || [ "$_cpu_usage_status" = "CRITICAL" ]; then
        _overall_status="CRITICAL"
    elif [ "$_disk_usage_status" = "WARNING" ] || [ "$_memory_usage_status" = "WARNING" ] || [ "$_cpu_usage_status" = "WARNING" ]; then
        _overall_status="WARNING"
    elif [ "$_disk_usage_status" = "UNKNOWN" ] || [ "$_memory_usage_status" = "UNKNOWN" ] || [ "$_cpu_usage_status" = "UNKNOWN" ]; then
        _overall_status="UNKNOWN"
    else
        _overall_status="NORMAL"
    fi
}

if ! get_overall_status disk_usage_status memory_usage_status cpu_usage_status overall_status; then
    echo "Ошибка! Не удалось получить общее состояние системы" >&2
    exit 1
fi

printf "\n"
printf "========== SYSTEM CHECK REPORT ==========\n"
printf "%-20s %s\n" "User:" "$curr_user"
printf "%-20s %s\n" "Kernel:" "$kernel_ver"
printf "%-20s %s\n" "Date:" "$curr_date"
printf "%-20s %s\n" "Directory:" "$directory"
printf "%-20s %d\n" "Items:" "$items_count"
printf "\n"
if [ "$disk_usage_status" = "UNKNOWN" ]; then
    printf "%-20s %s %s\n" "Disk usage:" "$disk_usage" "[$disk_usage_status]"
else
    printf "%-20s %d%% %s\n" "Disk usage:" "$disk_usage" "[$disk_usage_status]"
fi
if [ "$memory_usage_status" = "UNKNOWN" ]; then
    printf "%-20s %s\n" "Memory usage:" "$memory_usage [$memory_usage_status]"
else
    printf "%-20s %d%% %s\n"   "Memory usage:" "$memory_usage" "[$memory_usage_status]"
fi
if [ "$cpu_usage" = "UNKNOWN" ]; then
    printf "%-20s %s %s\n" "CPU usage:" "$cpu_usage" "[$cpu_usage_status]"
else
    printf "%-20s %s%% %s\n" "CPU usage:" "$cpu_usage" "[$cpu_usage_status]"
fi
printf "\n"
printf "%-20s %s\n" "Overall status:" "$overall_status"
printf "=========================================\n"

