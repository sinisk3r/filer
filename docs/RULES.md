# Writing rules

Rules are in `~/.config/filer/rules.json`. Filer reads the file again on every run, so there is nothing to restart.

```json
{
  "duplicates": "~/Documents/Filed/Duplicates",
  "searchFolders": ["~/Documents/Filed"],
  "rules": [
    {
      "name": "Invoices",
      "watch": ["~/Downloads"],
      "ext": ["pdf", "jpg", "png"],
      "nameOrTextMatches": "tax\\s+invoice|receipt",
      "moveTo": "~/Documents/Filed/Invoices/{year}"
    }
  ]
}
```

- `duplicates`: where a file goes when an identical one is already in the rule's destination folder
- `searchFolders`: where **Find a document** looks, including subfolders

## Rule keys

| Key | Needed | Meaning |
|---|---|---|
| `name` | Recommended | Shown in the menu, preview and history |
| `watch` | Yes | Folders to look in. Top level only, not subfolders |
| `moveTo` | Yes | Destination, created if missing |
| `ext` | One of these four | Allowed file types, without the dot |
| `nameMatches` | One of these four | Pattern in the file name, without its extension |
| `textMatches` | One of these four | Pattern in the text inside the file |
| `nameOrTextMatches` | One of these four | Pattern in either. Can't be combined with the two above |
| `olderThanDays` | No | Days since the file was added to the folder |

`{year}` and `{month}` in `moveTo` come from the file's creation date.

## How matching works

1. Rules are tried from top to bottom, and the first match wins. Put specific rules above general ones. Insurance goes above invoices, for example, because policies often contain the words "tax invoice".
2. Every condition in a rule must be true.
3. If only the age is missing, the file waits. Rules further down can't take it.
4. A file that matches nothing stays where it is.

## Patterns

Patterns are regular expressions. Capital letters don't matter, and a pattern can match anywhere in the name or text. In JSON, write each backslash twice.

| You want | Pattern |
|---|---|
| Either word | `invoice\|receipt` |
| A whole word, so "bill" but not "billboard" | `(?<![a-z])bill(?![a-z])` |
| Words that may be split across lines | `tax\\s+invoice` |
| "pay slip", "pay-slip" or "payslip" | `pay[ _-]?slip` |
| Only at the start of the name | `^screenshot` |

The first row shows `\|` because of the table; type a plain `|`.

## What text can be read

| Files | Read |
|---|---|
| PDF | First 30 pages. For scans, the first 3 |
| Photos and images: png, jpg, jpeg, heic, tiff, webp | Yes, with text recognition |
| doc, docx, rtf, odt, txt, md, csv, html, json, xml | Yes |
| Spreadsheets, presentations, zip files | No, name only |
| Password-protected PDFs, files over 100 MB | No, name only |

A text rule with a common word catches too much. Prefer phrases that only that kind of document has, such as "sum insured".

## Test a change

```sh
filer check
filer preview
```

A misspelt key or bad pattern stops all filing until it is fixed.
