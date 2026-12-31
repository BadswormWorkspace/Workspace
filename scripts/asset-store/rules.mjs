// Which files are assets, and what the owner's rule of #230 does with each.
// The first rule that matches a path wins. The root .gitignore mirrors the
// `remove` rules; the tests check that it does.

export const ASSET_FILE = /\.(glb|gltf|blend|fbx|obj|mtl|wav|ogg|mp3|flac|png|jpe?g|webp|mp4|webm|mov|gif|svg|psd|kra|exr|hdr|tga|tif|bmp|ico|icns|ttf|otf|woff2?)$/i;

// Folders Git already ignores that the game still needs from the store.
export const EXTRA_DIRS = ['projects/scrap-arena/game/data/audio/library'];

export const RULES = [
  { cls: 'keep', reason: 'Workspace program image or font', pattern: /^(docs\/assets|docs\/images|public\/assets|public\/fonts|src-tauri\/icons)\/|^desktop\/[^/]+\.svg$/ },
  { cls: 'unclear', reason: 'art used by a program test', pattern: /^desktop\/service\/test\/fixtures\// },
  { cls: 'unclear', reason: 'image shipped with a third-party skill', pattern: /^\.(agents|claude)\/skills\// },
  { cls: 'unclear', reason: 'template sample card; the template check requires it', pattern: /^workspace\/2026-09-15_/ },
  { cls: 'unclear', reason: 'research picture, not a capture of this game', pattern: /^projects\/scrap-arena\/research\// },
  { cls: 'keep', reason: 'game capture', pattern: /(^|\/)evidence\/playtest-[^/]+\// },
  { cls: 'remove', reason: 'model', pattern: /\.(glb|gltf|blend|fbx|obj|mtl)$/i },
  { cls: 'remove', reason: 'sound', pattern: /\.(wav|ogg|mp3|flac)$/i },
  { cls: 'remove', reason: 'Blender render kept among the captures', pattern: /\/captures\/([^/]*-l[123]-[^/]*|[^/]*-model-[^/]*|[^/]*-silhouettes?[-.][^/]*|[^/]*-sketches-[^/]*|(m04|r03|r07)-(before|after)-[^/]*|t05-hull-[^/]*|m2-bases-[^/]*)$/ },
  { cls: 'keep', reason: 'game capture', pattern: /\/captures\// },
  { cls: 'remove', reason: 'art source or reference', pattern: /^projects\/scrap-arena\/(art|import)\// },
  { cls: 'remove', reason: 'rendered art sheet', pattern: /^projects\/scrap-arena\/evidence\/(variants[^/]*|rubble|faction-boards)\// },
  { cls: 'remove', reason: 'art on a Workspace card', pattern: /^workspace\/[^/]+\/(media|references|candidates|gallery|carriage-bench|suspension-bench)\// },
];

export function classify(path) {
  const rule = RULES.find(({ pattern }) => pattern.test(path));
  return rule ? { cls: rule.cls, reason: rule.reason } : { cls: 'unclear', reason: 'no rule covers it' };
}
