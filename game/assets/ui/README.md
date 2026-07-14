# Cloud Shifters UI Art

`cadin_portrait_canonical.png` is an original HUD portrait generated for this
remake with the built-in OpenAI image generation tool. The authoritative input
reference was Cadin's character sheet from the local Cloud Shifters encyclopedia.
The production prompt preserved his dark spiked hair, warm brown complexion,
cream-and-navy clothing, weathered leather harness, green-stone medallion, and
earned shoulder badges while shifting the render toward a cinematic action-game
tone. The square source was resized to 512 pixels and given a circular alpha mask
for the in-game medallion.

`cadin_portrait.svg` and `cadin_portrait_v2.png` are retained visual-development
iterations. The runtime uses only `cadin_portrait_canonical.png`.

The `input/` folder contains compact vector prompt art for Xbox face, menu,
bumper, and stick-click buttons. The HUD loads these assets inline so controller prompts retain
the familiar green A, red B, blue X, and yellow Y color coding at every resolution.
