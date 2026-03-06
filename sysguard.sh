#!/bin/bash
set -e
# =======================sistem durumu fonksiyonları=================================
prev_total=0
prev_idle=0


clear
get_cpu_info(){


 read cpu user nice system idle iowait irq softirq steal guest guest_nice < /proc/stat
    total=$((user+nice+system+idle+iowait+irq+softirq+steal))

    # Eğer ilk ölçüm, sadece snapshot al
    if [ "$prev_total" -eq 0 ]; then
        prev_total=$total
        prev_idle=$idle
        sleep 1   # bir sonraki ölçüm için bekle
        read cpu user nice system idle iowait irq softirq steal guest guest_nice < /proc/stat
        total=$((user+nice+system+idle+iowait+irq+softirq+steal))
        top_fark=$((total - prev_total))
        idle_fark=$((idle - prev_idle))
    else
        top_fark=$((total - prev_total))
        idle_fark=$((idle - prev_idle))
    fi

    cpu_usage=$(awk "BEGIN {printf \"%.1f\", (($top_fark-$idle_fark)*100)/$top_fark}")

    prev_total=$total
    prev_idle=$idle

    echo "$cpu_usage"
    
}

get_ram_info(){

mem_total=$(awk '/MemTotal/ {print $2}' /proc/meminfo)
    mem_available=$(awk '/MemAvailable/ {print $2}' /proc/meminfo)

    mem_used=$((mem_total - mem_available))
    mem_percent=$(( mem_used * 100 / mem_total ))

    mem_used_mb=$((mem_used / 1024))
    mem_total_mb=$((mem_total / 1024))

    echo "$mem_used_mb/$mem_total_mb MB (%$mem_percent)"
}


uptime_info(){

up=$(awk '{print int($1/86400)" gün "int(($1%86400)/3600)" saat "int(($1%3600)/60)" dk"}' /proc/uptime)
echo "$up"

}

load_average(){

load=$(awk '{print $1}' /proc/loadavg)
echo "$load"
}

get_disk_info(){
read total used percent <<< $(df -h / | awk  'NR==2 {print $2, $3, $5}')
echo "$used/$total ($percent)"

}

get_cpu_temp(){

    if command -v sensors &> /dev/null; then
    temp=$(sensors | awk '/Core/ {sum+=$3} END {if(NR>0) print int(sum/NR)"°C"; else print "N/A"}' | tr -d '+')
    echo "${temp:-N/A}"
    else
    echo "N/A"
    fi
}

get_gpu_temp(){
    # Nvidia GPU var mı diye kontrol
    if command -v nvidia-smi &> /dev/null; then
        temp=$(nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader)
        echo "${temp:-N/A}°C"
    else
        echo "N/A"
    fi
}

get_active_progress(){

pscikti=$(ps -eo pid,comm,user,%cpu,%mem,etime --sort=-%cpu)
echo "$pscikti"


}

# =============================================



sistemDurumu() {
    
    clear

    # Statik alan (bir kere yazılır)
    echo "================ SENTINEL - Sistem Durumu ================"
    echo
    echo "CPU            : "
    echo "RAM            : "
    echo "SİSTEM SÜRESİ  : "
    echo "SİSTEM YÜKÜ    : "
    echo "DİSK KULLANIMI : "
    echo "CPU SICAKLIĞI  : "
    echo "GPU SICAKLIĞI  :"
    echo "=========================================================="
    echo "Çıkmak için (Q)"

RENK_YESIL="\033[32m"
RENK_SARI="\033[33m"
RENK_KIRMIZI="\033[31m"
RENK_RESET="\033[0m"


if (( $(echo "$cpu > 80" | bc -l 2>/dev/null) )); then
    cpu_renk=$RENK_KIRMIZI
elif (( $(echo "$cpu > 50" | bc -l 2>/dev/null) )); then
    cpu_renk=$RENK_SARI
else
    cpu_renk=$RENK_YESIL
fi

if (( $(echo "$mem_percent > 80" | bc -l 2>/dev/null) )); then
    ram_renk=$RENK_KIRMIZI
elif (( $(echo "$mem_percent > 50" | bc -l 2>/dev/null) )); then
    ram_renk=$RENK_SARI
else
    ram_renk=$RENK_YESIL
fi

if (( $(echo "$loadaverage > 80" | bc -l 2>/dev/null) )); then
    ram_renk=$RENK_KIRMIZI
elif (( $(echo "$loadaverage > 50" | bc -l 2>/dev/null) )); then
    load_renk=$RENK_SARI
else
    load_renk=$RENK_YESIL
fi
    while true; do

        cpu=$(get_cpu_info)
        ram=$(get_ram_info)
        uptime=$(uptime_info)
        loadaverage=$(load_average)
        diskkullanimi=$(get_disk_info)
        cputemp=$(get_cpu_temp)
        gputemp=$(get_gpu_temp)

        # İmleci sabit satırlara taşı
        echo -e "\033[3;20H${cpu_renk}$cpu %${RENK_RESET}"
        echo -e "\033[4;20H${ram_renk}$ram${RENK_RESET}"
        echo -e "\033[5;20H$uptime     "
        echo -e "\033[6;20H${load_renk}$loadaverage${RENK_RESET}"
        echo -e "\033[7;20H$diskkullanimi"
        echo -e "\033[8;20H$cputemp"
        echo -e "\033[9;20H$gputemp"
        if read -s -t 1 -n 1 key; then
            [[ $key == "q" ]] && clear && break 
        fi

        sleep 1
    done
}


islemAnalizi(){

clear
echo "==================================SENTİNEL - İşlem Analizi=================================="
echo
echo "     PID             NAME               USER           CPU%           MEM%           ETİME"
echo "--------------------------------------------------------------------------------------------"
echo

while true; do
ps=$(get_active_progress)

echo -e "\033[5;1H"

satir=0

  while read -r pid comm user cpu mem etime   ;do

     if [ $satir -eq 0 ]; then
     satir=$((satir+1))
      continue
     fi

     echo -e "   \033[$((4+satir));1H"
     

     printf "  %-8s      %-15s        %-10s      %-8s       %-8s       %-12s\n" "$pid" "$comm" "$user" "$cpu" "$mem" "$etime"
     satir=$((satir+1))
echo "=========================================================="
echo "çıkmak için (Q)"

  done <<< "$ps"

   if read -s -t 1 -n 1 key; then
            [[ $key == "q" ]] && clear && break
        
        fi

        sleep 1



done

}

acikPortlar(){
clear

    echo "================ SENTINEL - Açık Portlar ======================="
    
    echo " PORT  PROTOKOL      PID        UYGULAMA             DURUM"
    

    while true; do
        # Port bilgilerini al, sadece ilk 20 satır göster
        ports=$(ss -tulnp 2>/dev/null | tail -n +2 | head -n 20)

        # Cursoru sabit satırlara taşı (5. satırdan başlıyoruz)
        satir=0
        while read -r line; do
            echo -e "\033[$((5 + satir));1H$line      "
            satir=$((satir+1))
        done <<< "$ports"

        echo "-----------------------------------------------------------"
        echo "çıkmak için (Q)"

        # q tuşu ile çıkış
        if read -s -t 1 -n 1 key; then
            [[ $key == "q" ]] && clear && break
        fi

        sleep 1
    done
}




menu(){


echo "                             |===================================================================|"
echo "                             |                           SENTİNEL v1.0                           |"
echo "                             |                       System Monitoring Tool                      |"
echo "                             |===================================================================|"
echo "                             |                       1) Sistem Durumu                            |"
echo "                             |                       2) İşlem Analizi                            |"
echo "                             |                       3) Açık Portlar                             |"
echo "                             |                                                                   |"
echo "                             |                                                                   |"
echo "                             |                       4) Çıkış                                    |"
echo "                             |===================================================================|"




read -p "Seçiminizi girin:" secim


case $secim in

1) sistemDurumu ;;

2) islemAnalizi ;;

3) acikPortlar ;;


4)

read -p "Programdan çıkış yapmak istediğinize emin misiniz ?(e/h)" cikis

if [ "$cikis" != "h"  ]; then

echo "Çıkış yapılıyor..."

sleep 1

clear
exit

fi

;;

*)

echo "geçersiz seçim tuşladınız..."

;;


esac
}

while true; do
menu

done






