# Scrap Arena in Unreal: references for the first scene's place, light and materials

Issue #485, linked to #380. Level and encounter designer (rex), 2027-01-02.
**A list, not a choice and not a plan. Nothing was downloaded, run or rendered.**
Where things stand stays as in [the yard plan](unreal-first-scene-yard.md).

## The place

The Badlands of [the scene](unreal-first-scene.md), one of the wild lands of the
[Art Bible](art-bible.md#environments): ruins of a human industry, belonging to
nobody, with asphalt, rust and dust. Whatever the light, **the ground stays
darker and duller than the machines** (Art Bible) and **far from red**, because
the red turret is seen against it (yard plan).

## The light: the choice is open

[The scene](unreal-first-scene.md#not-known-yet) leaves open a grey morning or
full sun. The Art Bible writes a third for these places, a low sun.

| | Grey morning | Full sun | Low sun |
|---|---|---|---|
| Who wrote it | [trailer direction](trailer-direction.md): "Grey morning, mist, wet green" | astra's first look in the [plan of the move](https://github.com/BadswormWorkspace/Workspace/pull/430): "in full sun and in shade", and further on "Low sun and haze come later" | [Art Bible](art-bible.md#environments), ruins and motorways: "A low sun" |
| What is seen | even sky, soft shadows, ground a little wet | hard, short shadows, strong light and shade | long shadows, warm side on things, cool shade |
| Real light, as a starting point | overcast day about 1,000 lux, about 6,500 K | direct sunlight 32,000 to 100,000 lux; daylight from above about 5,500 to 6,000 K | sunrise or sunset: about 400 lux on a clear day, about 1,850 K; a little later it is brighter and less red |
| Skies to try | [Kloofendal Misty Morning][sky-misty], [Overcast Soil][sky-soil], [Kloofendal Overcast][sky-overcast] | [Autumn Field][sky-autumn], [Qwantani][sky-qwantani], [Syferfontein 18d Clear][sky-syfer] | [Industrial Sunset][sky-industrial], [Kloppenheim 06][sky-klop], [Wasteland Clouds][sky-waste] |

The light figures come from Wikipedia ([lux][lux], [colour temperature][cct]).
They are figures of the real world: what the player sees depends on the camera's
exposure, not tried.

**rex would try the grey morning first, with little mist.** The ring under the
turret is small and low, and soft light does not leave it in a hard shadow. Mist
is the risk: the Art Bible notes that in mist colour is not enough to tell the
factions apart.

The skies are "pure sky" versions: sky only, so the ground stays ours.

## What is seen, piece by piece

All surfaces in this table are on Poly Haven. "Tile" is the side of the real
square that one copy of the texture covers.

| In the yard | What it should look like | Surfaces to try (tile) |
|---|---|---|
| Ground | an old road breaking up into earth | [Asphalt 02][asphalt] (3 m), [Brown Mud Dry][mud] (1.3 m) |
| Gateway and row of pillars | old grey concrete, chipped | [Concrete Layers 02][conc] (2 m), [Cracked Concrete Wall][crack] (1 m, beige) |
| Brick wall, right | old and sooty, brownish rather than bright red | [Red Brick 03][brick] (1 m), [Brick Wall 006][brick6] (3 m) |
| Building, far and left | concrete and brick, some rusted sheet | as above, and [Rusty Metal Sheet][sheet] (2 m, blue-grey with rust) |
| Outer walls | plain grey concrete: the far one stands behind the tank | [Concrete Layers 02][conc] |
| Foot of the walls | rubble, only against the walls: none near the tank | [Rubble][rubble] (2 m), [Concrete Debris][debris] (2 m, with brick chips) |

- **Orange rust next to an ochre tank** would blur the two: that is why the sheet
  above is the blue-grey one, and rust stays in streaks.
- **Left out for their colour:** reddish gravel such as [Sandy Gravel 02][gravel].
- [ambientCG](https://ambientcg.com/) is a second source of surfaces under the
  same licence, if one of these does not serve.

## Real places to look at

Photos on Wikimedia Commons, to look at for shapes and wear. **Linked only:** not
textures, and nothing of them goes into the game. Chosen from titles and
descriptions; **the pictures themselves were not looked at.** None is a place
destroyed in a war.

| For | Photo | Author | Licence |
|---|---|---|---|
| a road nobody uses | [Abandoned PA Turnpike, westbound][ph-west] | Dough4872 | CC BY-SA 4.0 |
| the same, seen along it | [Abandoned PA Turnpike from Little Egypt Road][ph-egypt] | Mr. Matté | CC BY-SA 3.0 |
| broken asphalt | [Cracked highway, Route 61 near Centralia][ph-road] | James St. John | CC BY 2.0 |
| the large ruined building | [Abandoned Packard factory, Detroit][ph-packard] | Albert duce | CC BY-SA 3.0 |
| concrete and brick close up | [Dilapidated Packard Plant][ph-lund] | Ken Lund | CC BY-SA 2.0 |

## Sources and licences

| Source | Licence | In practice | Read |
|---|---|---|---|
| Poly Haven, skies and surfaces | [CC0][ph-lic] | any use, no credit asked | 2027-01-02 |
| ambientCG | [CC0][acg-lic] | any use, no credit asked | 2027-01-02 |
| Wikimedia Commons photos | per file, above | any reuse needs the credit; BY-SA also shares alike | 2027-01-02, from each file's data |
| Fab, Junkyard (ruins and scrap) | Fab Standard | see [fab-packs.md](fab-packs.md): never in this repository; not known to be claimed | 2027-01-01, there |

Taking a file is a later step, with its own yes. It would go to the asset store,
never to GitHub, with its source recorded in
[asset-provenance.md](asset-provenance.md).

## Not checked

- How any of these looks, in Unreal or elsewhere.
- What they cost in memory and frames, on the PC or the laptop.
- Whether the machines still stand out against them.
- Texture coordinates: read later, the kit's pieces carry none
  ([the yard's things](unreal-first-scene-props.md#about-the-kits-files)), so a
  texture would have to be laid by world position.

[sky-misty]: https://polyhaven.com/a/kloofendal_misty_morning_puresky
[sky-soil]: https://polyhaven.com/a/overcast_soil_puresky
[sky-overcast]: https://polyhaven.com/a/kloofendal_overcast_puresky
[sky-autumn]: https://polyhaven.com/a/autumn_field_puresky
[sky-qwantani]: https://polyhaven.com/a/qwantani_puresky
[sky-syfer]: https://polyhaven.com/a/syferfontein_18d_clear_puresky
[sky-industrial]: https://polyhaven.com/a/industrial_sunset_puresky
[sky-klop]: https://polyhaven.com/a/kloppenheim_06_puresky
[sky-waste]: https://polyhaven.com/a/wasteland_clouds_puresky
[asphalt]: https://polyhaven.com/a/asphalt_02
[mud]: https://polyhaven.com/a/brown_mud_dry
[conc]: https://polyhaven.com/a/concrete_layers_02
[crack]: https://polyhaven.com/a/cracked_concrete_wall
[brick]: https://polyhaven.com/a/red_brick_03
[brick6]: https://polyhaven.com/a/brick_wall_006
[sheet]: https://polyhaven.com/a/rusty_metal_sheet
[rubble]: https://polyhaven.com/a/rubble
[debris]: https://polyhaven.com/a/concrete_debris
[gravel]: https://polyhaven.com/a/sandy_gravel_02
[ph-lic]: https://polyhaven.com/license
[acg-lic]: https://docs.ambientcg.com/license/
[lux]: https://en.wikipedia.org/wiki/Lux
[cct]: https://en.wikipedia.org/wiki/Color_temperature
[ph-west]: https://commons.wikimedia.org/wiki/File:Abandoned_PA_TPK_WB_between_Rays_Hill_Tunnel_and_Breezewood.jpeg
[ph-egypt]: https://commons.wikimedia.org/wiki/File:Abandoned_PA_Turnpike_-_Little_Egypt_Road_east_2019.jpg
[ph-road]: https://commons.wikimedia.org/wiki/File:Cracked_highway_from_subsurface_coal_fire_%28Route_61,_near_Centralia,_Pennsylvania,_USA%29_1_%288280903253%29.jpg
[ph-packard]: https://commons.wikimedia.org/wiki/File:Abandoned_Packard_Automobile_Factory_Detroit_200.jpg
[ph-lund]: https://commons.wikimedia.org/wiki/File:Dilapidated_Packard_Plant,_Detroit,_Michigan_%2821124495504%29.jpg
