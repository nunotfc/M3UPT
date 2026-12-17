#!/bin/bash

# RTP 1 (no DRM) - update the media playlist URL
#
# The CDN sometimes serves a cached gzip copy of these playlists to clients that
# did not ask for compression, which breaks players such as VLC or BASS. A query
# string that changes on every run helps to avoid those copies.

BASE="https://streaming-live.rtp.pt/liverepeater/smil:rtp1HD.smil"
UA="Mozilla/5.0 (X11; Linux x86_64; rv:161.0) Gecko/20100101 Firefox/161.0"
FILE="RTP1.m3u8"
NOW=$(date +%s)

MASTER=$(curl -sf --compressed --max-time 15 --retry 2 -A "$UA" \
  -H "Origin: https://www.rtp.pt" \
  -e "https://www.rtp.pt/play/direto/rtp1" \
  "$BASE/playlist.m3u8?nodrm=$NOW" | tr -d '\r\0')

# Keep only well-formed names and pick the highest bitrate
CHUNKLIST=$(grep -oE '^chunklist_b[0-9]+[A-Za-z0-9_]*\.m3u8' <<< "$MASTER" | sort -t b -k 2.1,2n | tail -n 1)

# If the playlist is unavailable, keep the existing URL
if [ -z "$CHUNKLIST" ]; then
  echo "No RTP 1 playlist found - keeping the existing URL."
  exit 0
fi

BANDWIDTH=$(grep -oE 'b[0-9]+' <<< "$CHUNKLIST" | head -n 1 | tr -d b)

cat > "$FILE" << EOF
#EXTM3U
#EXT-X-VERSION:3
#EXT-X-STREAM-INF:BANDWIDTH=$BANDWIDTH
$BASE/$CHUNKLIST?nodrm=$NOW
EOF

exit 0
