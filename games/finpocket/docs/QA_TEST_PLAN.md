# QA / UAT / RTM
| Test | Requirements | Expected |
|---|---|---|
| T01 | FR001/004/013 | income 2500 expense 1050 => balance 1450 (zero opening); internal transfer unchanged total |
| T02 | FR002 | 1050/2000 => 52.5%, remaining 950; period boundaries and rollover |
| T03 | FR003 | target 15000 saved 4500 over 12 months => 875/month; completed and zero-date cases |
| T04 | FR009/010 | custom fields validate, archive/reassign retains historic entry |
| T05 | FR008/012/023/024 | denied/revoked access leaves manual workflow; duplicates across bank/Play flagged; uncertain candidate requires review |
| T06 | FR011/006 | renewal/trial, DST and repeated schedule events; no duplicate entry |
| T07 | FR014/015/016 | invalid import rejected, restore exact amounts, deletion, lock and backup encryption |
| T08 | FR018 | test ads only, denied/unknown consent, offline and no-fill, no sensitive data |
| T09 | FR019 | resource keys equal AZ/EN/RU; locale formatting, large text and TalkBack |
| T10 | NFR001/002/003/007/009 | launch, size, 100k records, API26/35/36, tablet, rotation, 16KB |
| T11 | NFR010/015/017 | migration, dependency audit, APK CRC/signature/ZIP parity, AAB check |
| T12 | FR017/020/021/022 | achievements optional, audit undo, later modules gated |
All tests NOT RUN. Owner UAT: install actual APK, complete core journeys in all languages, check backups and permission decline, report device/version and defects without personal data. Release only after evidence and approval. Retest all impacted IDs after changes.
