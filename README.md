# lead-list-dedupe

A Ruby command-line tool that normalises and de-duplicates a CSV lead list before it is imported into a CRM or a sequencer.
It cleans whitespace, lower-cases emails, reduces LinkedIn URLs to one canonical form, reduces websites to bare domains,
and then removes duplicates, **filling blank fields in the surviving row from the duplicates it removes**. Ruby standard library only (`csv`, `uri`).

```bash
bin/lead-list-dedupe examples/leads.csv --out clean.csv --dupes removed.csv
# input 5  kept 3  duplicates 2
# matched on: email="Email" linkedin="LinkedIn" domain="Website" name="First Name+Last Name"
```

Column names are detected case-insensitively (`email`, `work_email`; `linkedin`, `linkedin_url`; `domain`, `website`; `first_name` + `last_name` or `name`).

## How rows are matched

A row is a duplicate of an earlier row when **any one** of these keys matches, checked in this order:

1. normalised email
2. normalised LinkedIn profile or company URL (`https://www.linkedin.com/in/<slug>`: query string, trailing slash, country sub-domain and case are removed)
3. full name plus company domain

Name plus domain is a signal, not proof: two different people can share both, so look at `--dupes` (which lists the row each duplicate matched)
before you trust a large removal. This is also why the tool keeps the first row and reports, rather than deleting silently.

## Example (live run, 27 Nov 2026, `examples/leads.csv`)

| input row | what happened |
|---|---|
| 2 Jane Doe `Jane@Example.com` | kept; email lower-cased, domain reduced to `example.com` |
| 3 Jane Doe `jane@example.com` | removed, matched row 2 on email; its Title `VP Sales` fills the blank Title on row 2 |
| 4 Sam Roe (LinkedIn only) | kept |
| 5 Samuel Roe (same LinkedIn, plus an email) | removed, matched row 4 on LinkedIn URL; its email fills the blank on row 4 |
| 6 Kim Wu | kept |

## Why it matters

Duplicate records split activity history, double-send to the same person and inflate list counts.
OneGTMLab's glossary has the background on [deduplication](https://www.onegtmlab.dev/glossary/deduplication) and
[data hygiene](https://www.onegtmlab.dev/glossary/data-hygiene).
If the list came out of a sourcing API, the directory reviews eleven of them, with plans, rate limits and MCP support read from the vendors' own pages:
[Sourcing APIs](https://www.onegtmlab.dev/tool-directory/sourcing).

## Test

```bash
ruby test/test_dedupe.rb
```

## Licence

MIT. Made by [OneGTMLab](https://www.onegtmlab.dev), GTM engineering for B2B teams.
