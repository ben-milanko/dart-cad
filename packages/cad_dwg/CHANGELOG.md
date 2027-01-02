## Unreleased

- Add `encodeDwg` and `DwgSave` for checked AutoCAD 2000 drawing copies,
  with counts of omissions and simplifications.
- Report known import losses on `CadDrawing`, retain unused dimension
  styles and warn about damaged R2000 object checksums.
- Add generated comparison drawings and a JSON manifest in `tool/write_samples.dart`.

## 0.1.1

- Point the source and issue tracker links to the public DartCAD repository.

## 0.1.0

Initial public release of cad_dwg for DWG drawings.

Read AutoCAD R13 through the 2018 file format (AC1012–AC1032). Inspect diagnostics before relying on a recovered drawing. Earlier versions and DWG output are unsupported.
