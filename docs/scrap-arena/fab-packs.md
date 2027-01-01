# Six free Fab packs: which ones serve Scrap Arena

Issue #385, 2027-01-01, by astra, with silas for the licence and the technical
side. **A recommendation: nothing has been acquired or downloaded.** Only the
owner acquires, and claiming a pack accepts its licence.

Prices, formats and dates were read on each listing on 2027-01-01 and can change.
"Not stated" means the listing does not say it. Some facts are not in the text of
the page: [where each one is](#where-each-fact-is).

## In short

| Pack | For the game (Godot) | For the Unreal laboratory (#370) | Advice |
| --- | --- | --- | --- |
| [Junkyard][junk] | **Yes**, shapes only | Yes | **Claim.** The only one ready for both |
| [Sandstorm FX][sand] | No | Yes, weather | **Claim before 12 January**, 15:59 CET |
| [Factory Environment Collection][factory] | Possible, after an export from Unreal | Yes, fortress city | Claim when the laboratory needs a place; no deadline |
| [Forest Strip][forest] | No | Only if the laboratory gets a wood | Optional; same deadline. Read [AI](#packs-marked-no-for-ai) first |
| [Sci-Fi Modular Outpost, free pack][outpost] | No | Little | Leave. It is not our Martian outpost |
| [Soul: City][soul] | **Not allowed** by its page | Allowed, but wrong mood | Leave |

**No pack fits the Martian outpost.** That setting stays ours to design.

## Two limits that come before taste

**The look.** The Art Bible asks for flat colour and no photographic texture
([How it is drawn](art-bible.md#how-it-is-drawn)). All six are realistic packs.
In the game they can give shapes, repainted in our flat colours, and never their
textures as they are. In the laboratory, a realistic scene beside flat machines
would make Unreal look better for the wrong reason: the comparison needs the same
assets in both engines, as its design says.

**The format.** Only Junkyard comes as FBX. The others are Unreal assets: meshes
and textures can be exported from the Unreal editor, while materials are redone
and Blueprints, Niagara effects and PCG tools stay behind.

## Pack by pack

| Pack | Setting | Licence for Godot | Format | Size | Price and deadline |
| --- | --- | --- | --- | --- | --- |
| Junkyard, Quixel Megascans | Wild lands: ruins and scrap | Yes | FBX and JPG, for use in Godot too, says the description; Unreal files for 5.4 to 5.9 (the description still says 5.4 to 5.6) | FBX archives: low 59 MB, mid 292 MB, high 1.1 GB, raw 9.6 GB. Textures 1K to 8K | Free, no deadline shown |
| Sandstorm FX, VFX4GAME | Wild lands, and a storm behind any setting | Yes, but the effects need Unreal | Unreal 5.0 to 5.9, Niagara | Download not stated; 38 Niagara systems, 4K textures | Free until 12 January, 15:59 CET; list price EUR 37.93 |
| Factory Environment Collection, Denys Rutkovskyi | Fortress city: workshop and interiors | Yes, after an export | Unreal 4.20 to 5.6, a complete project | Download not stated; 854 meshes, 706 textures, mostly 2K | Free, no deadline shown |
| Forest Strip, EzBiomes | Wild lands: woods | Yes, but the generator needs Unreal | Unreal 5.6 to 5.8 with the PCG plugin, a complete project | Not stated | Free until 12 January, 15:59 CET; list price EUR 18.96 |
| Sci-Fi Modular Outpost, free pack, Astra Nova | Human camp in the wild lands | Yes, after an export | Unreal 5.8 only, uses Nanite | Not stated | Free, no deadline shown |
| Soul: City, Epic Games | Closest to the houses of a fortress city | **No**: "UE-Only Content - Licensed for Use Only with Unreal Engine-based Products" | Unreal 4.19 to 5.9 | Download not stated; 419 meshes, 198 textures up to 2K, no LODs | Free, no deadline shown |

List prices are the Personal tier, before VAT, as the page gives them. Both tiers
give the same rights. Personal is for buyers under USD 100,000 of gross revenue
from commercial activity in the last twelve months.

Triangle counts are not stated on any page, so the cost in the game is unknown.
For Junkyard, silas suggests 1K or 2K textures and a look at the LODs for the
GTX 1650 Ti; with flat colour we would use no texture at all.

## Why, from the art side

- **Junkyard.** Heaps of tyres, drums, sheet metal, a lean-to: the ground the
  Scavengers live on, and plain shapes that survive flat colour. The heaps must
  stay darker and duller than the machines, or a scrap robot disappears in them.
- **Sandstorm FX.** A wall of dust belongs to today's sunset. Stacked
  transparent clouds are costly on the laptop, so even redone by hand it would
  be for the laboratory and for rendered images.
- **Factory.** Large halls, cranes, control rooms, straight lines: the layered
  workshop of a fortress city. Its yellow is everywhere and would fight with the
  amber lamps, so the colour must change. It carries signs of invented companies,
  to be removed.
- **Forest Strip.** A sunny, green wood, in leaf and well kept. Our woods are
  dark green and wet brown, with ruins in them.
- **Sci-Fi Modular Outpost.** Worn containers with ribs, stairs and platforms:
  human work, built on the spot. Our Martians set down a few smooth volumes on
  legs. It would say the wrong faction.
- **Soul: City.** Rain, neon and crowded alleys: a mood we do not have.

## Licence, in practice

- All six are sold under the Fab Standard License. Its summary says that use "is
  not limited to Unreal Engine". Soul: City carries its own stricter line, and we
  follow that line.
- **Never in this repository**, which is public: the licence forbids handing the
  assets on by themselves. They would live in the asset store only.
- silas read in the full licence that a player must not be able to take the
  content out of a published game. A Godot export is easy to unpack, so this must
  be solved before a release that holds any of them.
- Rendered images and video may be published.

### Packs marked No for AI

Forest Strip, Sci-Fi Modular Outpost and Soul: City say "Allows usage with AI:
No". Epic's staff [wrote on the forum][noai] that the licence forbids their use in
datasets, in developing generative AI and as training input. Whether an assistant
such as ours may open and edit those files has [no answer from Epic][assistant].
Until it has one, we keep those three away from our agents and from the image and
video models. That is a caution of ours, not a reading of the law.

## What was not checked

- Download sizes and triangle counts where the table says so.
- How any pack looks or runs in Godot: nothing was opened.
- The full licence was read by silas; astra read its official summary and the
  page on tiers.

## Where each fact is

The text of a listing leaves out the deadline, the Unreal versions of the files
and the note on Soul: City. They are in the data that the same page loads:

- **Deadline.** Fab's [limited-time page][free] lists Sandstorm FX and Forest
  Strip "until January 12 at 9:59 AM ET", which is 15:59 in Italy. The year is in
  the HTML source of each listing page, in the script block
  `js-json-data-prefetched-data`, under `/i/listings/<id>`, then
  `startingPrice.discountEndDate`: `2027-01-12T14:59:00Z`. The prices are beside it.
- **Unreal versions:** `versions[].engineVersions` at
  `https://www.fab.com/i/listings/<id>/asset-formats/unreal-engine`, where `<id>`
  is the last part of the listing's address. They say for which versions a file is
  offered, not that it was tried there.
- **Soul: City, Unreal only:** `techDetails.threeDModel.additionalInformation` in
  [its Unreal format data][souldata]. In a browser it is under the technical
  details of the 3D model. The licence field of the page does not repeat it.
- **Junkyard's archives:** `files[].name` and `files[].size` in
  [its FBX format data][junkdata], a different address from the Unreal one. The
  archives are `.zip` files.

A copy of these fields, dated 2027-01-01 11:41 CET, is kept out of the
repository by astra.

## Sources

The six listings linked above; the [Fab licence][eula]; [licences and pricing in
Fab][tiers]; the two forum threads.

[junk]: https://www.fab.com/listings/a984aac1-d20f-4232-8ce8-212e1695aaf6
[sand]: https://www.fab.com/listings/707760fe-c844-477b-8463-bab6230d9bd8
[factory]: https://www.fab.com/listings/2ee66462-8c2b-4303-892c-83f7fc0d9b3e
[forest]: https://www.fab.com/listings/473b11b3-12c7-463e-8627-c37c8b4a68aa
[outpost]: https://www.fab.com/listings/91fba78b-82b7-4096-a537-74d322171c40
[soul]: https://www.fab.com/listings/dd77fee6-0ad2-41ce-b32c-09300c24c9f3
[souldata]: https://www.fab.com/i/listings/dd77fee6-0ad2-41ce-b32c-09300c24c9f3/asset-formats/unreal-engine
[junkdata]: https://www.fab.com/i/listings/a984aac1-d20f-4232-8ce8-212e1695aaf6/asset-formats/fbx
[free]: https://www.fab.com/limited-time-free
[eula]: https://www.fab.com/eula
[tiers]: https://dev.epicgames.com/documentation/fab/licenses-and-pricing-in-fab?lang=en-US
[noai]: https://forums.unrealengine.com/t/noai-content-inputs-or-training-inputs/2838630
[assistant]: https://forums.unrealengine.com/t/allows-usage-with-ai-no-does-it-cover-ai-assisted-editing-or-only-training/2887459
