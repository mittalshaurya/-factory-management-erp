# Quality digital-form inventory

**Source workbooks inspected:** `BOARD LINE(1).xlsx`, `GUM VISCOSITY FORMAT(1).xlsx`, `INSTRUMENT CALIBRATION RECORD(1).xlsx`, `JALI FORMAT(1).xlsx`, `PRINTING FORMAT(1).xlsx`.

The source forms are the operational reference. This inventory describes fields and should be checked against the physical form during implementation. It is not a database schema.

## 1. Board Line Inspection

**Header:** Date; Job Card No.; Inspector Name; Time; Shift (template pre-labelled DAY); Batch No.; Job Name.

**Parameters:** C/B flute temperature; pre-heating temperatures 1 and 2; hot-plate temperature; boiler pressures at boiler and fluting; board size (L × W × H); reel size; cutting size; flap size; C/B flute; board thickness; moisture; paper combination; pasting defects (visual); viscosity; sheet weight; GSM; BS.

Source template specifications include temperatures/pressures and moisture 8% (±2), plus the source-specific specification text. Five observation columns are provided. Remarks and Inspector/Incharge signature placeholders are printed; the signature placeholder does not introduce a routine second approval step.

## 2. Jali Inspection

**Header:** Date; Job Card No.; Shift (pre-labelled DAY); Time; Inspector Name; Job Name.

**Parameters:** required length/width/height; Jali thickness; board moisture; Jali weight; Jali BS; paper combination; proper creasing; delamination; bubbles; line out; board cutting; artwork.

The source includes ±3 mm dimensions, thickness ±1, moisture 8% (±2%) and “AS PER STD./REQ.” entries, with methods such as measuring tape, gauge meter, moisture meter, weight machine, BS machine and visual inspection. Five observation columns, remarks and Inspector/Incharge signature placeholders are present.

## 3. Printing & Folder Gluer Inspection

**Header:** Date; Job Card No.; Shift (pre-labelled DAY); Time; Inspector Name; Batch No.; Job Name.

**Parameters:** required length/width/height; printing thickness; board moisture; box weight; box BS; box colour; colour batch number; colour viscosity; glue viscosity; proper creasing; delamination; bubbles; line out; board cutting; artwork; miss print.

Source methods include measuring tape, gauge meter, moisture meter, weight machine, BS machine, visual and viscosity cup. The form has five observation columns, remarks and Inspector/Incharge signature placeholders. The printed serial number repeats for Glue Viscosity and Proper Creasing; internal field IDs must be unique.

## 4. Folder Gluer Inspection

A populated Folder Gluer form appears as Sheet2 in both Jali and Printing workbooks and should be treated as one logical form pending any confirmed process-specific differences.

**Header:** Date; Job Card No.; Shift; Time; Inspector Name; Batch No.; Job Name.

**Parameters:** separate required and observed length, width and height; printing thickness; board moisture; box weight; box BS; box colour; colour batch number; colour viscosity; proper creasing; delamination; bubbles; line out; board cutting; artwork; miss print. Five observation columns are present. Preserve required/observed dimensions as distinct rows/fields.

## 5. Glue Inspection

**Header:** Date; Prepared By; Auth. By.

**Time-series columns:** SR. No.; Starch; CASTIC (source spelling); BOREX (source spelling); Water; Time; Tank Viscosity; JEL POINT (source spelling); Tank Temperature; Corrugation Viscosity; Panel Temperature; Item Name; Production. The form has hourly rows from 9–10 AM through 8–9 PM.

Units are not consistently printed for formulation quantities, viscosity, gel point, temperatures and production. Keep the source-faithful print label; confirm the suspected spellings before normalising canonical labels. “Auth. By” is retained as attribution only unless Quality confirms a different operational meaning.

## 6. Instrument Calibration Register

**Fields:** SR. No.; Name of Instrument; Manufactured By; Location of Instrument; Certificate No.; Date of Calibration; Due Date of Calibration; Date of Review; Review By.

Sample list: Bursting Strength Tester, Cobb Tester, Template, Weighing Balance, Dial Thickness Gauge, Steel Scale, Infrared Thermometer, Steel Tape, Moisture Meter, Hot Oven, Ford Cup, RCT Strength Testing, Compression Strength Tester, Hot Plate and Glass Thermometer.

Repeated instrument names represent separate physical instruments and require unique system IDs. Source serial numbers repeat. The supplied calibration dates are historical sample entries and must not be treated as current calibration status; verify the physical instruments and certificates before loading master data.

## Cross-form rules

- Preserve each form as its own report type and print format.
- Capture report date, Job Card and signed-in Quality Inspector; retain actual inspection time where the form requires it.
- Store all five individual observations on forms that provide five observation columns; do not collapse into an average.
- Keep source specification text and effective job-specific value separate. Never derive a number from “AS PER STD./REQ./SPECS”.
- Retain each test method where supplied; do not invent one where blank.
- Printed Incharge Signature fields do not create routine in-charge approval.
- Avoid using printed serial numbers as internal IDs.

## Shop-floor validation list

1. Confirm shift coverage where the supplied form is pre-labelled DAY.
2. Confirm interpretation of five observations, particularly required/observed dimension rows.
3. Confirm units for Glue Inspection values.
4. Confirm intended spelling/meaning of CASTIC, BOREX and JEL POINT.
5. Confirm whether Incharge signature placeholders are informational/legacy fields.
6. Verify current physical instruments and calibration certificates.
