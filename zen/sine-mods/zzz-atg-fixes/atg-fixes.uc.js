// ==============================================================================
// ATG Fixes - Advanced Tab Groups compatibility shim for Zen 1.21+ / Firefox 145+
// ==============================================================================
//
// WHY THIS EXISTS
//
// Advanced Tab Groups gives each group a custom (gradient) color by:
//
//   1. group.color = "<groupId>"                                  (tabgroup setter)
//   2. :root.style["--tab-group-color-<groupId>"] = "<gradient>"  (the actual value)
//
// Step 1 makes Zen's own tabgroup.js write, on the group element:
//
//   --tab-group-color: var(--tab-group-<groupId>)
//
// Firefox renamed its group palette variables from `--tab-group-color-blue`
// to `--tab-group-blue`, but Advanced Tab Groups still publishes the values
// under the OLD name. The lookup therefore resolves to nothing, making
// `--tab-group-color` invalid-at-computed-value-time, which silently blanks
// every rule that depends on it - including the 2px left color line drawn by
// `.tab-group-container::after`.
//
// This shim mirrors every legacy `--tab-group-color-*` custom property that
// Advanced Tab Groups writes on :root over to the name Zen actually reads,
// so the whole chain resolves again. It never removes or rewrites anything.
// ==============================================================================

{
  const LEGACY_PREFIX = "--tab-group-color-";
  const CURRENT_PREFIX = "--tab-group-";

  // Names that belong to a single group element rather than the palette.
  const NON_PALETTE = new Set(["invert", "pale", "hover", "text", "text-invert"]);

  const root = document.documentElement;
  let writing = false;

  const mirrorGroupColors = () => {
    if (writing) {
      return;
    }

    const style = root.style;
    const pending = [];

    for (let index = 0; index < style.length; index++) {
      const legacyName = style.item(index);
      if (!legacyName.startsWith(LEGACY_PREFIX)) {
        continue;
      }

      const suffix = legacyName.slice(LEGACY_PREFIX.length);
      if (!suffix || NON_PALETTE.has(suffix)) {
        continue;
      }

      const currentName = CURRENT_PREFIX + suffix;
      const value = style.getPropertyValue(legacyName);
      if (!value || style.getPropertyValue(currentName) === value) {
        continue;
      }

      pending.push([currentName, value]);
    }

    if (!pending.length) {
      return;
    }

    writing = true;
    try {
      for (const [name, value] of pending) {
        style.setProperty(name, value);
      }
    } finally {
      writing = false;
    }
  };

  const observer = new MutationObserver(mirrorGroupColors);
  observer.observe(root, { attributes: true, attributeFilter: ["style"] });

  window.addEventListener("TabGroupUpdate", mirrorGroupColors, true);
  window.addEventListener("TabGroupCreate", mirrorGroupColors, true);

  mirrorGroupColors();

  if (typeof window.addUnloadListener === "function") {
    window.addUnloadListener(() => {
      observer.disconnect();
      window.removeEventListener("TabGroupUpdate", mirrorGroupColors, true);
      window.removeEventListener("TabGroupCreate", mirrorGroupColors, true);
    });
  }
}
