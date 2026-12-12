# Manual release validation checklist / 发布前人工测试

Status: pending GUI testing. Test both editions in Fiji and record version, OS, results, screenshots and any failures.

| Test | Expected outcome |
|---|---|
| Original grayscale TIFF | Original pixel data unchanged; processed copy created |
| Dark bands / light bands | Positive corrected band signals in appropriate mode |
| One and multiple lanes | Correct proposal count and editable named pairs |
| Adjust lane and band, click Update | Final coordinate columns match saved rectangles |
| Delete internal marker L_ only, B_ only, or both | Marker omitted; remaining indices and BCA alignment unchanged |
| Delete all pairs | Validation message, no new result rows |
| Overlap lanes or put green outside blue | Validation message; saved edits preserved |
| Reopen second image | Parameter fields editable; old ROI clearing requires consent |
| Append / replace | Correct number of rows; no unexpected removal of saved results |
| Known synthetic fractions | Compare to reference integrals with identical preprocessing |
| Saturation / weak bands | Manually flag; no automatic saturation detector |
| Chinese UTF-8 | Dialogs readable and CSV opens correctly |

For reference math, a corrected lane integral of 1000 and target integral of 300 should yield 30%. With 5 mg/mL total protein, estimated target is 1.5 mg/mL; 500 uL at 0.2 mg/mL requires 66.6667 uL. These are arithmetic checks, not image-based benchmark results.
