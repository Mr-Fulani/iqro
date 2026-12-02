"""MP3 length from the first bytes of a file, so whole surahs need not be downloaded."""

from __future__ import annotations

ID3_HEADER_BYTES = 10
# Enough for the first MPEG frame and its Xing/Info/VBRI header after any ID3 tag.
FRAME_PROBE_BYTES = 16_384

# Layer III bitrates in kbps for bitrate index 1..14.
_BITRATES_MPEG1 = (32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320)
_BITRATES_MPEG2 = (8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160)
_SAMPLE_RATES = {1: (44100, 48000, 32000), 2: (22050, 24000, 16000), 25: (11025, 12000, 8000)}
_VERSIONS = {3: 1, 2: 2, 0: 25}


def id3_tag_length(head: bytes) -> int:
    """Bytes taken by a leading ID3v2 tag (0 when there is none)."""

    if len(head) < ID3_HEADER_BYTES or head[:3] != b"ID3":
        return 0
    size = 0
    for byte in head[6:10]:
        size = (size << 7) | (byte & 0x7F)
    footer = ID3_HEADER_BYTES if head[5] & 0x10 else 0
    return ID3_HEADER_BYTES + size + footer


def mp3_duration_ms(frames: bytes, *, audio_offset: int, size_bytes: int) -> int | None:
    """Length of an MPEG Layer III file.

    `frames` starts at `audio_offset` (right after the ID3 tag). A Xing/Info or VBRI
    header gives the exact frame count; otherwise the file is constant bitrate.
    """

    index = 0
    while index + 4 <= len(frames):
        b1, b2, b3, b4 = frames[index : index + 4]
        version = _VERSIONS.get((b2 >> 3) & 3)
        bitrate_index = b3 >> 4
        rate_index = (b3 >> 2) & 3
        if (
            b1 == 0xFF
            and (b2 & 0xE0) == 0xE0
            and version is not None
            and (b2 >> 1) & 3 == 1  # Layer III
            and 0 < bitrate_index < 15
            and rate_index < 3
        ):
            break
        index += 1
    else:
        return None

    mono = b4 >> 6 == 3
    sample_rate = _SAMPLE_RATES[version][rate_index]
    samples_per_frame = 1152 if version == 1 else 576
    bitrate_kbps = (_BITRATES_MPEG1 if version == 1 else _BITRATES_MPEG2)[bitrate_index - 1]
    side_info = (17 if mono else 32) if version == 1 else (9 if mono else 17)
    xing = index + 4 + side_info
    vbri = index + 36
    frame_count: int | None = None
    if frames[xing : xing + 4] in (b"Xing", b"Info") and len(frames) >= xing + 12:
        if frames[xing + 7] & 1:
            frame_count = int.from_bytes(frames[xing + 8 : xing + 12], "big")
    elif frames[vbri : vbri + 4] == b"VBRI" and len(frames) >= vbri + 18:
        frame_count = int.from_bytes(frames[vbri + 14 : vbri + 18], "big")
    if frame_count:
        return round(frame_count * samples_per_frame * 1000 / sample_rate)
    audio_bytes = size_bytes - audio_offset - index
    if audio_bytes <= 0:
        return None
    return round(audio_bytes * 8 / bitrate_kbps)
