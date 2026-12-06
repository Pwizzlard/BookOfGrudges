# Book of Grudges

A Dawi Book of Grudges for WoW Forever: a leather-bound book where you and your guild write down every wrong done to you, until the keeper strikes it out in red ink.

- **Grudges:** a searchable list sorted by severity (5 to 1), then name. Sort by name, newest or writer, and show all, open, settled, claimed or legendary grudges. Settled grudges sit in their own section under the open ones.
- **Legendary Grudges:** tick Legendary when you write one and it gets a whole page, two to a spread, with page turning.
- **Grudge Settlers:** who settled the most grudges, and the claims waiting to be struck out.
- **Book Keeping:** your book's secret key, joining another book, or starting a new one.

Anyone with the key can write grudges. Whoever settles one claims it; any other member then strikes it out in red ink, crediting the claimer. The settler or the keeper (whoever started the book) can restore a grudge; only the keeper can erase one.

## Sharing with your guild

Each character starts with its own book. Open **Book Keeping**, show the key and give it to guildmates. They paste it under **Join a Book**. Only people holding the key can read the book. Members who were offline catch up the next time they log in with another member online. Only the book's creator (its keeper) can rename it.

Joining another book leaves yours. It stays saved under its key, so entering that key again brings it back.

## Grudged

Open grudges show up where you meet the offender, as `Grudged - <writer> - <severity>`:

- in front of their chat messages,
- in their tooltip, with the start of the grudge,
- on their group in the Group Finder list (ForeverLFG's browse list too).

Right-click a player (portrait or chat name) and pick **Add Grudge**, or type `/bog add Name`. `/bog` or the dwarf-face minimap button opens the book (drag the button to move it around the minimap).

## Install

Use [Forever Addon Manager](https://github.com/Pwizzlard/FAM-releases), or unzip the latest [release](https://github.com/Pwizzlard/BookOfGrudges/releases) into `World of Warcraft\_forever_\Interface\AddOns`, so you get `Interface\AddOns\BookOfGrudges\BookOfGrudges.toc`.

## Develop

- `python test_bookofgrudges.py` runs the self-check (needs `pip install lupa`).
- `python make_art.py` rebuilds the textures in `Media` from `art/` (needs Pillow and numpy).
- `python release.py "notes"` packages the version in the TOC and publishes a GitHub release.

Inspired by the Book of Grudges in Total War: Warhammer III. The book's cover and pages are original artwork made for this addon (`art/`), cut into textures by `make_art.py`; the small ornaments are drawn by the same script. The dwarven lettering is [Norse](https://www.1001fonts.com/norse-font.html) Bold by Joël Carrouché, a freeware font (his licence is in `Media/Norse-License.txt`).
