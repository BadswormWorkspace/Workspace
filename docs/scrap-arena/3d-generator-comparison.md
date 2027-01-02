# Meshy, Tripo and Rodin on paper

Comparison for [issue #462](https://github.com/BadswormWorkspace/Workspace/issues/462),
from public pages read on 2027-01-01. Nothing was tried: no account, no
payment, no upload. Prices and terms change; read the linked page again before
acting. This is not legal advice.

**What could be read.** Meshy's and Hyper3D's own pages were read. Tripo's
site refuses automated reading, so its column rests on search-engine excerpts
of its pages, which disagree with each other. Treat every Tripo cell as **not
verified**.

## At a glance

| | Meshy | Rodin (Hyper3D, by Deemos) | Tripo (not verified) |
|---|---|---|---|
| Free plan | 100 credits a month, no card; 10 downloads a month, Meshy 6 Lite models only | Previews; export from legacy models only | Monthly credits; older model version |
| First paid plan | Pro, €19 a month | Creator, $30 a month ($24 billed yearly) | About $20 a month, from third parties |
| Outputs, free plan | Meshy owns them and licenses them to you under CC BY 4.0: commercial use with credit to Meshy | Narrower than paid; exact scope not stated | Conflicting: non-commercial, CC BY 4.0, or kept by Tripo |
| Outputs, paid plan | You own them | You own them, as far as the law allows | Rights you lawfully hold stay yours |
| Your inputs and outputs used for training | **Yes** for every non-Enterprise plan; opt out by writing to support | **No**, unless you join the Agentic Mode Beta | Terms excerpt: not for paid users; free users' may be used in anonymised form |
| Export formats | GLB, FBX, OBJ, BLEND, STL, 3MF, USDZ | Only GLB seen in an example | USD, FBX, OBJ, STL, GLB, 3MF |
| API | Pro or higher | Business or higher ($120 a month) | Not read |

## Meshy

- Plans: Free, Pro €19, Premium €38, Ultra €95 a month; Studio about €67 for a
  team. Payments are generally not refunded and subscriptions renew until
  cancelled ([pricing](https://www.meshy.ai/pricing),
  [terms](https://www.meshy.ai/terms-of-use)).
- Through the API, a textured model from an image or a text costs 30 credits
  with Meshy 7.5 or 7.1 ([API pricing](https://docs.meshy.ai/en/api/pricing)).
  The cost of one generation in the web app was not found.
- Training: the terms (2.9, dated 2027-01-01) let Meshy use inputs and outputs
  of non-Enterprise customers to train and improve its services; the opt-out is
  an email to support.
- Outputs may carry watermarks or metadata that the terms forbid removing.
- Retention: API outputs are deleted after three days; web-app storage may be
  capped. The [privacy policy](https://www.meshy.ai/privacy-policy) gives no
  fixed period for account data, answers deletion requests within 30 days and
  allows processing anywhere in the world.
- Formats: [documentation](https://docs.meshy.ai/) and the pricing FAQ.

## Rodin

- Plans: Free, Creator $30, Business $120 a month, Enterprise. You can preview
  a result before spending credits; subscription credits do not roll over
  ([pricing](https://hyper3d.ai/pricing),
  [fulfilment policy](https://hyper3d.ai/legal/fulfillment)).
- Ownership and training: [terms](https://hyper3d.ai/legal/terms) and
  [privacy policy](https://hyper3d.ai/legal/privacy), both dated 2026-12-31.
  Content you publish to its gallery may be kept by others who saw it. The
  terms do not promise that an output can be copyrighted or that no one else
  gets a similar one.
- Retention: web content is kept until you delete it or close the account; API
  inputs and outputs for seven days
  ([API retention](https://docs.hyper3d.ai/en/legal/data-retention-policy)).
  Data is stored in the United States.
- Formats: the pages read list no set of formats
  ([results](https://docs.hyper3d.ai/en/api-specification/download-results)).

## Tripo

Pages to open in a browser before any decision:
[pricing](https://www.tripo3d.ai/pricing), [terms](https://www.tripo3d.ai/terms),
[privacy](https://www.tripo3d.ai/privacy). The excerpts used above come from the
terms page, a
[help page on commercial use](https://www.tripo3d.ai/help/privacy-policy/how-to-use-tripo-models-commercially)
and a
[fact sheet](https://www.tripo3d.ai/blog/tripo-fact-sheet-models-features-export-integrations).
The terms excerpt names another company than Tripo, so it may be an old or
wrong document.

## What a test would need

An account, created by the owner, on whichever service is chosen; a card only
for a paid plan. The test would follow the issue: one civil car body or one
neutral environment asset, not a reserved one, from a **text prompt**, so that
no project file leaves the studio. It would record geometry, textures, time and
cost. Outputs stay out of Git, and nothing goes into the game.

Limits of a free test: Meshy's free downloads are its Lite model and Rodin's
free export is from legacy models, so neither shows what the paid version
makes.

## Question for the owner

Should one test be run, and on which service?

1. **Meshy, free plan** (recommended if a test is wanted): no card, downloads
   work, licence stated. The result is CC BY 4.0 and may be used for training,
   so treat it as disposable.
2. **No test for now.** Decide when a real need for a generated asset exists.

Not recommended now: Rodin free (it does not export current models) and Tripo
(terms not verified).
