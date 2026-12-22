set shell := ["bash", "-eu", "-o", "pipefail", "-c"]

default:
    @just install

# Install a profile interactively, or run `just install thinkpad-x1-gen9`.
install profile="":
    #!/usr/bin/env bash
    readonly CONFIG_DIRECTORY="/etc/wireplumber/wireplumber.conf.d"
    readonly PROFILES_DIRECTORY="{{justfile_directory()}}/profiles"
    profile="{{profile}}"

    select_profile() {
        if [[ -n "${profile}" ]]; then
            printf '%s\n' "${profile}"
            return
        fi

        PS3="Select a DSP profile: "
        select selected_profile in omnibook-fh0xxx thinkpad-x1-gen7 thinkpad-x1-gen9 zenbook-um3405ga Cancel; do
            case "${selected_profile}" in
                omnibook-fh0xxx|thinkpad-x1-gen7|thinkpad-x1-gen9|zenbook-um3405ga)
                    printf '%s\n' "${selected_profile}"
                    return
                    ;;
                Cancel)
                    exit 0
                    ;;
                *)
                    echo "Choose a listed profile."
                    ;;
            esac
        done
    }

    load_profile() {
        default_device="alsa_output.pci-0000_00_1f.3-platform-skl_hda_dsp_generic.HiFi__Speaker__sink"
        case "$1" in
            omnibook-fh0xxx)
                device_name="HP OmniBook Ultra (FH0xxx)"
                filter_file="omnibook-fh0xxx-filter-chain.json"
                config_file="99-omnibook.conf"
                ;;
            thinkpad-x1-gen7)
                device_name="ThinkPad X1 Carbon Gen 7"
                filter_file="x1c-gen7-filter-chain.json"
                config_file="99-x1c.conf"
                ;;
            thinkpad-x1-gen9)
                device_name="ThinkPad X1 Carbon Gen 9"
                filter_file="x1c-gen9-filter-chain.json"
                config_file="99-x1c.conf"
                ;;
            zenbook-um3405ga)
                device_name="ASUS Zenbook 14 (UM3405GA)"
                filter_file="zenbook-um3405ga-filter-chain.json"
                config_file="99-zenbook.conf"
                default_device="alsa_output.pci-0000_63_00.6.analog-stereo"
                ;;
            *)
                echo "Unknown profile: $1" >&2
                exit 1
                ;;
        esac
    }

    restart_audio_services() {
        echo
        echo "Restarting audio services..."
        systemctl --user restart pipewire pipewire-pulse wireplumber
    }

    detect_audio_device() {
        local detected_device

        detected_device=$(pw-dump 2>/dev/null | grep -o 'alsa_output\.pci-[^"]*Speaker[^"]*' | head -n1 || true)
        if [[ -z "${detected_device}" ]]; then
            detected_device=$(pw-dump 2>/dev/null | grep -o 'alsa_output\.pci-[^"]*analog-stereo' | head -n1 || true)
        fi
        if [[ -n "${detected_device}" ]]; then
            echo "Detected speaker device: ${detected_device}" >&2
            printf '%s\n' "${detected_device}"
            return
        fi

        echo "Could not auto-detect speaker device." >&2
        printf '%s\n' "${default_device}"
    }

    selected_profile=$(select_profile)
    load_profile "${selected_profile}"
    source_directory="${PROFILES_DIRECTORY}/${selected_profile}"

    if [[ ! -f "${source_directory}/${filter_file}" || ! -f "${source_directory}/${config_file}" ]]; then
        echo "Profile files are missing from ${source_directory}." >&2
        exit 1
    fi

    if [[ -f "${CONFIG_DIRECTORY}/${filter_file}" && -f "${CONFIG_DIRECTORY}/${config_file}" ]]; then
        read -r -p "${device_name} DSP is enabled. Disable it? (y/N): " response
        if [[ "${response}" =~ ^[Yy]$ ]]; then
            echo "Removing ${device_name} Audio DSP configuration..."
            sudo rm -f "${CONFIG_DIRECTORY}/${filter_file}" "${CONFIG_DIRECTORY}/${config_file}"
            restart_audio_services
            echo
            echo "DSP has been disabled."
        fi
        exit 0
    fi

    read -r -p "Enable ${device_name} DSP? (Y/n): " response
    [[ "${response}" =~ ^[Nn]$ ]] && exit 0

    echo "Before proceeding, set your speaker volume to 100%; the DSP controls volume."
    echo "Find your device name with: pw-dump | grep -E 'alsa_output\.pci-'"
    echo
    audio_device=$(detect_audio_device)
    read -r -p "Enter device name (or press Enter to use ${audio_device}): " user_device
    audio_device="${user_device:-${audio_device}}"

    read -r -p "Hide the raw speaker device? (Y/n): " hide_parent
    if [[ "${hide_parent}" =~ ^[Nn]$ ]]; then
        hide_parent=false
    else
        hide_parent=true
    fi

    echo "Installing DSP configuration..."
    sudo install -d -m 0755 "${CONFIG_DIRECTORY}"
    sudo install -m 0644 "${source_directory}/${filter_file}" "${CONFIG_DIRECTORY}/${filter_file}"
    sudo install -m 0644 "${source_directory}/${config_file}" "${CONFIG_DIRECTORY}/${config_file}"
    sudo sed -i "s|@DEVICE_NAME@|${audio_device}|g" "${CONFIG_DIRECTORY}/${filter_file}" "${CONFIG_DIRECTORY}/${config_file}"
    sudo sed -i "s|@FILTER_PATH@|${CONFIG_DIRECTORY}/${filter_file}|g" "${CONFIG_DIRECTORY}/${config_file}"
    sudo sed -i "s|@HIDE_PARENT@|${hide_parent}|g" "${CONFIG_DIRECTORY}/${config_file}"

    restart_audio_services
    echo
    echo "DSP has been enabled for device: ${audio_device}"
    echo "Select the enhanced speakers as your default output device if needed."
