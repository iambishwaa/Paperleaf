# Reading and texture checks

From the Paperleaf directory, compile the comparison tool with the same drawing code as the app.

```sh
swiftc -O Surface.swift calibration/main.swift -o /tmp/paperleaf-sheet
/tmp/paperleaf-sheet /tmp/pulp.png 0 1 0 11 24 35
/tmp/paperleaf-sheet /tmp/pulp-retina.png 0 2 0 24
```

Arguments are output file, material index (0–8), backing scale (1 or 2), then one or more percentages. Inspect at native size with the live overlay paused to avoid applying it twice. The sheets include small code punctuation, dim comments, body text, secondary labels, black areas and a landscape.

The main test suite also checks local differences between adjacent pixels on flat fields. These are rendering checks, not measurements of human comfort.
