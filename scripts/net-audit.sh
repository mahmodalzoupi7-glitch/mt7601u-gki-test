#!/system/bin/sh
# Read-only local network and USB inventory for Android.
# This script does not change device state, send probes, or load/unload modules.

set -u

section() {
    printf '\n=== %s ===\n' "$1"
}

show_command() {
    label=$1
    shift
    printf '\n[%s]\n' "$label"
    if command -v "$1" >/dev/null 2>&1; then
        "$@" 2>&1 || printf '(تعذر تنفيذ الأمر أو لا توجد بيانات)\n'
    else
        printf '(الأمر غير متوفر)\n'
    fi
}

read_value() {
    file=$1
    if [ -r "$file" ]; then
        IFS= read -r value < "$file" || value=''
        printf '%s' "$value"
    else
        printf '%s' 'غير متاح'
    fi
}

section 'SYSTEM'
printf 'timestamp: %s\n' "$(date 2>/dev/null || printf 'غير متاح')"
printf 'device: %s\n' "$(getprop ro.product.model 2>/dev/null || printf 'غير متاح')"
printf 'android_release: %s\n' "$(getprop ro.build.version.release 2>/dev/null || printf 'غير متاح')"
printf 'kernel: %s\n' "$(uname -r 2>/dev/null || printf 'غير متاح')"
printf 'identity: %s\n' "$(id 2>/dev/null || printf 'غير متاح')"
printf 'note: قراءة محلية فقط؛ لا حاجة إلى su ولا يجري تغيير إعدادات الجهاز.\n'

section 'NETWORK'
show_command 'واجهات وعناوين الشبكة' ip -brief address
show_command 'المسارات' ip route show
show_command 'معلومات Wi-Fi' iw dev
show_command 'الأجهزة اللاسلكية' iw phy

printf '\n[واجهات من sysfs]\n'
if [ -d /sys/class/net ]; then
    for iface_path in /sys/class/net/*; do
        [ -e "$iface_path" ] || continue
        iface=${iface_path##*/}
        printf 'interface: %s | state: %s | address: %s' \
            "$iface" \
            "$(read_value "$iface_path/operstate")" \
            "$(read_value "$iface_path/address")"
        if [ -d "$iface_path/wireless" ] || [ -d "$iface_path/phy80211" ]; then
            printf ' | wireless: yes'
        else
            printf ' | wireless: no/unknown'
        fi
        if [ -L "$iface_path/device/driver" ]; then
            driver=$(basename "$(readlink "$iface_path/device/driver" 2>/dev/null)" 2>/dev/null)
            printf ' | driver: %s' "${driver:-غير متاح}"
        fi
        printf '\n'
    done
else
    printf '(مسار واجهات الشبكة غير متاح)\n'
fi

section 'USB'
printf 'usb_sysfs: %s\n' "$( [ -d /sys/bus/usb/devices ] && printf 'متاح' || printf 'غير متاح')"
if [ -d /sys/bus/usb/devices ]; then
    found_usb=0
    for usb_path in /sys/bus/usb/devices/*; do
        [ -d "$usb_path" ] || continue
        [ -r "$usb_path/idVendor" ] || continue
        found_usb=1
        name=${usb_path##*/}
        vendor=$(read_value "$usb_path/idVendor")
        product=$(read_value "$usb_path/idProduct")
        manufacturer=$(read_value "$usb_path/manufacturer")
        product_name=$(read_value "$usb_path/product")
        busnum=$(read_value "$usb_path/busnum")
        devnum=$(read_value "$usb_path/devnum")
        printf 'usb_device: %s | id: %s:%s | bus: %s | device: %s | manufacturer: %s | product: %s\n' \
            "$name" "$vendor" "$product" "$busnum" "$devnum" "$manufacturer" "$product_name"
    done
    if [ "$found_usb" -eq 0 ]; then
        printf '(لم تُعثر على أجهزة USB ذات معرفات VID/PID في sysfs)\n'
    fi
else
    printf '(لا يمكن قراءة قائمة USB من sysfs)\n'
fi
show_command 'قائمة lsusb (إن توفرت)' lsusb

section 'MODULES'
show_command 'وحدات النواة المحملة' cat /proc/modules
printf '\n[تعريفات USB الشبكية الظاهرة]\n'
if [ -d /sys/bus/usb/drivers ]; then
    for driver_path in /sys/bus/usb/drivers/*; do
        [ -e "$driver_path" ] || continue
        driver=${driver_path##*/}
        case "$driver" in
            *rndis*|*rtl*|*mt76*|*ath*|*rt2*|*asix*|*cdc_ether*|*usbnet*)
                printf '%s\n' "$driver"
                ;;
        esac
    done
else
    printf '(قائمة تعريفات USB غير متاحة)\n'
fi

section 'END'
printf 'اكتمل الجرد. النتائج معلومات محلية وقد تتضمن عناوين IP أو MAC أو أسماء أجهزة؛ راجعها قبل مشاركتها.\n'
exit 0
