#!/bin/bash
echo "$0 <time e.g. 2200 for start of recording> <day of week Monday is 1> [cover.jpeg]"

day=$(date +%w)
today=$(date +%s)
off=$(echo "$day-${2:-7}" | awk -F "-" '{ print (($1-$2>=0?$1-$2:7+$1-$2))*24*3600; }')

cover=${3:-ak.jpeg}
cover="${HOME}/Pictures/${cover}"
echo "Using cover: $cover"

before=$((today - off))
file_date=$(date --date=@"$before" +%Y%m%d)
base="la.hellorayo.co.uk"
start=${1:-2200}

echo "Start at time $start on $file_date"

file="https://$base/jazz/Jazz-${file_date}-${start}.mp3"
echo "$file"

embed_cover() {
    local audio_file="$1"
    local cover_img="${2:-${HOME}/Pictures/ak.jpeg}"

    if [ ! -f "$audio_file" ]; then
        echo "Error: Audio file not found at $audio_file"
        return 1
    fi

    if [ ! -f "$cover_img" ]; then
        echo "Warning: Cover image not found at $cover_img"
        return 1
    fi

    local ext="${audio_file##*.}"
    local ext_lower="${ext,,}"
    local tmp_cover="${audio_file%.*}.cover.${ext}"
    local extra_flags=()

    if [ "$ext_lower" = "mp3" ]; then
        extra_flags=(-id3v2_version 3)
    elif [ "$ext_lower" != "m4a" ]; then
        echo "Warning: Unsupported audio format .$ext"
        return 1
    fi

    if ffmpeg -nostdin -loglevel error -y -i "$audio_file" -i "$cover_img" \
        -map 0:a -map 1:v -c copy "${extra_flags[@]}" \
        -disposition:v:0 attached_pic "$tmp_cover"; then
        mv "$tmp_cover" "$audio_file"
    else
        echo "Warning: Failed to attach cover art from $cover_img"
        rm -f "$tmp_cover"
        return 1
    fi
}

# Helper to remove old dated copies, copy the new dated file to Music folders, and embed art
publish_track() {
    local src="$1"
    local prefix="$2"
#   local dest_name="${prefix}-${file_date}.mp3"
    local dest_name="${prefix}.mp3"

    rm -f ~/Music/"${prefix}"-*.mp3 ~/Music/mp3/"${prefix}"-*.mp3
    cp "$src" ~/Music/"$dest_name"
    embed_cover ~/Music/"$dest_name" "$cover"
    cp ~/Music/"$dest_name" ~/Music/mp3/"$dest_name"
}

# Helper to cleanly merge 3 raw MP3s into a single dated j3hour file with one cover
build_j3hour() {
    local f1="$1"
    local f2="$2"
    local f3="$3"
#   local dest_name="j3hour-${file_date}.mp3"
    local dest_name="j3hour.mp3"

    rm -f ~/Music/j3hour-*.mp3 ~/Music/j3hour.mp3
    ffmpeg -nostdin -loglevel error -y -i "concat:${f1}|${f2}|${f3}" -c copy ~/Music/"$dest_name"
    embed_cover ~/Music/"$dest_name" "$cover"
}

codeback=$(curl -LIs "$file" -o /dev/null -w "%{http_code}\n")
echo "$codeback"

if [ "$codeback" != '200' ]; then
    echo -e "Sound file:\e[31m $file is not available\e[0m"
    while [ "$codeback" == '408' ] || [ "$codeback" == '521' ] || [ "$codeback" == '504' ]; do
        sleep 180
        codeback=$(curl -LIs "$file" -o /dev/null -w "%{http_code}\n")
        echo -e "Again sound file:\e[31m $file is not available\e[0m"
        echo "$codeback"
    done
    if [ "$codeback" != '200' ]; then
        exit 12
    fi
fi

mkdir -p ~/sound ~/Music/mp3
cd ~/sound || exit 1

if [ "$start" = '2200' ]; then
    if [ "${2:-0}" = '7' ]; then
        echo "10pm on Sunday"
        curl -L "$file" > temp.mp3
        id3v2 -l temp.mp3
        if [ "$(stat -c%s temp.mp3)" -gt 1000 ]; then
            id3v2 -c "$(date +%a-%d-%m-%Y:%T) $(uname -a)" temp.mp3
            mv temp.mp3 jn.mp3
        fi

        publish_track "jn.mp3" "jn"
        build_j3hour "jn.mp3" "df.mp3" "ny.mp3"

    elif [ "${2:-0}" = '6' ]; then
        echo "10pm on Saturday"
        curl -L "$file" > temp.mp3
        id3v2 -l temp.mp3
        if [ "$(stat -c%s temp.mp3)" -gt 1000 ]; then
            id3v2 -c "$(date +%a-%d-%m-%Y:%T) $(uname -a)" temp.mp3
            mv temp.mp3 ny.mp3
        fi

        publish_track "jn.mp3" "jn"
        publish_track "ny.mp3" "ny"
        build_j3hour "ny.mp3" "cp.mp3" "jn.mp3"
    fi

elif [ "$start" = '1800' ]; then
    if [ "${2:-0}" = '7' ]; then
        echo "6pm on Sunday"
    elif [ "${2:-0}" = '6' ]; then
        echo "6pm on Saturday"
        curl -L "$file" > temp.mp3
        id3v2 -l temp.mp3
        if [ "$(stat -c%s temp.mp3)" -gt 1000 ]; then
            id3v2 -c "$(date +%a-%d-%m-%Y:%T) $(uname -a)" temp.mp3
            mv temp.mp3 cp.mp3
        fi

        publish_track "cp.mp3" "cp"
        publish_track "cp.mp3" "j3hour"
    fi

elif [ "$start" = '2100' ]; then
    if [ "${2:-0}" = '5' ]; then
        echo "9pm on Friday"
        curl -L "$file" > temp.mp3
        id3v2 -l temp.mp3
        if [ "$(stat -c%s temp.mp3)" -gt 1000 ]; then
            id3v2 -c "$(date +%a-%d-%m-%Y:%T) $(uname -a)" temp.mp3
            mv temp.mp3 af.mp3
        fi

        publish_track "af.mp3" "af"
        publish_track "af.mp3" "j3hour"
    fi

elif [ "$start" = '1700' ]; then
    if [ "${2:-0}" = '7' ]; then
        echo "5pm on Sunday"
        curl -L "$file" > temp.mp3
        id3v2 -l temp.mp3
        if [ "$(stat -c%s temp.mp3)" -gt 1000 ]; then
            id3v2 -c "$(date +%a-%d-%m-%Y:%T) $(uname -a)" temp.mp3
            mv temp.mp3 df.mp3
        fi

        publish_track "df.mp3" "df"
        publish_track "df.mp3" "j3hour"
    elif [ "${2:-0}" = '6' ]; then
        echo "5pm on Saturday"
    fi

else
    curl -L "$file" > temp.mp3
    id3v2 -l temp.mp3
    if [ "$(stat -c%s temp.mp3)" -gt 1000 ]; then
        id3v2 -c "$(date +%a-%d-%m-%Y:%T) $(uname -a)" temp.mp3
        mv temp.mp3 jazz.mp3
    fi
fi

mpc --wait update

