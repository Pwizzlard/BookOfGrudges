# Book of Grudges

A dwarven Book of Grudges for WoW Forever. Write down every wrong done to you and your guild, mark how deep the grudge runs, and strike it out in red ink once it is settled. Share the book with your guild through a secret key, and the addon reminds you of every grudge whenever the offender shows up in chat, in a tooltip or in the group finder.

![The closed Book of Grudges](screenshots/cover.jpg)

## The book

Open it with `/bog`, the dwarf-face button on the minimap, or the Book of Grudges tab in your guild window. Click the cover to open the book and the clasp to close it again.

![The Grudges page with open and settled grudges](screenshots/grudges.jpg)

- **Grudges:** every grudge in the book, sorted by severity (5 down to 1), then by name. Search by name, writer or what they did; sort by severity, name, newest or writer; show all, open, settled, claimed or legendary grudges. Settled grudges move to their own section under the open ones.
- **Write a Grudge:** name the one who wronged you, pick a severity from 1 to 5, and write what they did. Right-click a player (their portrait or their name in chat) and pick **Add Grudge** to start one with their name filled in, or type `/bog add Firstname Lastname`.
- **Legendary Grudges:** tick Legendary when you write one and it ranks above every severity 5 grudge and gets a whole page of its own, two to a spread.

![A legendary grudge and a settled one](screenshots/legendary.jpg)

## Settling a grudge

1. Whoever settles a grudge opens it and presses **Claim**.
2. Any other member of the book then presses **Strike Out**. The grudge is struck through in red ink and the claimer gets the credit.
3. The **Grudge Settlers** page ranks everyone by grudges settled and lists the claims waiting to be struck out.

The settler or the book's keeper can restore a struck grudge; only the keeper can erase one.

![The Grudge Settlers page](screenshots/settlers.jpg)

## Sharing the book with your guild

Every character starts with a book of its own, and you are its keeper. Open **Book Keeping**, show the secret key and give it to the guildmates you trust; they paste it under **Join a Book**. Anyone holding the key can read the book and write in it, and only the keeper can rename it. Members who were offline catch up the next time they log in while another member is online.

Joining a different book leaves your current one. It stays saved under its key, so entering that key again brings it back.

![The Book Keeping page](screenshots/keeping.jpg)

## Grudged

Open grudges follow the offender around as `Grudged - <writer> - <severity>`, or `Legendary`:

- in front of their messages in your chat windows and in the Guild & Communities chat,
- in their tooltip, with the start of the grudge,
- next to their name in the guild member list,
- on their group in the group finder (ForeverLFG's list too).

![Grudged tags in chat and on a player](screenshots/chat.jpg)

Names are matched in full, first name and surname, so a grudge against one Bob never tags another.

## Commands

- `/bog` or `/bookofgrudges` opens or closes the book.
- `/bog add Firstname Lastname` starts a new grudge against that player.

## Install

Use [Forever Addon Manager](https://github.com/Pwizzlard/FAM-releases), or unzip the latest [release](https://github.com/Pwizzlard/BookOfGrudges/releases) into `World of Warcraft\_forever_\Interface\AddOns`, so you get `Interface\AddOns\BookOfGrudges\BookOfGrudges.toc`.

The images above show the addon's pages filled with made-up grudges.

## Develop

- `python test_bookofgrudges.py` runs the self-check (needs `pip install lupa`).
- `python make_art.py` rebuilds the textures in `Media` from `art/` (needs Pillow and numpy).
- `python release.py "notes"` packages the version in the TOC and publishes a GitHub release.

Inspired by the Book of Grudges in Total War: Warhammer III. The book's cover and pages are original artwork made for this addon (`art/`), cut into textures by `make_art.py`; the small ornaments are drawn by the same script. The dwarven lettering is [Norse](https://www.1001fonts.com/norse-font.html) Bold by Joël Carrouché, a freeware font (his licence is in `Media/Norse-License.txt`).
