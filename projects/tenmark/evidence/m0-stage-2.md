# M0 stage 2: candidate symbols and recordings (evidence)

**Status (2026-12-26):** the candidate list and the deflect form are approved
by the owner (section 3). Recording has not started: it waits for stage 1 to
be accepted. The recording protocol, the dataset index and the tracking test
are still to do.

Commands run from the repository root.

## 1. The proposal

The list is in the Workspace tab **Symbol candidates**
(`workspace/2026-12-25_ninjutsu-game-ee349b0e/symbol-candidates.md`). Its
drawings come from `projects/tenmark/design/make_symbol_sheets.py`.

While drawing the sheets the agent dropped three of its own first ideas before
showing the list to the owner:

- **Gate** and **Cross** used open palms, the deflect shape. A first hand
  raised fast and open would have triggered a deflect.
- **Twin Fork** repeated a one-hand seal. The keyboard hand comes up later, so
  the first hand would have confirmed Fork on its own.
- **Cross** also overlapped the palms, which hides fingers.

```text
$ python -I projects/tenmark/design/make_symbol_sheets.py
workspace\2026-12-25_ninjutsu-game-ee349b0e\candidates\one-hand-seals.svg 12622 bytes
workspace\2026-12-25_ninjutsu-game-ee349b0e\candidates\reserved-poses.svg 5003 bytes
workspace\2026-12-25_ninjutsu-game-ee349b0e\candidates\runes.svg 5830 bytes
workspace\2026-12-25_ninjutsu-game-ee349b0e\candidates\two-hand-seals.svg 11086 bytes
```

## 2. Workspace checks

The first preview run failed on the new tab: the images were wrapped in
Markdown links, but the viewer already makes every image a link, so the page
nested one link in another.

```text
$ npm run test:preview
AssertionError [ERR_ASSERTION]: Expected values to be strictly deep-equal:
...
    '<%s> cannot contain a nested %s.\n' +
      'See this log for the ancestor stack trace. a <a>'
```

After removing the outer links, and again after recording the owner's
approval:

```text
$ node scripts/check-template.mjs
Template passed: 2 personal cards, no samples, 0 images, 0 videos, 20 shared skills, empty connections and account placeholders.
$ npm run test:preview
Browser preview passed: 2 Workspace cards plus one fixture, 8 steps and failed-module recovery.
```

The two `Failed to fetch dynamically imported module` console lines in that
run come from the test's deliberate failed-module recovery step.

The tab was opened in the browser preview at three widths. For each width the
check recorded: document scroll width and client width, each table's scroll
width, client width and overflow, the displayed width of each image, and the
lightbox controls.

```text
{"width":1280,"docScroll":1280,"docClient":1280,"tables":[[792,792,"auto"],[792,792,"auto"],[792,792,"auto"],[792,792,"auto"]],"sizes":[[648,648],[648,411],[648,601],[648,411]],"buttons":"100%|Open original|Download|Close","closed":true,"errors":[]}
{"width":390,"docScroll":390,"docClient":390,"tables":[[350,350,"auto"],[350,350,"auto"],[350,350,"auto"],[350,350,"auto"]],"sizes":[350,350,350,350],"closeBox":{"x":212.109375,"y":64,"width":56.59375,"height":40},"errors":[]}
{"width":768,"docScroll":768,"docClient":768,"tables":[[691,691,"auto"],[691,691,"auto"],[691,691,"auto"],[691,691,"auto"]],"sizes":[648,411,601,411],"closeBox":{"x":680.40625,"y":27,"width":56.59375,"height":31},"errors":[]}
```

The 390 and 768 runs had the preview's sidebar closed. With the sidebar open,
which is the browser preview's default for a new browser, the sidebar fills
most of a 390 px screen and squeezes the document to 50 px. That comes from
the app's layout, not from this tab.

## 3. Owner's approval

On 2026-12-26 the owner answered the agent's two questions: whether the list
is approved as it is, and whether deflect is the open palm raised fast
(recommended) or a sideways sweep of the open hand.

> 1.si 2.palmo, la spazzata la teniamo per altro

- The candidate list is approved as proposed.
- Deflect is an open palm to the camera, raised fast into view.
- The sideways sweep of the open hand is kept for another use, still to be
  decided, so no candidate uses it.

## 4. Still to do

- Stage 1 acceptance, after the raise measurement in room light.
- The recording protocol, the recordings, the dataset index and the tracking
  test on every candidate.
