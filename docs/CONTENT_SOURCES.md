# Content sources and permission

**Status: 8 HadeethEnc hadiths are in the app (Arabic v1.9.0, copied by
`tool/import_hadeethenc.py`). Nothing from QuranEnc or IslamHouse yet.**

Permission was given by email on 2026-12-27 to Mohammad Abo Al Ghozlan by
Abdullah Radman, IslamHouse.com team, Islamic Content Service Association in
Languages, for Rafiq Al-Salah and his other Islamic projects, with no contract
and no fee. Keep the original email: this file is only a summary.

## Conditions

1. Text is shown exactly as published, without any change.
2. The source is written where the text appears.
3. The content stays free for every user.
4. Errors found are reported to radman@islamhouse.com.

## Source line

| Content | Line to show |
| --- | --- |
| Verse translation | Translation name, version number, `Source: QuranEnc.com` |
| Hadith | `Source: HadeethEnc.com` |
| Book content | Book name, `Source: IslamHouse.com`, link to its page |

## Sources

| Content | Link |
| --- | --- |
| Hadiths with explanations | https://hadeethenc.com/en/home#downloads |
| Quran translations and tafsir | https://quranenc.com/en/home#devs_api |
| Hisn al-Muslim, Arabic | https://islamhouse.com/ar/books/2842277/ |
| Hisn al-Muslim, English | https://islamhouse.com/en/books/2846907/ |
| Developer portal | https://dev.islamiccontent.org/ |

## Rules for this code base

- A dua item keeps the line in `source` and the page link in `sourceUrl`. The
  content check rejects an IslamHouse source without a link.
- Import text from the published file or API response. Never type, trim,
  re-vocalize or "fix" it by hand.
- A dua cut out of a longer hadith is a change. Take dua wording from the book's
  own entry, and show a hadith from HadeethEnc whole.
- These sources do not cover the Ja'fari items. Do not label those with them.
- Permission does not replace review: `review` stays `null` until a named
  reviewer approves the item.

## Errors to report to them

Shown unchanged in the app until HadeethEnc corrects them and we re-import.

| Hadith | Published text | Looks like it should be |
| --- | --- | --- |
| 3518 | `أَنَّ رَسُولَ صَلَّى عَلَيْهِ وَسَلَّمَ` | the word `الله` is missing after `رَسُولَ` |
| 10948 | `فَتْلِكَ` | `فَتِلْكَ` |

- [ ] Reported to radman@islamhouse.com
